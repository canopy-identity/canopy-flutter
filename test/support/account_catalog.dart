import 'package:canopy_flutter/canopy_flutter.dart';
import 'package:canopy_flutter/src/direct_api_types.dart';
import 'package:canopy_flutter/src/form/account_screens.dart';
import 'package:canopy_flutter/src/form/account_state.dart';
import 'package:canopy_flutter/src/form/account_wording_key.dart';
import 'package:canopy_flutter/src/form/fields.dart';
import 'package:canopy_flutter/src/form/footer.dart';
import 'package:canopy_flutter/src/form/form_action.dart';
import 'package:canopy_flutter/src/form/form_fields.dart';
import 'package:canopy_flutter/src/form/input_checks.dart';
import 'package:canopy_flutter/src/form/screen_content.dart';
import 'package:canopy_flutter/src/form/screens.dart';
import 'package:canopy_flutter/src/form/sign_in_flow.dart';
import 'package:canopy_flutter/src/form/wording_key.dart';
import 'package:canopy_flutter/src/form/words.dart';

import 'form_fixtures.dart';
import 'message_json.dart';

/// What the account form's reads could answer, so the catalog and the tests
/// draw the security settings and the profile on the same values.
abstract final class AccountSamples {
  static const String email = 'ada@example.test';

  /// The dates the samples carry: each is written as a day.
  static const String enrolled = '2026-03-14T09:30:00.000Z';
  static const String used = '2026-11-02T16:05:00.000Z';
  static const String seen = '2026-11-20T08:00:00.000Z';

  /// A user-agent string for each kind of device the session rows name.
  static const String macChrome =
      'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 '
      '(KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36';
  static const String iphoneSafari =
      'Mozilla/5.0 (iPhone; CPU iPhone OS 18_1 like Mac OS X) '
      'AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.1 Mobile/15E148 '
      'Safari/604.1';
  static const String windowsFirefox =
      'Mozilla/5.0 (Windows NT 10.0; Win64; x64; rv:133.0) Gecko/20100101 '
      'Firefox/133.0';

  /// Ada's profile.
  static CanopyAccountProfile profile({
    Map<String, CanopySignupAnswer> answers = const {},
    bool nameManaged = false,
    int version = 3,
    String firstName = 'Ada',
  }) => CanopyAccountProfile(
    id: '00000000-0000-4000-8000-000000000001',
    email: email,
    firstName: firstName,
    lastName: 'Lovelace',
    emailVerified: true,
    hasPassword: true,
    emailManagedBySso: false,
    nameManaged: nameManaged,
    profile: answers,
    version: version,
    createdAt: enrolled,
  );

  /// What the person may do, as `get_security` answers for someone with a
  /// password and no second factor, with the parts given changed.
  static CanopyAccountSecurity security({
    bool twoStepEnabled = false,
    int recoveryCodesRemaining = 0,
    bool canAddSecondFactor = true,
    List<String> secondFactorKinds = const ['totp', 'webauthn'],
    bool canAddSignInPasskey = true,
    bool canSetPassword = false,
    bool canChangePassword = true,
    bool canChangeEmail = true,
    List<String> stepUpProofs = const ['password'],
    List<CanopyLinkableSocialProvider> linkable = const [],
  }) => CanopyAccountSecurity(
    twoStepEnabled: twoStepEnabled,
    recoveryCodesRemaining: recoveryCodesRemaining,
    canAddSecondFactor: canAddSecondFactor,
    secondFactorKinds: [
      for (final kind in secondFactorKinds) CanopySecondFactorKind(kind),
    ],
    canAddSignInPasskey: canAddSignInPasskey,
    canSetPassword: canSetPassword,
    canChangePassword: canChangePassword,
    canChangeEmail: canChangeEmail,
    stepUpProofs: [for (final proof in stepUpProofs) CanopyStepUpProof(proof)],
    linkableSocialProviders: linkable,
  );

  /// A method the person holds: a second factor unless [secondFactor] is
  /// false (a passkey).
  static CanopyAccountFactor factor(
    String id,
    String type,
    String label, {
    String? lastUsed = used,
    bool secondFactor = true,
    bool allowed = true,
  }) => CanopyAccountFactor(
    id: id,
    type: CanopyFactorType(type),
    label: label,
    enrolledAt: enrolled,
    lastUsedAt: lastUsed,
    secondFactor: secondFactor,
    allowed: allowed,
    countsAsSecondFactor: secondFactor,
  );

  static CanopyAccountSession session(
    String id,
    String? userAgent, {
    String? ip = '203.0.113.7',
    bool current = false,
  }) => CanopyAccountSession(
    id: id,
    ipAddress: ip,
    userAgent: userAgent,
    isCurrent: current,
    createdAt: used,
    expiresAt: seen,
  );

  static CanopyTrustedDevice device(String id, String? label) =>
      CanopyTrustedDevice(
        id: id,
        environmentId: '00000000-0000-4000-8000-0000000000e1',
        label: label,
        ipAddress: '203.0.113.7',
        createdAt: enrolled,
        lastSeenAt: seen,
        expiresAt: seen,
      );

  static CanopyLinkedAccount link(
    String id,
    String kind,
    String label, {
    String? email = email,
  }) => CanopyLinkedAccount(
    id: id,
    label: label,
    slug: kind,
    kind: CanopySocialProviderKind(kind),
    email: email,
    linkedAt: enrolled,
  );

  /// A provider the person can link.
  static CanopyLinkableSocialProvider provider(
    String slug,
    String kind,
    String label,
  ) => CanopyLinkableSocialProvider(slug: slug, kind: kind, label: label);

  /// The security settings of someone with a password, this session alone,
  /// and nothing more.
  static AccountOverview plain({CanopyAccountSecurity? security}) =>
      AccountOverview(
        security: security ?? AccountSamples.security(),
        profile: profile(),
        factors: const [],
        devices: const [],
        sessions: [session('s1', iphoneSafari, current: true)],
        sessionsTotal: 1,
        links: const [],
      );

  static final List<CanopyAccountFactor> fullFactors = [
    factor('f1', 'webauthn', 'MacBook Touch ID', secondFactor: false),
    factor('f2', 'totp', 'Authenticator'),
    factor('f3', 'webauthn', 'YubiKey 5C', lastUsed: null, allowed: false),
  ];

  static final List<CanopyAccountSession> fullSessions = [
    session('s1', iphoneSafari, current: true),
    session('s2', macChrome),
    session('s3', windowsFirefox, ip: null),
    session('s4', null),
  ];

  /// The security settings with something in every list: a sign-in
  /// passkey, two second factors (one no longer accepted), recovery codes,
  /// sessions past the first page, two trusted devices, a linked account and
  /// a provider to link.
  static AccountOverview full({
    CanopyAccountSecurity? security,
    List<CanopyAccountFactor>? factors,
    List<CanopyTrustedDevice>? devices,
    List<CanopyAccountSession>? sessions,
    int sessionsTotal = 12,
  }) => AccountOverview(
    security:
        security ??
        AccountSamples.security(
          twoStepEnabled: true,
          recoveryCodesRemaining: 8,
          stepUpProofs: const ['totp', 'webauthn', 'recovery_code'],
          linkable: [provider('github', 'github', 'GitHub')],
        ),
    profile: profile(),
    factors: factors ?? fullFactors,
    devices: devices ?? [device('d1', macChrome), device('d2', null)],
    sessions: sessions ?? fullSessions,
    sessionsTotal: sessionsTotal,
    links: [link('l1', 'google', 'Google')],
  );

  /// The Environment's own fields a profile shows: one of each type, the
  /// person may see each, and change all but [locked].
  static List<Map<String, Object?>> profileFields({
    Set<String> locked = const {'employee_id'},
  }) {
    Map<String, Object?> own(
      String key,
      String type, {
      required bool required,
      Map<String, Object?> more = const {},
    }) => {
      'key': key,
      'type': type,
      'required': required,
      'label': '${key[0].toUpperCase()}${key.substring(1)}',
      'person_can_see': true,
      'person_can_edit': !locked.contains(key),
      ...more,
    };

    return [
      {'key': 'first_name', 'type': 'built_in', 'required': true},
      {'key': 'last_name', 'type': 'built_in', 'required': false},
      {'key': 'email', 'type': 'built_in', 'required': true},
      own('company', 'short_text', required: true, more: {'max_length': 80}),
      own('about', 'long_text', required: false, more: {'max_length': 500}),
      own(
        'team',
        'dropdown',
        required: false,
        more: {
          'choices': [
            {'value': 'eng', 'label': 'Engineering'},
            {'value': 'ops', 'label': 'Operations'},
          ],
        },
      ),
      own('seats', 'number', required: false, more: {'min': 1, 'max': 50}),
      own('newsletter', 'checkbox', required: false),
      own('employee_id', 'short_text', required: false),
      {'key': 'password', 'type': 'built_in', 'required': true},
    ];
  }

  /// The answers saved for [profileFields].
  static const Map<String, CanopySignupAnswer> answers = {
    'company': CanopySignupText('Analytical Engines'),
    'team': CanopySignupText('eng'),
    'seats': CanopySignupNumber(4),
    'newsletter': CanopySignupFlag(true),
    'employee_id': CanopySignupText('E-1815'),
  };

  /// The account form's words, as the text read naming the account form
  /// answers them.
  static final Words words = Words(
    directAuthTextOf(
      directAuthTextMessageFromJson(
        FormFixtures.recorded('config-reads-account', 0),
      ),
    ),
  );

  /// The recorded configuration with [changes] over it, on a device that
  /// runs passkeys.
  static CanopyDirectAuthConfig config([
    Map<String, Object?> changes = const {},
  ]) => FormFixtures.config({
    'native_passkeys_available': true,
    if (changes['signup_fields'] case final List<Map<String, Object?>> fields)
      'signup_fields': [for (final field in fields) _signupFieldJson(field)],
    for (final MapEntry(:key, :value) in changes.entries)
      if (key != 'signup_fields') key: value,
  });

  static Map<String, Object?> _signupFieldJson(Map<String, Object?> field) => {
    'label': null,
    'help_text': null,
    'person_can_see': null,
    'person_can_edit': null,
    'choices': null,
    'max_length': null,
    'min': null,
    'max': null,
    'pattern': null,
    'pattern_message': null,
    ...field,
  };
}

/// One state of the account form, with what its describers need beside it.
class AccountCatalogEntry {
  AccountCatalogEntry({
    required this.id,
    required this.state,
    required this.config,
    required this.words,
    required this.fields,
    required this.activity,
    required this.platform,
    required this.hasReturnUrl,
    required this.data,
  });

  /// `<group>/<state>`, unique in the catalog.
  final String id;
  final AccountState state;
  final CanopyDirectAuthConfig config;
  final Words words;

  /// What is typed when the state is opened.
  final FormFields fields;
  final Activity? activity;
  final FormPlatform platform;
  final bool hasReturnUrl;

  /// The security settings a change screen reads what the person holds from.
  final AccountOverview? data;

  /// The screen, as the describers draw it with [typed] in its fields. Dates
  /// are written in UTC so a state reads the same on every device.
  ScreenContent content([FormFields? typed]) => AccountScreens(
    config,
    words,
    typed ?? fields,
    activity: activity,
    platform: platform,
    hasReturnUrl: hasReturnUrl,
    data: data,
    zone: (utc) => utc,
  ).describe(state);
}

List<String> _flag(bool on, String name) => on ? [name] : [];

String _dashed(String name) => name.replaceAll('_', '-');

/// A state of the account form's name as the catalog groups it,
/// `<group>/<state>`: the screen, then what it shows (which sections and
/// lists, or where the profile's changes stand), then the message in its
/// alert slot and whether the input checks stopped it.
String accountStateName(AccountState state) {
  final parts = <String>[];
  final String group;

  switch (state.page) {
    case SecurityAccountPage(:final overview):
      group = 'account-security';
      parts
        ..add(
          overview.factors.any((it) => it.countsAsSecondFactor)
              ? 'two-step-on'
              : overview.security.canAddSecondFactor
              ? 'two-step-off'
              : 'no-two-step',
        )
        ..addAll(_flag(overview.devices.isNotEmpty, 'trusted'));
    case ProfileAccountPage(:final page):
      group = 'account-profile';
      parts
        ..addAll(_flag(page.profile.nameManaged, 'managed'))
        ..addAll(_flag(page.problems.isNotEmpty, 'refused'))
        ..addAll(_flag(page.saved, 'saved'))
        ..addAll(_flag(page.edited, 'edited'));

      if (parts.isEmpty || (parts.length == 1 && parts.first == 'managed')) {
        parts.add('open');
      }
    case EndedAccountPage():
      group = 'account-ended';
      parts.add('ended');
    case SignedOutAccountPage():
      group = 'account-ended';
      parts.add('signed-out');
    default:
      final (changeGroup, changeParts) = _changeName(state.page);

      group = changeGroup;
      parts.addAll(changeParts);
  }

  final alert = state.alert;

  if (alert != null) {
    parts.add('alert-${alert.tone.rawValue}');
  }

  if (state.invalid.isNotEmpty) {
    parts.add('invalid');
  }

  return '$group/${parts.join('-')}';
}

List<String> _formFlags(ChangeForm form) => [
  ..._flag(form.codeSent, 'code-sent'),
  if (form.selected case final selected?) 'chose-${_dashed(selected.rawValue)}',
  if (form.errorField case final field?) 'refused-${_dashed(field.rawValue)}',
  ..._flag(form.webauthnFailed, 'passkey-failed'),
];

String _purposeName(AccountPurpose purpose) => switch (purpose) {
  AddPurpose() => 'add',
  AddPasskeyPurpose() => 'add-passkey',
  RemovePurpose(:final passkey) => passkey ? 'remove-passkey' : 'remove',
  RegeneratePurpose() => 'regenerate',
};

(String, List<String>) _changeName(AccountPage page) {
  final (group, parts) = switch (page) {
    PasswordAccountPage(:final form) => ('account-password', _formFlags(form)),
    EmailAccountPage(:final page) => (
      'account-email',
      [..._flag(page.ssoManaged, 'sso-managed'), ..._formFlags(page.form)],
    ),
    EmailCodeAccountPage() => ('account-email-code', <String>[]),
    LinkedAccountPage(:final page) => (
      'account-linked',
      [page.action.name, ..._formFlags(page.form)],
    ),
    StepUpAccountPage(:final page) => (
      'account-step-up',
      [
        _purposeName(page.purpose),
        if (page.active case final active?) 'chose-${_dashed(active.rawValue)}',
        ..._flag(page.fieldError, 'refused'),
        ..._flag(page.webauthnFailed, 'passkey-failed'),
      ],
    ),
    FirstProofAccountPage(:final page) => (
      'account-first-proof',
      [
        _purposeName(page.purpose),
        ..._flag(page.codeSent, 'code-sent'),
        if (page.errorField case final field?)
          'refused-${_dashed(field.rawValue)}',
      ],
    ),
    AddMethodAccountPage() => ('account-add-method', <String>[]),
    AddTotpAccountPage(:final page) => (
      'account-add-totp',
      [
        ..._flag(page.expired, 'expired'),
        ..._flag(page.codeRejected, 'code-rejected'),
        ..._flag(page.appNotOpened, 'no-app'),
      ],
    ),
    AddWebAuthnAccountPage(:final passkey, :final failed) => (
      'account-add-key',
      [passkey ? 'passkey' : 'security-key', ..._flag(failed, 'failed')],
    ),
    CodesAccountPage(:final page) => (
      'account-codes',
      _flag(page.ackError, 'unticked'),
    ),
    ConfirmAccountPage(:final kind) => (
      'account-confirm',
      [_dashed(kind.rawValue)],
    ),
    SecurityAccountPage() ||
    ProfileAccountPage() ||
    EndedAccountPage() ||
    SignedOutAccountPage() => ('account', <String>[]),
  };

  return (group, parts.isEmpty ? ['open'] : parts);
}

/// The account form's states, as the iOS catalog lists them, each named by
/// [accountStateName], with a variant after `~` where one state is shown
/// more than one way.
class AccountCatalogStates {
  AccountCatalogStates([Words? words]) : words = words ?? AccountSamples.words;

  final Words words;
  final List<AccountCatalogEntry> entries = [];

  /// The proofs of a person with every second factor.
  static const List<String> factorProofs = [
    'webauthn',
    'totp',
    'recovery_code',
  ];

  /// A phone that runs passkeys and security keys.
  static const FormPlatform phone = FormPlatform(
    passkeys: true,
    webAuthn: true,
  );

  /// The recovery codes the codes screen shows.
  static const List<String> codes = [
    'a1b2-c3d4',
    'e5f6-g7h8',
    'j9k1-m2n3',
    'p4q5-r6s7',
    't8u9-v1w2',
    'x3y4-z5a6',
    'b7c8-d9e1',
    'f2g3-h4j5',
    'k6m7-n8p9',
    'q1r2-s3t4',
  ];

  /// The account form's groups, in the order the catalog lists them.
  static const List<String> groups = [
    'account-security',
    'account-profile',
    'account-ended',
    'account-password',
    'account-email',
    'account-email-code',
    'account-linked',
    'account-step-up',
    'account-first-proof',
    'account-add-method',
    'account-add-totp',
    'account-add-key',
    'account-codes',
    'account-confirm',
  ];

  /// The account form's failed loads: the failure in the words when they
  /// were read, and in the built-in English when they were not. The account
  /// form has no Cancel.
  static List<(String, LoadFailure)> loads(Words words, FormFooter? footer) {
    const error = CanopyUnreachableException(
      url: 'https://example.test',
      reason: 'offline',
    );

    return [
      (
        'load/account-failed',
        LoadFailure(
          error: error,
          message: words.get(WordingKey.commonGenericError),
          retry: FallbackWords.retry,
          cancel: FallbackWords.cancel,
          footer: footer,
        ),
      ),
      (
        'load/account-failed-plain',
        const LoadFailure(
          error: error,
          message: FallbackWords.accountMessage,
          retry: FallbackWords.retry,
          cancel: FallbackWords.cancel,
        ),
      ),
    ];
  }

  /// Adds [state] under its name, with [variant] after `~` where the name is
  /// taken.
  void _add(
    AccountState state,
    CanopyDirectAuthConfig config, {
    String? variant,
    FormFields? fields,
    FormAction? activity,
    FormPlatform platform = phone,
    bool hasReturnUrl = true,
    AccountOverview? data,
  }) {
    final name = accountStateName(state);
    final page = state.page;
    final typed =
        fields ??
        (page is ProfileAccountPage
            ? ProfileForm(config, words, page.page.profile).fields
            : const FormFields());
    final held = data ?? (page is SecurityAccountPage ? page.overview : null);

    entries.add(
      AccountCatalogEntry(
        id: variant == null ? name : '$name~$variant',
        state: state,
        config: config,
        words: words,
        fields: typed,
        activity: activity == null ? null : Activity(activity),
        platform: platform,
        hasReturnUrl: hasReturnUrl,
        data: held,
      ),
    );
  }

  List<AccountCatalogEntry> build() {
    _security();
    _profile();
    _ended();
    _notices();
    _password();
    _email();
    _linked();
    _stepUp();
    _firstProof();
    _adding();
    _codesAndConfirm();

    return entries;
  }

  String _m(AccountWordingKey key, [WordVars vars = const {}]) =>
      words.named(key.key, vars);

  FormMessage _error(AccountWordingKey key, [WordVars vars = const {}]) =>
      FormMessage(MessageTone.error, _m(key, vars));

  WordVars _named(String name) => {'name': WordValue.of(name)};

  // The security settings

  void _security() {
    final plain = AccountSamples.config();
    final none = AccountSamples.plain();
    final full = AccountSamples.full();

    _add(AccountState(SecurityAccountPage(none)), plain);
    _add(
      AccountState(SecurityAccountPage(none)),
      plain,
      variant: 'no-passkeys',
      platform: const FormPlatform(passkeys: false, webAuthn: true),
    );
    _add(
      AccountState(
        SecurityAccountPage(none),
        alert: FormMessage(
          MessageTone.error,
          words.get(WordingKey.commonGenericError),
        ),
      ),
      plain,
    );

    final hidden = AccountSamples.plain(
      security: AccountSamples.security(
        canAddSecondFactor: false,
        canAddSignInPasskey: false,
      ),
    );

    _add(AccountState(SecurityAccountPage(hidden)), plain);

    final other = AccountSamples.plain(
      security: AccountSamples.security(
        canAddSecondFactor: false,
        canChangePassword: false,
        canSetPassword: true,
        canChangeEmail: false,
      ),
    );

    _add(
      AccountState(SecurityAccountPage(other)),
      plain,
      variant: 'set-password-email-managed',
    );
    _add(AccountState(SecurityAccountPage(full)), plain);
    _add(
      AccountState(SecurityAccountPage(full)),
      plain,
      variant: 'no-return-url',
      hasReturnUrl: false,
    );
    _add(
      AccountState(SecurityAccountPage(full)),
      plain,
      variant: 'busy',
      activity: const SignOutSession('s2'),
    );
    _add(
      AccountState(
        SecurityAccountPage(full),
        alert: FormMessage(
          MessageTone.success,
          _m(AccountWordingKey.noticeSessionSignedOut),
        ),
      ),
      plain,
    );

    final settled = AccountSamples.full(
      devices: const [],
      sessions: AccountSamples.fullSessions.take(2).toList(),
      sessionsTotal: 2,
      factors: AccountSamples.fullFactors.where((it) => it.allowed).toList(),
      security: AccountSamples.security(
        twoStepEnabled: true,
        recoveryCodesRemaining: 3,
        canAddSecondFactor: false,
      ),
    );

    _add(AccountState(SecurityAccountPage(settled)), plain);

    // A security key is the only method the Environment allows, and this
    // device cannot use one: nothing offers to add a method.
    const keyUnusable = FormPlatform(passkeys: false, webAuthn: false);
    final keyOnlyOff = AccountSamples.plain(
      security: AccountSamples.security(secondFactorKinds: const ['webauthn']),
    );
    final keyOnlyOn = AccountSamples.full(
      security: AccountSamples.security(
        twoStepEnabled: true,
        recoveryCodesRemaining: 8,
        stepUpProofs: const ['totp', 'webauthn', 'recovery_code'],
        secondFactorKinds: const ['webauthn'],
      ),
    );

    _add(
      AccountState(SecurityAccountPage(keyOnlyOff)),
      plain,
      variant: 'key-unusable',
      platform: keyUnusable,
    );
    _add(
      AccountState(SecurityAccountPage(keyOnlyOn)),
      plain,
      variant: 'key-unusable',
      platform: keyUnusable,
    );
  }

  // The profile

  CanopySignupFieldProblem _problem(String key, String code) =>
      CanopySignupFieldProblem(
        key: key,
        code: CanopySignupFieldProblemCode(code),
        message: '',
      );

  void _profile() {
    final names = AccountSamples.config();
    final own = AccountSamples.config({
      'signup_fields': AccountSamples.profileFields(),
    });
    final allLocked = AccountSamples.config({
      'signup_fields': AccountSamples.profileFields(
        locked: const {
          'company',
          'about',
          'team',
          'seats',
          'newsletter',
          'employee_id',
        },
      ),
    });
    final answered = AccountSamples.profile(answers: AccountSamples.answers);
    final managed = AccountSamples.profile(
      answers: AccountSamples.answers,
      nameManaged: true,
    );
    final edited = FormFields(
      firstName: 'Augusta',
      lastName: 'Lovelace',
      profile: {
        ...ProfileForm.formValues(answered.profile),
        'company': 'Babbage & Co',
      },
    );
    final page = ProfilePage(answered);
    final editing = page.copyWith(edited: true);

    _add(AccountState(ProfileAccountPage(page)), own);
    _add(
      AccountState(ProfileAccountPage(ProfilePage(AccountSamples.profile()))),
      names,
      variant: 'names-only',
    );
    _add(AccountState(ProfileAccountPage(ProfilePage(managed))), own);
    _add(
      AccountState(ProfileAccountPage(ProfilePage(managed))),
      allLocked,
      variant: 'read-only',
    );
    _add(AccountState(ProfileAccountPage(editing)), own, fields: edited);
    _add(AccountState(ProfileAccountPage(editing)), own, variant: 'clean');
    _add(
      AccountState(ProfileAccountPage(editing)),
      own,
      variant: 'saving',
      fields: edited,
      activity: FormCommand.saveProfile,
    );
    _add(
      AccountState(ProfileAccountPage(ProfilePage(answered, saved: true))),
      own,
    );
    _add(
      AccountState(
        ProfileAccountPage(page),
        alert: _error(AccountWordingKey.profileConflict),
      ),
      own,
    );

    final refusedOne = ProfilePage(
      answered,
      problems: [_problem('company', 'required')],
    );
    final refusedTwo = ProfilePage(
      answered,
      problems: [
        _problem('company', 'required'),
        _problem('seats', 'too_high'),
      ],
    );
    final stray = ProfilePage(
      answered,
      problems: [_problem('retired', 'not_asked')],
    );
    final cleared = FormFields(
      firstName: 'Ada',
      lastName: 'Lovelace',
      profile: {...ProfileForm.formValues(answered.profile), 'company': ''},
    );

    _add(AccountState(ProfileAccountPage(refusedOne)), own, fields: cleared);
    _add(
      AccountState(ProfileAccountPage(refusedTwo)),
      own,
      variant: 'two',
      fields: cleared,
    );
    _add(AccountState(ProfileAccountPage(stray)), own, variant: 'stray');
    _add(
      AccountState(
        ProfileAccountPage(editing),
        invalid: const [
          InvalidInput(
            ProfileField('company'),
            InputProblem.required,
            FormCommand.saveProfile,
          ),
        ],
      ),
      own,
      fields: cleared,
    );
  }

  // The session ending

  void _ended() {
    final plain = AccountSamples.config();

    _add(const AccountState(EndedAccountPage()), plain);
    _add(const AccountState(SignedOutAccountPage()), plain);
  }

  // What an action did

  /// The security settings saying what each change did.
  void _notices() {
    final plain = AccountSamples.config();
    final none = AccountSamples.plain();
    const notices = [
      ('password-set', AccountWordingKey.noticePasswordSet, null),
      ('password-changed', AccountWordingKey.noticePasswordChanged, null),
      ('email-changed', AccountWordingKey.noticeEmailChanged, null),
      ('account-linked', AccountWordingKey.noticeAccountLinked, 'GitHub'),
      ('account-unlinked', AccountWordingKey.noticeAccountUnlinked, 'Google'),
      ('method-added', AccountWordingKey.noticeMethodAdded, 'Authenticator'),
      ('method-removed', AccountWordingKey.noticeMethodRemoved, 'YubiKey 5C'),
      (
        'passkey-added',
        AccountWordingKey.noticePasskeyAdded,
        'MacBook Touch ID',
      ),
      ('codes-regenerated', AccountWordingKey.noticeCodesRegenerated, null),
      ('devices-revoked', AccountWordingKey.noticeDevicesRevoked, null),
      (
        'other-sessions-signed-out',
        AccountWordingKey.noticeOtherSessionsSignedOut,
        null,
      ),
    ];

    for (final (variant, key, name) in notices) {
      _add(
        AccountState(
          SecurityAccountPage(none),
          alert: FormMessage(
            MessageTone.success,
            _m(key, name == null ? const {} : _named(name)),
          ),
        ),
        plain,
        variant: variant,
      );
    }

    _add(
      AccountState(
        SecurityAccountPage(AccountSamples.full(factors: const [])),
        alert: _error(
          AccountWordingKey.linkedAccountsRefusalsLinkTaken,
          _named('GitHub'),
        ),
      ),
      plain,
      variant: 'link-taken',
    );
  }

  // The change screens

  /// The overview a change screen reads, with [proofs] as the person's
  /// `step_up_proofs`.
  AccountOverview _held(
    List<String> proofs, {
    bool canChangePassword = true,
    bool canSetPassword = false,
    bool canAddSecondFactor = true,
    int? recoveryCodesRemaining,
    List<String> secondFactorKinds = const ['totp', 'webauthn'],
  }) => AccountSamples.plain(
    security: AccountSamples.security(
      stepUpProofs: proofs,
      recoveryCodesRemaining:
          recoveryCodesRemaining ?? (proofs.contains('recovery_code') ? 8 : 0),
      canChangePassword: canChangePassword,
      canSetPassword: canSetPassword,
      canAddSecondFactor: canAddSecondFactor,
      secondFactorKinds: secondFactorKinds,
    ),
  );

  /// The overview of a person who signs in with no password and no second
  /// factor.
  AccountOverview _emailOnly() => _held(
    const ['email_code'],
    canChangePassword: false,
    canSetPassword: true,
  );

  void _password() {
    final plain = AccountSamples.config();
    final byPassword = _held(const ['password']);
    final factors = _held(factorProofs);
    final totp = _held(const ['totp']);
    final passkeyOnly = _held(const ['webauthn']);
    final email = _emailOnly();

    AccountState page(ChangeForm form, [FormMessage? alert]) =>
        AccountState(PasswordAccountPage(form), alert: alert);

    _add(page(const ChangeForm()), plain, data: byPassword);
    _add(
      page(const ChangeForm()),
      plain,
      variant: 'busy',
      activity: FormCommand.savePassword,
      data: byPassword,
    );
    _add(
      page(
        const ChangeForm(
          errorField: AccountField.currentPassword,
          codeSent: true,
        ),
        _error(AccountWordingKey.accountCurrentIncorrect),
      ),
      plain,
      data: byPassword,
    );
    _add(
      page(
        const ChangeForm(
          errorField: AccountField.confirmPassword,
          codeSent: true,
        ),
        _error(AccountWordingKey.passwordMismatch),
      ),
      plain,
      data: byPassword,
    );
    _add(
      page(
        const ChangeForm(errorField: AccountField.newPassword, codeSent: true),
        _error(AccountWordingKey.accountBreached),
      ),
      plain,
      data: byPassword,
    );
    _add(
      page(
        const ChangeForm(errorField: AccountField.newPassword, codeSent: true),
        _error(AccountWordingKey.accountLength, {
          'min': WordValue.ofInt(plain.passwordPolicy.minLength),
          'max': WordValue.ofInt(plain.passwordPolicy.maxLength),
        }),
      ),
      plain,
      variant: 'length',
      data: byPassword,
    );
    _add(page(const ChangeForm()), plain, variant: 'factors', data: factors);
    _add(
      page(const ChangeForm(selected: SecondProof.totp)),
      plain,
      variant: 'factors',
      data: factors,
    );
    _add(
      page(
        const ChangeForm(
          selected: SecondProof.webauthn,
          codeSent: true,
          webauthnFailed: true,
        ),
      ),
      plain,
      data: factors,
    );
    _add(
      page(
        const ChangeForm(
          errorField: AccountField.code,
          selected: SecondProof.totp,
          codeSent: true,
        ),
        _error(AccountWordingKey.stepUpInvalid),
      ),
      plain,
      data: factors,
    );
    _add(page(const ChangeForm()), plain, variant: 'one-factor', data: totp);
    _add(
      page(const ChangeForm()),
      plain,
      variant: 'passkey-unusable',
      platform: const FormPlatform(passkeys: false, webAuthn: false),
      data: passkeyOnly,
    );
    _add(
      page(const ChangeForm()),
      plain,
      variant: 'set-email-code',
      data: email,
    );
    _add(
      page(const ChangeForm(codeSent: true)),
      plain,
      variant: 'set',
      data: email,
    );
  }

  void _email() {
    final plain = AccountSamples.config();
    final byPassword = _held(const ['password']);
    final factors = _held(factorProofs);
    final email = _emailOnly();
    const typed = FormFields(email: 'ada@analytical.example');

    _add(const AccountState(EmailAccountPage()), plain, data: byPassword);
    _add(
      const AccountState(EmailAccountPage()),
      plain,
      variant: 'factors',
      data: factors,
    );
    _add(
      const AccountState(EmailAccountPage()),
      plain,
      variant: 'email-code',
      data: email,
    );
    _add(
      const AccountState(
        EmailAccountPage(EmailPage(form: ChangeForm(codeSent: true))),
      ),
      plain,
      data: email,
    );
    _add(
      AccountState(
        const EmailAccountPage(
          EmailPage(
            form: ChangeForm(errorField: AccountField.newEmail, codeSent: true),
            newEmail: AccountSamples.email,
          ),
        ),
        alert: _error(AccountWordingKey.accountSameEmail),
      ),
      plain,
      fields: const FormFields(email: AccountSamples.email),
      data: byPassword,
    );
    _add(
      AccountState(
        EmailAccountPage(
          EmailPage(
            form: const ChangeForm(
              errorField: AccountField.currentPassword,
              codeSent: true,
            ),
            newEmail: typed.email,
          ),
        ),
        alert: _error(AccountWordingKey.accountCurrentIncorrect),
      ),
      plain,
      fields: typed,
      data: byPassword,
    );
    _add(
      const AccountState(
        EmailAccountPage(
          EmailPage(form: ChangeForm(codeSent: true), ssoManaged: true),
        ),
      ),
      plain,
      data: byPassword,
    );
    _add(
      const AccountState(EmailAccountPage()),
      plain,
      variant: 'busy',
      fields: typed,
      activity: FormCommand.requestEmailChange,
      data: byPassword,
    );
    _add(
      AccountState(EmailCodeAccountPage(typed.email)),
      plain,
      data: byPassword,
    );
    _add(
      AccountState(
        EmailCodeAccountPage(typed.email),
        alert: _error(AccountWordingKey.formEmailChangeCodeInvalid),
      ),
      plain,
      data: byPassword,
    );
  }

  void _linked() {
    final plain = AccountSamples.config();
    final byPassword = _held(const ['password']);
    final factors = _held(factorProofs);
    final email = _emailOnly();
    const link = LinkedPage(
      action: LinkedAction.link,
      id: 'github',
      name: 'GitHub',
    );
    const unlink = LinkedPage(
      action: LinkedAction.unlink,
      id: 'l1',
      name: 'Google',
    );
    final sent = link.withForm(const ChangeForm(codeSent: true));
    final wrong = link.withForm(
      const ChangeForm(
        errorField: AccountField.currentPassword,
        codeSent: true,
      ),
    );

    _add(const AccountState(LinkedAccountPage(link)), plain, data: byPassword);
    _add(
      const AccountState(LinkedAccountPage(link)),
      plain,
      variant: 'factors',
      data: factors,
    );
    _add(
      const AccountState(LinkedAccountPage(link)),
      plain,
      variant: 'email-code',
      data: email,
    );
    _add(AccountState(LinkedAccountPage(sent)), plain, data: email);
    _add(
      AccountState(
        LinkedAccountPage(wrong),
        alert: _error(AccountWordingKey.accountCurrentIncorrect),
      ),
      plain,
      data: byPassword,
    );
    _add(
      AccountState(
        LinkedAccountPage(sent),
        alert: _error(
          AccountWordingKey.linkedAccountsRefusalsAlreadyLinked,
          _named('GitHub'),
        ),
      ),
      plain,
      variant: 'already-linked',
      data: byPassword,
    );
    _add(
      const AccountState(LinkedAccountPage(link)),
      plain,
      variant: 'linking',
      activity: FormCommand.submitLinked,
      data: byPassword,
    );
    _add(
      const AccountState(LinkedAccountPage(unlink)),
      plain,
      data: byPassword,
    );
    _add(
      const AccountState(LinkedAccountPage(unlink)),
      plain,
      variant: 'unlinking',
      activity: FormCommand.submitLinked,
      data: byPassword,
    );
    _add(
      AccountState(
        LinkedAccountPage(unlink.withForm(const ChangeForm(codeSent: true))),
        alert: _error(AccountWordingKey.linkedAccountsRefusalsLastSignInMethod),
      ),
      plain,
      variant: 'last-sign-in-method',
      data: email,
    );
  }

  void _stepUp() {
    final plain = AccountSamples.config();
    final factors = _held(factorProofs);
    final none = _held(const []);
    final codesOnly = _held(const ['password'], recoveryCodesRemaining: 4);
    const remove = RemovePurpose('f2', 'Authenticator', passkey: false);
    const removePasskey = RemovePurpose(
      'f1',
      'MacBook Touch ID',
      passkey: true,
    );

    AccountState page(StepUpPage step, [FormMessage? alert]) =>
        AccountState(StepUpAccountPage(step), alert: alert);

    _add(page(const StepUpPage(AddPurpose())), plain, data: factors);
    _add(
      page(const StepUpPage(AddPurpose(), active: SecondProof.webauthn)),
      plain,
      data: factors,
    );
    _add(
      page(const StepUpPage(AddPurpose(), active: SecondProof.webauthn)),
      plain,
      variant: 'busy',
      activity: FormCommand.proveWithPasskey,
      data: factors,
    );
    _add(
      page(
        const StepUpPage(
          AddPurpose(),
          active: SecondProof.webauthn,
          webauthnFailed: true,
        ),
      ),
      plain,
      data: factors,
    );
    _add(
      page(const StepUpPage(AddPurpose(), active: SecondProof.recoveryCode)),
      plain,
      data: factors,
    );
    _add(
      page(
        const StepUpPage(
          AddPurpose(),
          active: SecondProof.totp,
          fieldError: true,
        ),
        _error(AccountWordingKey.stepUpInvalid),
      ),
      plain,
      data: factors,
    );
    _add(page(const StepUpPage(AddPasskeyPurpose())), plain, data: factors);
    _add(page(const StepUpPage(remove)), plain, data: factors);
    _add(page(const StepUpPage(removePasskey)), plain, data: factors);
    _add(page(const StepUpPage(RegeneratePurpose())), plain, data: factors);
    _add(
      page(const StepUpPage(RegeneratePurpose())),
      plain,
      variant: 'codes-only',
      data: codesOnly,
    );
    _add(
      page(const StepUpPage(RegeneratePurpose())),
      plain,
      variant: 'no-factor',
      data: none,
    );
    _add(
      page(const StepUpPage(AddPurpose())),
      plain,
      variant: 'no-factor',
      data: _held(const [], canAddSecondFactor: false),
    );
  }

  void _firstProof() {
    final plain = AccountSamples.config();
    final byPassword = _held(const ['password']);
    final email = _emailOnly();
    final none = _held(const []);
    const remove = RemovePurpose('f1', 'MacBook Touch ID', passkey: true);

    AccountState page(FirstProofPage proof, [FormMessage? alert]) =>
        AccountState(FirstProofAccountPage(proof), alert: alert);

    _add(page(const FirstProofPage(AddPurpose())), plain, data: byPassword);
    _add(
      page(
        const FirstProofPage(
          AddPurpose(),
          codeSent: true,
          errorField: AccountField.currentPassword,
        ),
        _error(AccountWordingKey.accountCurrentIncorrect),
      ),
      plain,
      data: byPassword,
    );
    _add(
      page(const FirstProofPage(AddPurpose())),
      plain,
      variant: 'email-code',
      data: email,
    );
    _add(
      page(const FirstProofPage(AddPurpose(), codeSent: true)),
      plain,
      data: email,
    );
    _add(
      page(
        const FirstProofPage(
          AddPurpose(),
          codeSent: true,
          errorField: AccountField.code,
        ),
        _error(AccountWordingKey.stepUpInvalid),
      ),
      plain,
      data: email,
    );
    _add(
      page(const FirstProofPage(AddPurpose())),
      plain,
      variant: 'no-proof',
      data: none,
    );
    _add(
      page(const FirstProofPage(AddPasskeyPurpose())),
      plain,
      data: byPassword,
    );
    _add(
      page(const FirstProofPage(AddPasskeyPurpose())),
      plain,
      variant: 'no-proof',
      data: none,
    );
    _add(page(const FirstProofPage(remove)), plain, data: byPassword);
    _add(
      page(const FirstProofPage(remove)),
      plain,
      variant: 'no-proof',
      data: none,
    );
  }

  /// The setup an authenticator app is added with.
  static const CanopyTotpEnrollmentStart enrollment = CanopyTotpEnrollmentStart(
    enrollmentToken: 'enrollment',
    otpauthUri: 'otpauth://totp/Example:ada',
    manualEntryKey: 'JBSWY3DPEHPK3PXP',
  );

  void _adding() {
    final plain = AccountSamples.config();
    final factors = _held(factorProofs);
    final totpOnly = _held(
      const ['password'],
      secondFactorKinds: const ['totp'],
    );
    const setup = TotpSetupPage(enrollment);
    const labelled = FormFields(factorLabel: 'iPhone');

    _add(const AccountState(AddMethodAccountPage()), plain, data: factors);
    _add(
      const AccountState(AddMethodAccountPage()),
      plain,
      variant: 'totp-only',
      data: totpOnly,
    );
    _add(
      const AccountState(AddMethodAccountPage()),
      plain,
      variant: 'key-unusable',
      platform: const FormPlatform(passkeys: false, webAuthn: false),
      data: factors,
    );
    _add(
      const AccountState(AddMethodAccountPage()),
      plain,
      variant: 'busy',
      activity: FormCommand.startAuthenticatorSetup,
      data: factors,
    );
    _add(const AccountState(AddTotpAccountPage(setup)), plain, data: factors);
    _add(
      AccountState(AddTotpAccountPage(setup.copyWith(appNotOpened: true))),
      plain,
      data: factors,
    );
    _add(
      AccountState(AddTotpAccountPage(setup.copyWith(codeRejected: true))),
      plain,
      fields: labelled,
      data: factors,
    );
    _add(
      AccountState(AddTotpAccountPage(setup.copyWith(expired: true))),
      plain,
      data: factors,
    );
    _add(
      const AccountState(AddTotpAccountPage(setup)),
      plain,
      variant: 'busy',
      fields: labelled,
      activity: FormCommand.verifyAuthenticator,
      data: factors,
    );

    AccountState key({required bool passkey, required bool failed}) =>
        AccountState(AddWebAuthnAccountPage(passkey: passkey, failed: failed));

    _add(key(passkey: false, failed: false), plain, data: factors);
    _add(
      key(passkey: false, failed: false),
      plain,
      variant: 'busy',
      fields: const FormFields(factorLabel: 'YubiKey 5C'),
      activity: const AddKey(passkey: false),
      data: factors,
    );
    _add(key(passkey: false, failed: true), plain, data: factors);
    _add(
      key(passkey: false, failed: false),
      plain,
      variant: 'unsupported',
      platform: const FormPlatform(passkeys: false, webAuthn: false),
      data: factors,
    );
    _add(key(passkey: true, failed: false), plain, data: factors);
    _add(
      key(passkey: true, failed: false),
      plain,
      variant: 'adding',
      fields: const FormFields(factorLabel: 'iPhone'),
      activity: const AddKey(passkey: true),
      data: factors,
    );
    _add(key(passkey: true, failed: true), plain, data: factors);
    _add(
      key(passkey: true, failed: false),
      plain,
      variant: 'unsupported',
      platform: const FormPlatform(passkeys: false, webAuthn: true),
      data: factors,
    );
  }

  void _codesAndConfirm() {
    final plain = AccountSamples.config();
    final data = AccountSamples.full();
    const page = CodesPage(codes);

    AccountState confirm(ConfirmKind kind) =>
        AccountState(ConfirmAccountPage(kind));

    _add(const AccountState(CodesAccountPage(page)), plain, data: data);
    _add(
      AccountState(CodesAccountPage(page.withAckError(true))),
      plain,
      data: data,
    );
    _add(confirm(ConfirmKind.signOutEverywhere), plain, data: data);
    _add(
      confirm(ConfirmKind.signOutEverywhere),
      plain,
      variant: 'this-device',
      fields: const FormFields(includeThisDevice: true),
      data: data,
    );
    _add(
      confirm(ConfirmKind.signOutEverywhere),
      plain,
      variant: 'busy',
      activity: FormCommand.confirmChange,
      data: data,
    );
    _add(confirm(ConfirmKind.revokeAllDevices), plain, data: data);
  }
}
