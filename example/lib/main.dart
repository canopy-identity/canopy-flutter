import 'dart:async';

import 'package:canopy_flutter/canopy_flutter.dart';
import 'package:flutter/widgets.dart';

/// The Environment's issuer. Pass yours with
/// `--dart-define=CANOPY_ISSUER=https://<your auth domain>/environments/<id>`.
const String issuer = String.fromEnvironment(
  'CANOPY_ISSUER',
  defaultValue: 'https://auth.example.com/environments/your-environment-id',
);

/// The public OAuth client's id: `--dart-define=CANOPY_CLIENT_ID=<client-id>`.
const String clientId = String.fromEnvironment(
  'CANOPY_CLIENT_ID',
  defaultValue: 'your-client-id',
);

/// Where the hosted pages answer a sign-in. Its scheme is the one the Android
/// app declares (`canopyRedirectScheme` in `android/app/build.gradle.kts`);
/// iOS needs no registration.
const String redirectUri = String.fromEnvironment(
  'CANOPY_REDIRECT_URI',
  defaultValue: 'com.canopyio.flutter.example:/callback',
);

/// Where the hosted pages send the person after signing out.
const String postLogoutRedirectUri = String.fromEnvironment(
  'CANOPY_POST_LOGOUT_REDIRECT_URI',
  defaultValue: 'com.canopyio.flutter.example:/signed-out',
);

/// The permission the gate on the page asks for, anywhere in the Environment.
const String gatedPermission = String.fromEnvironment(
  'CANOPY_PERMISSION',
  defaultValue: 'deals.write',
);

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  final client = CanopyClient(
    issuer: issuer,
    clientId: clientId,
    redirectUri: redirectUri,
    postLogoutRedirectUri: postLogoutRedirectUri,
  );

  runApp(ExampleApp(client: client));
}

/// Signs a person in, shows who they are, one permission gate and their
/// organizations, and signs them out.
class ExampleApp extends StatelessWidget {
  /// The app over [client].
  const ExampleApp({super.key, required this.client});

  /// The app's one client.
  final CanopyClient client;

  @override
  Widget build(BuildContext context) {
    return CanopyScope(
      client: client,
      child: WidgetsApp(
        title: 'Canopy Flutter',
        color: _ink,
        textStyle: const TextStyle(color: _ink, fontSize: 16),
        builder: (context, _) => const ExamplePage(),
      ),
    );
  }
}

const Color _ink = Color(0xFF1B1F24);
const Color _accent = Color(0xFF2747D8);
const Color _muted = Color(0xFF5F6670);

/// The example's one page.
class ExamplePage extends StatefulWidget {
  /// The page.
  const ExamplePage({super.key});

  @override
  State<ExamplePage> createState() => _ExamplePageState();
}

class _ExamplePageState extends State<ExamplePage> {
  late final CanopyClient _client = CanopyScope.of(context);
  StreamSubscription<CanopySessionSnapshot>? _changes;
  CanopyOrganizationsState _organizations = const CanopyOrganizationsLoading();
  String? _message;
  bool _working = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (_changes != null) {
      return;
    }

    // Each change: show the session again, and read the organizations.
    _changes = _client.changes.listen((_) {
      setState(() {});
      unawaited(_readOrganizations());
    });
    unawaited(_restore());
  }

  @override
  void dispose() {
    unawaited(_changes?.cancel());
    super.dispose();
  }

  /// At launch: read the session kept from the last run.
  Future<void> _restore() async {
    await _run(_client.restoreSession);
  }

  /// Read the organizations again when the session changes, asking the
  /// native SDK for them only when it holds none.
  Future<void> _readOrganizations() async {
    if (!_client.snapshot.isSignedIn) {
      _setOrganizations(const CanopyOrganizationsLoading());

      return;
    }

    try {
      final state = await _client.getOrganizationsState();

      _setOrganizations(state);

      if (state is CanopyOrganizationsLoading) {
        await _client.listOrganizations();
      }
    } on CanopyException {
      // The native SDK holds the failure; the next change shows it.
    }
  }

  void _setOrganizations(CanopyOrganizationsState state) {
    if (mounted) {
      setState(() {
        _organizations = state;
      });
    }
  }

  /// Run one action, showing its failure on the page.
  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _working = true;
      _message = null;
    });

    String? message;

    try {
      await action();
    } on CanopyCancelledException {
      message = 'Sign-in closed before it finished.';
    } on CanopyException catch (error) {
      message = error.toString();
    }

    if (mounted) {
      setState(() {
        _working = false;
        _message = message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final snapshot = _client.snapshot;
    final claims = snapshot.claims;

    return ColoredBox(
      color: const Color(0xFFFFFFFF),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const Text(
              'Canopy Flutter',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w600),
            ),
            Text(
              'SDK $canopySdkVersion',
              style: const TextStyle(color: _muted, fontSize: 14),
            ),
            const SizedBox(height: 24),
            CanopySignedOut(
              fallback: const SizedBox.shrink(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('Nobody is signed in.'),
                  const SizedBox(height: 16),
                  _Button(
                    key: const Key('action.sign-in'),
                    label: 'Sign in',
                    enabled: !_working,
                    onTap: () => _run(_client.signIn),
                  ),
                  const SizedBox(height: 12),
                  _Button(
                    key: const Key('action.sign-in-form'),
                    label: 'Sign in with the form',
                    enabled: !_working,
                    onTap: () =>
                        _run(() => _client.signIn(prompt: CanopyPrompt.login)),
                  ),
                ],
              ),
            ),
            CanopySignedIn(
              fallback: const SizedBox.shrink(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    claims?.email ?? claims?.subject ?? '',
                    key: const Key('session.email'),
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Organization: ${_organizationName(claims?.organizationId)}',
                    key: const Key('session.organization'),
                  ),
                  const SizedBox(height: 24),
                  CanopyCan(
                    permission: gatedPermission,
                    fallback: const Text(
                      'You do not hold $gatedPermission.',
                      key: Key('gate.hidden'),
                      style: TextStyle(color: _muted),
                    ),
                    child: const Text(
                      'You hold $gatedPermission.',
                      key: Key('gate.shown'),
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'Organizations',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  ..._organizationRows(claims?.organizationId),
                  const SizedBox(height: 24),
                  _Button(
                    key: const Key('action.sign-out'),
                    label: 'Sign out',
                    enabled: !_working,
                    onTap: () => _run(_client.signOut),
                  ),
                ],
              ),
            ),
            if (snapshot.status == CanopySessionStatus.loading)
              const Text('Reading the session...'),
            if (_message case final message?) ...[
              const SizedBox(height: 16),
              Text(
                message,
                key: const Key('session.error'),
                style: const TextStyle(color: Color(0xFFB3261E)),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _organizationName(String? id) {
    if (id == null) {
      return 'none';
    }

    final organizations = _organizations;

    if (organizations is CanopyOrganizationsLoaded) {
      for (final organization in organizations.organizations) {
        if (organization.id == id) {
          return organization.name;
        }
      }
    }

    return id;
  }

  List<Widget> _organizationRows(String? current) {
    final organizations = _organizations;

    return switch (organizations) {
      CanopyOrganizationsLoading() => [const Text('Loading...')],
      CanopyOrganizationsFailed(:final error) => [
        Text('Could not read them: $error'),
      ],
      CanopyOrganizationsLoaded(:final organizations)
          when organizations.isEmpty =>
        [const Text('None.')],
      CanopyOrganizationsLoaded(:final organizations) => [
        for (final organization in organizations)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: organization.id == current
                ? Text('${organization.name} (signed in here)')
                : _Button(
                    key: Key('organization.${organization.slug}.switch'),
                    label: 'Sign in with ${organization.name}',
                    enabled: !_working,
                    // Signing in again into another organization switches to it.
                    onTap: () => _run(
                      () => _client.signIn(organization: organization.id),
                    ),
                  ),
          ),
      ],
    };
  }
}

/// A plain button: the example uses the widgets library only.
class _Button extends StatelessWidget {
  const _Button({
    super.key,
    required this.label,
    required this.enabled,
    required this.onTap,
  });

  final String label;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: enabled ? onTap : null,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: enabled ? _accent : _muted,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Color(0xFFFFFFFF)),
          ),
        ),
      ),
    );
  }
}
