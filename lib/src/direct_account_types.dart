import 'package:flutter/foundation.dart';

import 'direct_types.dart';
import 'messages.g.dart';

// The signed-in person's own account, field for field as Canopy's native SDKs
// give it. Times are ISO 8601 strings in UTC, as the API sends them.

/// A kind of second factor that may be added. An open set: a value the API
/// sends that no constant below names still reads, as itself.
extension type const CanopySecondFactorKind(String rawValue) implements Object {
  /// `totp`, an authenticator app.
  static const CanopySecondFactorKind totp = CanopySecondFactorKind('totp');

  /// `webauthn`, a security key or passkey.
  static const CanopySecondFactorKind webauthn = CanopySecondFactorKind(
    'webauthn',
  );
}

/// A proof the person can give for a step-up. An open set: a value the API
/// sends that no constant below names still reads, as itself.
extension type const CanopyStepUpProof(String rawValue) implements Object {
  /// `webauthn`: `CanopyDirectClient.stepUpWithPasskey`.
  static const CanopyStepUpProof webauthn = CanopyStepUpProof('webauthn');

  /// `totp`: `CanopyDirectClient.stepUpWithTotp`.
  static const CanopyStepUpProof totp = CanopyStepUpProof('totp');

  /// `recovery_code`: `CanopyDirectClient.stepUpWithRecoveryCode`.
  static const CanopyStepUpProof recoveryCode = CanopyStepUpProof(
    'recovery_code',
  );

  /// `password`: `CanopyDirectClient.stepUpWithPassword`.
  static const CanopyStepUpProof password = CanopyStepUpProof('password');

  /// `email_code`: `CanopyDirectClient.sendStepUpEmailCode`, then
  /// `CanopyDirectClient.stepUpWithEmailCode`.
  static const CanopyStepUpProof emailCode = CanopyStepUpProof('email_code');
}

/// The kind of a second factor or passkey the person holds. An open set: a
/// value the API sends that no constant below names still reads, as itself.
extension type const CanopyFactorType(String rawValue) implements Object {
  /// `totp`, an authenticator app.
  static const CanopyFactorType totp = CanopyFactorType('totp');

  /// `webauthn`, a security key or passkey.
  static const CanopyFactorType webauthn = CanopyFactorType('webauthn');
}

/// The signed-in person's profile, as `CanopyDirectClient.getProfile` reads
/// it.
@immutable
class CanopyAccountProfile {
  /// A value with these fields.
  const CanopyAccountProfile({
    required this.id,
    required this.email,
    required this.firstName,
    required this.lastName,
    this.avatarUrl,
    required this.emailVerified,
    required this.hasPassword,
    required this.emailManagedBySso,
    required this.nameManaged,
    required this.profile,
    required this.version,
    required this.createdAt,
  });

  /// The `id` the API sends.
  final String id;

  /// The `email` the API sends.
  final String email;

  /// The `first_name` the API sends.
  final String firstName;

  /// The `last_name` the API sends.
  final String lastName;

  /// The `avatar_url` the API sends.
  final String? avatarUrl;

  /// The `email_verified` the API sends.
  final bool emailVerified;

  /// Whether the person has a password. Decides the step-up proof when they
  /// hold no second factor: `password` when true, `email_code` when false.
  final bool hasPassword;

  /// Whether the address is managed by the person's identity provider, so it
  /// cannot be changed here. When true, leave out any way to change it.
  final bool emailManagedBySso;

  /// Whether the name comes from the organization's single sign-on or
  /// directory sync, so it cannot be changed here. When true, show the name
  /// without a way to edit it.
  final bool nameManaged;

  /// The person's answers to the Environment's own fields they may see, each
  /// under its field's key. A field with no answer is left out.
  final Map<String, CanopySignupAnswer> profile;

  /// The profile's version, which `CanopyDirectClient.updateProfile` sends
  /// back.
  final int version;

  /// The `created_at` the API sends.
  final String createdAt;

  @override
  bool operator ==(Object other) =>
      other is CanopyAccountProfile &&
      other.id == id &&
      other.email == email &&
      other.firstName == firstName &&
      other.lastName == lastName &&
      other.avatarUrl == avatarUrl &&
      other.emailVerified == emailVerified &&
      other.hasPassword == hasPassword &&
      other.emailManagedBySso == emailManagedBySso &&
      other.nameManaged == nameManaged &&
      mapEquals(other.profile, profile) &&
      other.version == version &&
      other.createdAt == createdAt;

  @override
  int get hashCode => Object.hashAll([
    id,
    email,
    firstName,
    lastName,
    avatarUrl,
    emailVerified,
    hasPassword,
    emailManagedBySso,
    nameManaged,
    Object.hashAllUnordered([
      for (final entry in profile.entries) Object.hash(entry.key, entry.value),
    ]),
    version,
    createdAt,
  ]);
}

/// What the person's account security allows now, as
/// `CanopyDirectClient.getSecurity` reads it.
@immutable
class CanopyAccountSecurity {
  /// A value with these fields.
  const CanopyAccountSecurity({
    required this.twoStepEnabled,
    required this.recoveryCodesRemaining,
    required this.canAddSecondFactor,
    required this.secondFactorKinds,
    required this.canAddSignInPasskey,
    required this.canSetPassword,
    required this.canChangePassword,
    required this.canChangeEmail,
    required this.stepUpProofs,
    required this.linkableSocialProviders,
  });

  /// Whether two-step verification is on: the person holds a factor that
  /// counts as a second factor in this Environment.
  final bool twoStepEnabled;

  /// How many unused recovery codes the person has left.
  final int recoveryCodesRemaining;

  /// Whether a second factor may be added: [secondFactorKinds] is not empty.
  final bool canAddSecondFactor;

  /// The second-factor kinds that may be added, in the order to offer them.
  final List<CanopySecondFactorKind> secondFactorKinds;

  /// Whether a passkey to sign in with may be added
  /// (`CanopyDirectClient.addSignInPasskey`).
  final bool canAddSignInPasskey;

  /// Whether the person has no password and may set one
  /// (`CanopyDirectClient.setPassword`).
  final bool canSetPassword;

  /// Whether the person has a password to change
  /// (`CanopyDirectClient.changePassword`).
  final bool canChangePassword;

  /// Whether the address may be changed
  /// (`CanopyDirectClient.requestEmailChange`).
  final bool canChangeEmail;

  /// The proofs the person can give for a step-up, in the order to offer
  /// them. Empty when they have no proof to give.
  final List<CanopyStepUpProof> stepUpProofs;

  /// The Environment's enabled social providers the person has not linked
  /// yet.
  final List<CanopyLinkableSocialProvider> linkableSocialProviders;

  @override
  bool operator ==(Object other) =>
      other is CanopyAccountSecurity &&
      other.twoStepEnabled == twoStepEnabled &&
      other.recoveryCodesRemaining == recoveryCodesRemaining &&
      other.canAddSecondFactor == canAddSecondFactor &&
      listEquals(other.secondFactorKinds, secondFactorKinds) &&
      other.canAddSignInPasskey == canAddSignInPasskey &&
      other.canSetPassword == canSetPassword &&
      other.canChangePassword == canChangePassword &&
      other.canChangeEmail == canChangeEmail &&
      listEquals(other.stepUpProofs, stepUpProofs) &&
      listEquals(other.linkableSocialProviders, linkableSocialProviders);

  @override
  int get hashCode => Object.hashAll([
    twoStepEnabled,
    recoveryCodesRemaining,
    canAddSecondFactor,
    Object.hashAll(secondFactorKinds),
    canAddSignInPasskey,
    canSetPassword,
    canChangePassword,
    canChangeEmail,
    Object.hashAll(stepUpProofs),
    Object.hashAll(linkableSocialProviders),
  ]);
}

/// A social provider the person may link
/// (`CanopyDirectClient.linkSocialAccount`).
@immutable
class CanopyLinkableSocialProvider {
  /// A value with these fields.
  const CanopyLinkableSocialProvider({
    required this.slug,
    required this.kind,
    required this.label,
  });

  /// The provider's slug, which the link calls take as `provider`.
  final String slug;

  /// The provider's kind, such as `google`.
  final String kind;

  /// The provider's display name.
  final String label;

  @override
  bool operator ==(Object other) =>
      other is CanopyLinkableSocialProvider &&
      other.slug == slug &&
      other.kind == kind &&
      other.label == label;

  @override
  int get hashCode => Object.hash(slug, kind, label);
}

/// One of the person's sessions, on any device.
@immutable
class CanopyAccountSession {
  /// A value with these fields.
  const CanopyAccountSession({
    required this.id,
    this.ipAddress,
    this.userAgent,
    required this.isCurrent,
    required this.createdAt,
    required this.expiresAt,
  });

  /// What `CanopyDirectClient.revokeSession` takes. It changes on every
  /// refresh; [isCurrent] is how a client finds its own row.
  final String id;

  /// The address the session was signed in from.
  final String? ipAddress;

  /// The user agent the session was signed in from.
  final String? userAgent;

  /// Whether this is the session this client holds. Mark it as this device,
  /// and do not offer to end it from the list: signing out ends it.
  final bool isCurrent;

  /// The `created_at` the API sends.
  final String createdAt;

  /// The `expires_at` the API sends.
  final String expiresAt;

  @override
  bool operator ==(Object other) =>
      other is CanopyAccountSession &&
      other.id == id &&
      other.ipAddress == ipAddress &&
      other.userAgent == userAgent &&
      other.isCurrent == isCurrent &&
      other.createdAt == createdAt &&
      other.expiresAt == expiresAt;

  @override
  int get hashCode =>
      Object.hash(id, ipAddress, userAgent, isCurrent, createdAt, expiresAt);
}

/// Where a page sits in a whole list.
@immutable
class CanopyPageInfo {
  /// A value with these fields.
  const CanopyPageInfo({
    required this.page,
    required this.take,
    required this.itemCount,
    required this.pageCount,
    required this.hasPreviousPage,
    required this.hasNextPage,
  });

  /// The page's number, from 1.
  final int page;

  /// How many items a page holds.
  final int take;

  /// How many items the whole list holds.
  final int itemCount;

  /// How many pages the whole list fills.
  final int pageCount;

  /// Whether a page comes before this one.
  final bool hasPreviousPage;

  /// Whether a page comes after this one.
  final bool hasNextPage;

  @override
  bool operator ==(Object other) =>
      other is CanopyPageInfo &&
      other.page == page &&
      other.take == take &&
      other.itemCount == itemCount &&
      other.pageCount == pageCount &&
      other.hasPreviousPage == hasPreviousPage &&
      other.hasNextPage == hasNextPage;

  @override
  int get hashCode => Object.hash(
    page,
    take,
    itemCount,
    pageCount,
    hasPreviousPage,
    hasNextPage,
  );
}

/// One page of the person's sessions, as `CanopyDirectClient.listSessions`
/// reads it.
@immutable
class CanopyAccountSessionPage {
  /// A page of [sessions].
  const CanopyAccountSessionPage({
    required this.sessions,
    required this.pagination,
  });

  /// The sessions on this page.
  final List<CanopyAccountSession> sessions;

  /// Where the page sits in the whole list.
  final CanopyPageInfo pagination;

  @override
  bool operator ==(Object other) =>
      other is CanopyAccountSessionPage &&
      listEquals(other.sessions, sessions) &&
      other.pagination == pagination;

  @override
  int get hashCode => Object.hash(Object.hashAll(sessions), pagination);
}

/// A second factor or passkey the person holds, as
/// `CanopyDirectClient.listMfaFactors` reads it.
@immutable
class CanopyAccountFactor {
  /// A value with these fields.
  const CanopyAccountFactor({
    required this.id,
    required this.type,
    required this.label,
    required this.enrolledAt,
    this.lastUsedAt,
    this.webauthnRpId,
    required this.secondFactor,
    required this.allowed,
    required this.countsAsSecondFactor,
  });

  /// What `CanopyDirectClient.removeMfaFactor` takes.
  final String id;

  /// An authenticator app (`totp`) or a security key or passkey
  /// (`webauthn`).
  final CanopyFactorType type;

  /// The name the person gave it.
  final String label;

  /// The `enrolled_at` the API sends.
  final String enrolledAt;

  /// The last time it answered a challenge; `null` until the first use.
  final String? lastUsedAt;

  /// For a passkey, the relying-party ID it was created under and the only
  /// domain it answers on; `null` for every other type.
  final String? webauthnRpId;

  /// Whether it was enrolled as a second factor. A passkey added only to sign
  /// in with is `false`.
  final bool secondFactor;

  /// Whether the Environment still accepts this kind of factor. One it no
  /// longer accepts stays listed so the person can remove it, but answers no
  /// challenge and proves no step-up.
  final bool allowed;

  /// Whether it counts as a second factor for this session: listed under
  /// two-step verification (`true`) or under how the person signs in
  /// (`false`).
  final bool countsAsSecondFactor;

  @override
  bool operator ==(Object other) =>
      other is CanopyAccountFactor &&
      other.id == id &&
      other.type == type &&
      other.label == label &&
      other.enrolledAt == enrolledAt &&
      other.lastUsedAt == lastUsedAt &&
      other.webauthnRpId == webauthnRpId &&
      other.secondFactor == secondFactor &&
      other.allowed == allowed &&
      other.countsAsSecondFactor == countsAsSecondFactor;

  @override
  int get hashCode => Object.hash(
    id,
    type,
    label,
    enrolledAt,
    lastUsedAt,
    webauthnRpId,
    secondFactor,
    allowed,
    countsAsSecondFactor,
  );
}

/// A second factor or passkey just added.
@immutable
class CanopyEnrolledFactor {
  /// A value with these fields.
  const CanopyEnrolledFactor({
    required this.id,
    required this.type,
    required this.label,
    required this.enrolledAt,
    this.lastUsedAt,
    this.webauthnRpId,
    required this.secondFactor,
  });

  /// What `CanopyDirectClient.removeMfaFactor` takes.
  final String id;

  /// An authenticator app (`totp`) or a security key or passkey
  /// (`webauthn`).
  final CanopyFactorType type;

  /// The name the person gave it.
  final String label;

  /// The `enrolled_at` the API sends.
  final String enrolledAt;

  /// The last time it answered a challenge; `null` until the first use.
  final String? lastUsedAt;

  /// For a passkey, the relying-party ID it was created under; `null` for
  /// every other type.
  final String? webauthnRpId;

  /// Whether it was enrolled as a second factor.
  final bool secondFactor;

  @override
  bool operator ==(Object other) =>
      other is CanopyEnrolledFactor &&
      other.id == id &&
      other.type == type &&
      other.label == label &&
      other.enrolledAt == enrolledAt &&
      other.lastUsedAt == lastUsedAt &&
      other.webauthnRpId == webauthnRpId &&
      other.secondFactor == secondFactor;

  @override
  int get hashCode => Object.hash(
    id,
    type,
    label,
    enrolledAt,
    lastUsedAt,
    webauthnRpId,
    secondFactor,
  );
}

/// An authenticator app being added, as
/// `CanopyDirectClient.startTotpEnrollment` begins it.
@immutable
class CanopyTotpEnrollmentStart {
  /// A value with these fields.
  const CanopyTotpEnrollmentStart({
    required this.enrollmentToken,
    required this.otpauthUri,
    required this.manualEntryKey,
  });

  /// What `CanopyDirectClient.verifyTotpEnrollment` takes, within five
  /// minutes.
  final String enrollmentToken;

  /// The `otpauth://` address for the authenticator app (render it as a QR
  /// code).
  final String otpauthUri;

  /// The secret to type in by hand, for a person who cannot scan.
  final String manualEntryKey;

  @override
  bool operator ==(Object other) =>
      other is CanopyTotpEnrollmentStart &&
      other.enrollmentToken == enrollmentToken &&
      other.otpauthUri == otpauthUri &&
      other.manualEntryKey == manualEntryKey;

  @override
  int get hashCode => Object.hash(enrollmentToken, otpauthUri, manualEntryKey);
}

/// An authenticator app added, with the person's recovery codes.
@immutable
class CanopyFactorEnrolled {
  /// A value with these fields.
  const CanopyFactorEnrolled({
    required this.factor,
    required this.recoveryCodes,
    required this.recoveryCodesGeneration,
  });

  /// The factor added.
  final CanopyEnrolledFactor factor;

  /// Single-use recovery codes. Show them once: Canopy keeps only their
  /// hashes.
  final List<String> recoveryCodes;

  /// The number of this batch of codes.
  final int recoveryCodesGeneration;

  @override
  bool operator ==(Object other) =>
      other is CanopyFactorEnrolled &&
      other.factor == factor &&
      listEquals(other.recoveryCodes, recoveryCodes) &&
      other.recoveryCodesGeneration == recoveryCodesGeneration;

  @override
  int get hashCode => Object.hash(
    factor,
    Object.hashAll(recoveryCodes),
    recoveryCodesGeneration,
  );
}

/// A security key or passkey added.
@immutable
class CanopyKeyEnrolled {
  /// A value with these fields.
  const CanopyKeyEnrolled({
    required this.factor,
    this.recoveryCodes,
    this.recoveryCodesGeneration,
  });

  /// The key added.
  final CanopyEnrolledFactor factor;

  /// Single-use recovery codes, for a first factor only; `null` otherwise.
  /// Show them once.
  final List<String>? recoveryCodes;

  /// The number of the batch of codes, when codes were issued.
  final int? recoveryCodesGeneration;

  @override
  bool operator ==(Object other) =>
      other is CanopyKeyEnrolled &&
      other.factor == factor &&
      listEquals(other.recoveryCodes, recoveryCodes) &&
      other.recoveryCodesGeneration == recoveryCodesGeneration;

  @override
  int get hashCode => Object.hash(
    factor,
    recoveryCodes == null ? null : Object.hashAll(recoveryCodes!),
    recoveryCodesGeneration,
  );
}

/// A new batch of recovery codes, as
/// `CanopyDirectClient.regenerateRecoveryCodes` makes it. The batch before it
/// stops working.
@immutable
class CanopyRecoveryCodes {
  /// A value with these fields.
  const CanopyRecoveryCodes({
    required this.recoveryCodes,
    required this.recoveryCodesGeneration,
  });

  /// Single-use recovery codes. Show them once.
  final List<String> recoveryCodes;

  /// The number of this batch.
  final int recoveryCodesGeneration;

  @override
  bool operator ==(Object other) =>
      other is CanopyRecoveryCodes &&
      listEquals(other.recoveryCodes, recoveryCodes) &&
      other.recoveryCodesGeneration == recoveryCodesGeneration;

  @override
  int get hashCode =>
      Object.hash(Object.hashAll(recoveryCodes), recoveryCodesGeneration);
}

/// A device that skips the second factor, as
/// `CanopyDirectClient.listTrustedDevices` reads it.
@immutable
class CanopyTrustedDevice {
  /// A value with these fields.
  const CanopyTrustedDevice({
    required this.id,
    required this.environmentId,
    this.label,
    this.ipAddress,
    required this.createdAt,
    required this.lastSeenAt,
    required this.expiresAt,
  });

  /// What `CanopyDirectClient.revokeTrustedDevice` takes.
  final String id;

  /// The Environment the device was trusted under.
  final String environmentId;

  /// A short name read from the device's user agent when it was trusted.
  final String? label;

  /// The address it was trusted from.
  final String? ipAddress;

  /// The `created_at` the API sends.
  final String createdAt;

  /// The last sign-in it skipped the second factor for.
  final String lastSeenAt;

  /// The `expires_at` the API sends.
  final String expiresAt;

  @override
  bool operator ==(Object other) =>
      other is CanopyTrustedDevice &&
      other.id == id &&
      other.environmentId == environmentId &&
      other.label == label &&
      other.ipAddress == ipAddress &&
      other.createdAt == createdAt &&
      other.lastSeenAt == lastSeenAt &&
      other.expiresAt == expiresAt;

  @override
  int get hashCode => Object.hash(
    id,
    environmentId,
    label,
    ipAddress,
    createdAt,
    lastSeenAt,
    expiresAt,
  );
}

/// A step-up proof the client now holds: the person proved themselves again,
/// so the calls that ask for one go through until [expiresAt]. The proof
/// itself stays in the native client.
@immutable
class CanopyStepUpHeld {
  /// A proof held until [expiresAt].
  const CanopyStepUpHeld({required this.expiresAt});

  /// When the proof expires, as the API sent it.
  final String expiresAt;

  @override
  bool operator ==(Object other) =>
      other is CanopyStepUpHeld && other.expiresAt == expiresAt;

  @override
  int get hashCode => expiresAt.hashCode;
}

// Conversions from the channel's messages, used by the client.

/// The `CanopyAccountProfile` a message describes.
CanopyAccountProfile accountProfileOf(AccountProfileMessage message) =>
    CanopyAccountProfile(
      id: message.id,
      email: message.email,
      firstName: message.firstName,
      lastName: message.lastName,
      avatarUrl: message.avatarUrl,
      emailVerified: message.emailVerified,
      hasPassword: message.hasPassword,
      emailManagedBySso: message.emailManagedBySso,
      nameManaged: message.nameManaged,
      profile: message.profile.map(
        (key, answer) => MapEntry(key, signupAnswerOf(answer)),
      ),
      version: message.version,
      createdAt: message.createdAt,
    );

/// The `CanopyAccountSecurity` a message describes.
CanopyAccountSecurity accountSecurityOf(AccountSecurityMessage message) =>
    CanopyAccountSecurity(
      twoStepEnabled: message.twoStepEnabled,
      recoveryCodesRemaining: message.recoveryCodesRemaining,
      canAddSecondFactor: message.canAddSecondFactor,
      secondFactorKinds: [
        for (final kind in message.secondFactorKinds)
          CanopySecondFactorKind(kind),
      ],
      canAddSignInPasskey: message.canAddSignInPasskey,
      canSetPassword: message.canSetPassword,
      canChangePassword: message.canChangePassword,
      canChangeEmail: message.canChangeEmail,
      stepUpProofs: [
        for (final proof in message.stepUpProofs) CanopyStepUpProof(proof),
      ],
      linkableSocialProviders: [
        for (final provider in message.linkableSocialProviders)
          linkableSocialProviderOf(provider),
      ],
    );

/// The `CanopyLinkableSocialProvider` a message describes.
CanopyLinkableSocialProvider linkableSocialProviderOf(
  LinkableSocialProviderMessage message,
) => CanopyLinkableSocialProvider(
  slug: message.slug,
  kind: message.kind,
  label: message.label,
);

/// The `CanopyAccountSession` a message describes.
CanopyAccountSession accountSessionOf(AccountSessionMessage message) =>
    CanopyAccountSession(
      id: message.id,
      ipAddress: message.ipAddress,
      userAgent: message.userAgent,
      isCurrent: message.isCurrent,
      createdAt: message.createdAt,
      expiresAt: message.expiresAt,
    );

/// The `CanopyPageInfo` a message describes.
CanopyPageInfo pageInfoOf(PageInfoMessage message) => CanopyPageInfo(
  page: message.page,
  take: message.take,
  itemCount: message.itemCount,
  pageCount: message.pageCount,
  hasPreviousPage: message.hasPreviousPage,
  hasNextPage: message.hasNextPage,
);

/// The `CanopyAccountSessionPage` a message describes.
CanopyAccountSessionPage accountSessionPageOf(
  AccountSessionPageMessage message,
) => CanopyAccountSessionPage(
  sessions: [for (final session in message.sessions) accountSessionOf(session)],
  pagination: pageInfoOf(message.pagination),
);

/// The `CanopyAccountFactor` a message describes.
CanopyAccountFactor accountFactorOf(AccountFactorMessage message) =>
    CanopyAccountFactor(
      id: message.id,
      type: CanopyFactorType(message.type),
      label: message.label,
      enrolledAt: message.enrolledAt,
      lastUsedAt: message.lastUsedAt,
      webauthnRpId: message.webauthnRpId,
      secondFactor: message.secondFactor,
      allowed: message.allowed,
      countsAsSecondFactor: message.countsAsSecondFactor,
    );

/// The `CanopyEnrolledFactor` a message describes.
CanopyEnrolledFactor enrolledFactorOf(EnrolledFactorMessage message) =>
    CanopyEnrolledFactor(
      id: message.id,
      type: CanopyFactorType(message.type),
      label: message.label,
      enrolledAt: message.enrolledAt,
      lastUsedAt: message.lastUsedAt,
      webauthnRpId: message.webauthnRpId,
      secondFactor: message.secondFactor,
    );

/// The `CanopyTotpEnrollmentStart` a message describes.
CanopyTotpEnrollmentStart totpEnrollmentStartOf(
  TotpEnrollmentStartMessage message,
) => CanopyTotpEnrollmentStart(
  enrollmentToken: message.enrollmentToken,
  otpauthUri: message.otpauthUri,
  manualEntryKey: message.manualEntryKey,
);

/// The `CanopyFactorEnrolled` a message describes.
CanopyFactorEnrolled factorEnrolledOf(FactorEnrolledMessage message) =>
    CanopyFactorEnrolled(
      factor: enrolledFactorOf(message.factor),
      recoveryCodes: message.recoveryCodes,
      recoveryCodesGeneration: message.recoveryCodesGeneration,
    );

/// The `CanopyKeyEnrolled` a message describes.
CanopyKeyEnrolled keyEnrolledOf(KeyEnrolledMessage message) =>
    CanopyKeyEnrolled(
      factor: enrolledFactorOf(message.factor),
      recoveryCodes: message.recoveryCodes,
      recoveryCodesGeneration: message.recoveryCodesGeneration,
    );

/// The `CanopyRecoveryCodes` a message describes.
CanopyRecoveryCodes recoveryCodesOf(RecoveryCodesMessage message) =>
    CanopyRecoveryCodes(
      recoveryCodes: message.recoveryCodes,
      recoveryCodesGeneration: message.recoveryCodesGeneration,
    );

/// The `CanopyTrustedDevice` a message describes.
CanopyTrustedDevice trustedDeviceOf(TrustedDeviceMessage message) =>
    CanopyTrustedDevice(
      id: message.id,
      environmentId: message.environmentId,
      label: message.label,
      ipAddress: message.ipAddress,
      createdAt: message.createdAt,
      lastSeenAt: message.lastSeenAt,
      expiresAt: message.expiresAt,
    );

/// The `CanopyStepUpHeld` a message describes.
CanopyStepUpHeld stepUpHeldOf(StepUpHeldMessage message) =>
    CanopyStepUpHeld(expiresAt: message.expiresAt);
