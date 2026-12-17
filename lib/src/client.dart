import 'dart:async';

import 'errors.dart';
import 'messages.g.dart';
import 'permission_batch.dart';
import 'platform.dart';
import 'types.dart';

/// A client for a Flutter app that signs people in through Canopy's hosted
/// login, as a public OAuth client with PKCE, on iOS and Android.
///
/// It holds no session of its own: every call goes to Canopy's native SDK for
/// the platform, which keeps the session (in the Keychain on iOS, encrypted
/// under an Android Keystore key on Android), refreshes the access token when
/// it is about to expire, and holds every permission and organization answer
/// until the token changes. The tokens stay on the native side; Dart receives
/// the access token only from [getAccessToken].
///
/// Create one client for the app and keep it, for example above your
/// `MaterialApp` in a `CanopyScope`. Two clients with the same configuration
/// share one native client.
class CanopyClient {
  /// A client for the public OAuth client [clientId] of the Environment whose
  /// issuer is [issuer].
  ///
  /// - [issuer]: the Environment's issuer
  ///   (`https://<your auth domain>/environments/<id>`) or your custom auth
  ///   domain. Endpoints are read from its discovery document. No request
  ///   follows a redirect, so it must be the final address: one that redirects
  ///   throws [CanopyUnreachableException] naming the origin it pointed to.
  /// - [clientId]: the public OAuth client's `client_id`. It has no secret.
  /// - [redirectUri]: registered on the client, exactly: a private-use scheme
  ///   address such as `com.example.app:/callback`, or an `https` address your
  ///   app is verified for: an App Link on Android, and on iOS 17.4 or later
  ///   a domain associated with the app (the README says how each platform
  ///   receives it).
  /// - [scopes]: each must be registered on the client.
  /// - [postLogoutRedirectUri]: registered on the client as a post-logout
  ///   redirect URL. Where [signOut] returns from; without one the person
  ///   closes the signed-out page.
  /// - [onSessionEnd]: called once when the session ends on its own: Canopy
  ///   refused a refresh because the session's lifetime ran out or it was
  ///   revoked. A refresh that could not finish (no answer, a server fault, a
  ///   rate limit) ends nothing.
  CanopyClient({
    required this.issuer,
    required this.clientId,
    required this.redirectUri,
    this.scopes = defaultScopes,
    this.postLogoutRedirectUri,
    this.onSessionEnd,
  }) : _platform = CanopyPlatform.instance {
    _events = _platform.events.listen(_receive);
    _handle = _platform.open(
      ConfigurationMessage(
        issuer: issuer,
        clientId: clientId,
        redirectUri: redirectUri,
        scopes: scopes,
        postLogoutRedirectUri: postLogoutRedirectUri,
      ),
    );
    // A failure to open is thrown by every call that needs the client; it is
    // not also reported as an unhandled error.
    _handle.ignore();
    unawaited(_seed());
  }

  /// The scopes asked for when none are given.
  static const List<String> defaultScopes = ['openid', 'profile', 'email'];

  /// The Environment's issuer.
  final String issuer;

  /// The public OAuth client's id.
  final String clientId;

  /// Where the hosted pages send the answer to a sign-in.
  final String redirectUri;

  /// The scopes a sign-in asks for.
  final List<String> scopes;

  /// Where the hosted pages send the person after signing out.
  final String? postLogoutRedirectUri;

  /// Called once each time the session ends on its own.
  final void Function(CanopyException error)? onSessionEnd;

  final CanopyPlatform _platform;
  late final Future<int> _handle;
  late final StreamSubscription<PlatformEvent> _events;
  final StreamController<CanopySessionSnapshot> _changes =
      StreamController<CanopySessionSnapshot>.broadcast();

  int? _id;

  /// What the native side reported before it answered which client this is,
  /// kept until it has; `null` from then on, and once opening failed.
  List<PlatformEvent>? _early = [];
  bool _changed = false;
  CanopySessionSnapshot _snapshot = CanopySessionSnapshot.loading;

  // The checks one frame builds cross in one message, and the native SDK sends
  // those that need the API in one request.
  late final PermissionBatch _checks = PermissionBatch(
    (checks) => _call((client) => _platform.checkPermissions(client, checks)),
  );

  // Signing in and out

  /// Read the session kept from an earlier launch. Call it when the app
  /// launches: until it, or the first call that needs a token, has read the
  /// store, the snapshot's status is [CanopySessionStatus.loading]. Throws a
  /// [CanopyException] when the store cannot be read.
  Future<void> restoreSession() => _call(_platform.restoreSession);

  /// Open Canopy's sign-in in the system browser (the browser sheet on iOS, a
  /// Custom Tab on Android), and keep the session its answer begins, replacing
  /// any session held.
  ///
  /// - [prompt]: [CanopyPrompt.login] shows the form whatever session the
  ///   browser holds; [CanopyPrompt.none] shows no page.
  /// - [organization]: sign straight into this organization, by its id.
  ///   Signing in again with another organization is how the person switches
  ///   organization.
  /// - [loginHint]: an email address to put in the sign-in form.
  /// - [uiLocales]: the languages to show the hosted pages in, most preferred
  ///   first, as language tags separated by spaces (`"es fr"`).
  ///
  /// Throws [CanopyCancelledException] when the person closes the browser;
  /// [CanopyRefusedException] when Canopy refused
  /// ([CanopyException.needsSignIn] for a [CanopyPrompt.none] sign-in that
  /// needs the person) or the answer failed its checks;
  /// [CanopyUnreachableException] when Canopy could not be reached; and
  /// [CanopyUnsupportedRedirectException] when [redirectUri] cannot receive
  /// the answer on this device.
  Future<void> signIn({
    CanopyPrompt? prompt,
    String? organization,
    String? loginHint,
    String? uiLocales,
  }) {
    final options = SignInMessage(
      prompt: switch (prompt) {
        CanopyPrompt.login => PromptMessage.login,
        CanopyPrompt.none => PromptMessage.none,
        null => null,
      },
      organization: organization,
      loginHint: loginHint,
      uiLocales: uiLocales,
    );

    return _call((client) => _platform.signIn(client, options));
  }

  /// Sign out of the app and of Canopy: forget the session, revoke its refresh
  /// token, then open Canopy's end-session page in the browser, so the next
  /// sign-in asks for the person again.
  ///
  /// The session is forgotten first, with no network too, and stays forgotten
  /// whatever fails after. Throws [CanopyUnreachableException] when the
  /// discovery document cannot be read, or when the revocation got no answer
  /// and the browser was closed before it came back on
  /// [postLogoutRedirectUri]: the session may still stand at Canopy. Without a
  /// [postLogoutRedirectUri], closing the browser is how it ends, so the app
  /// cannot be told whether Canopy ended the session. When the store cannot
  /// delete the session, the next launch still starts signed out, and this
  /// throws [CanopyRefusedException] with the code `server_error` once every
  /// other step is done.
  Future<void> signOut() => _call(_platform.signOut);

  // The session

  /// A current access token for `Authorization: Bearer`, refreshed first when
  /// it is within 60 seconds of expiring. `null` when nobody is signed in, or
  /// the session has ended. Never log it.
  Future<String?> getAccessToken() => _call(_platform.getAccessToken);

  /// Trade the refresh token for new tokens now. A refresh Canopy refuses ends
  /// the session and calls [onSessionEnd]; one that could not finish throws
  /// and keeps the session. With nobody signed in it throws
  /// [CanopyRefusedException] with the code `invalid_grant`.
  Future<void> refresh() => _call(_platform.refresh);

  /// The latest session the native SDK reported:
  /// [CanopySessionSnapshot.loading] until it first does.
  CanopySessionSnapshot get snapshot => _snapshot;

  /// The session as the native SDK holds it now.
  Future<CanopySessionSnapshot> getSnapshot() async =>
      snapshotOf(await _call(_platform.getSnapshot));

  /// Each time the session, a permission answer or the organizations change:
  /// a sign-in, a refresh, the end of the session, or an answer arriving. It
  /// carries the session after the change, which [snapshot] then holds. Read
  /// what you render again when it emits.
  Stream<CanopySessionSnapshot> get changes => _changes.stream;

  /// Whether tokens are held.
  Future<bool> isSignedIn() => _call(_platform.isSignedIn);

  /// The signed-in person's ID token claims, or `null`.
  Future<CanopyIdTokenClaims?> getClaims() async {
    final values = await _call(_platform.getClaims);

    return values == null ? null : CanopyIdTokenClaims(values);
  }

  /// The current access token's claims, or `null`. For display and gating
  /// only.
  Future<CanopyAccessTokenClaims?> getAccessTokenClaims() async {
    final values = await _call(_platform.getAccessTokenClaims);

    return values == null ? null : CanopyAccessTokenClaims(values);
  }

  // Permissions

  /// Whether the signed-in person holds [permission]: at [nodeId] (walking its
  /// ancestors), or anywhere in the Environment without one. For deciding
  /// what a screen shows; your API still authorizes every request.
  ///
  /// The native SDK answers from the access token when it can, else from the
  /// API, and holds every answer until the token is refreshed, the
  /// organization changes or the person signs out. The checks one frame asks
  /// for cross to the native side together, and every check asked within 8
  /// milliseconds of the first goes to the API in one request. With nobody
  /// signed in the answer is `false`.
  Future<bool> checkPermission(String permission, {String? nodeId}) =>
      _checks.check(CanopyPermissionCheck(permission, nodeId: nodeId));

  /// [checkPermission] for several checks at once, answered in their order.
  /// Throws the first check's failure, if any fails.
  Future<List<bool>> checkPermissions(List<CanopyPermissionCheck> checks) =>
      _checks.checkAll(checks);

  /// What is known about a check now, without asking for it:
  /// [CanopyPermissionLoading] until an answer arrives.
  Future<CanopyPermissionState> getPermissionState(
    String permission, {
    String? nodeId,
  }) async {
    final check = CheckMessage(permission: permission, nodeId: nodeId);

    return permissionStateOf(
      await _call((client) => _platform.getPermissionState(client, check)),
    );
  }

  /// Every permission key the signed-in person holds anywhere in the
  /// Environment, held like a check. Empty when nobody is signed in.
  Future<List<String>> listPermissions() => _call(_platform.listPermissions);

  // Organizations

  /// The organizations the signed-in person belongs to, by name, for an
  /// organization switcher; empty when nobody is signed in. Read once and
  /// held until the token is refreshed, the organization changes or the
  /// person signs out. To switch, sign in again with `organization`.
  Future<List<CanopyOrganization>> listOrganizations() async => [
    for (final organization in await _call(_platform.listOrganizations))
      organizationOf(organization),
  ];

  /// What is known about the person's organizations now, without asking:
  /// [CanopyOrganizationsLoading] until [listOrganizations] answers.
  Future<CanopyOrganizationsState> getOrganizationsState() async =>
      organizationsStateOf(await _call(_platform.getOrganizationsState));

  /// Stop listening to the native side. The native client, and the session it
  /// holds, are unaffected; a client made again with the same configuration
  /// finds them.
  Future<void> dispose() {
    // Not waiting for the stream's listeners to see it close: they are gone
    // with the widgets that held them, or will be told on the next microtask.
    unawaited(_changes.close());

    return _events.cancel();
  }

  // Internals

  /// Run [call] on the native client, and throw a channel failure as the
  /// [CanopyException] it carries.
  Future<T> _call<T>(Future<T> Function(int client) call) async {
    try {
      return await call(await _handle);
    } catch (error) {
      final message = errorMessageOf(error);

      if (message != null) {
        throw exceptionOf(message);
      }

      rethrow;
    }
  }

  /// Read the session once the native client is open, unless the native side
  /// has already reported one, after delivering what it reported before
  /// then.
  Future<void> _seed() async {
    final int handle;

    try {
      handle = await _handle;
    } catch (_) {
      // Opening failed: every call reports the failure, and nothing reported
      // before it is anyone's to hear.
      _early = null;

      return;
    }

    _id = handle;

    // What arrived before the handle was known, this client's in order.
    final early = _early ?? const [];

    _early = null;
    early.forEach(_receive);

    try {
      final message = await _platform.getSnapshot(handle);

      if (!_changed) {
        _update(snapshotOf(message));
      }
    } catch (_) {
      // The session could not be read yet: the next change reports it.
    }
  }

  void _receive(PlatformEvent event) {
    if (_id == null) {
      _early?.add(event);

      return;
    }

    if (event.client != _id) {
      return;
    }

    switch (event) {
      case ChangeEvent(:final snapshot):
        _changed = true;
        _update(snapshotOf(snapshot));
      case SessionEndEvent(:final error):
        onSessionEnd?.call(exceptionOf(error));
    }
  }

  void _update(CanopySessionSnapshot snapshot) {
    _snapshot = snapshot;

    if (!_changes.isClosed) {
      _changes.add(snapshot);
    }
  }
}
