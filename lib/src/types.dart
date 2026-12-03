import 'package:flutter/foundation.dart';

import 'errors.dart';
import 'messages.g.dart';

/// Where the session stands.
enum CanopySessionStatus {
  /// The stored session has not been read yet: until
  /// `CanopyClient.restoreSession`, the first call that needs a token, or a
  /// sign-in settles it.
  loading,

  /// Tokens are held.
  signedIn,

  /// Nobody is signed in.
  signedOut,
}

/// The session as an app renders it. `CanopyClient.snapshot` holds the latest
/// one, and `CanopyClient.changes` delivers each new one.
@immutable
class CanopySessionSnapshot {
  /// A snapshot with [status], and the [claims] and [error] it carries.
  const CanopySessionSnapshot({required this.status, this.claims, this.error});

  /// The snapshot before the native side has said anything.
  static const CanopySessionSnapshot loading = CanopySessionSnapshot(
    status: CanopySessionStatus.loading,
  );

  /// Where the session stands.
  final CanopySessionStatus status;

  /// The ID token's claims while signed in, else `null`.
  final CanopyIdTokenClaims? claims;

  /// Why the last sign-in failed or the session ended on its own, or `null`.
  /// [CanopyException.needsSignIn] means show your sign-in button.
  final CanopyException? error;

  /// Whether tokens are held.
  bool get isSignedIn => status == CanopySessionStatus.signedIn;
}

/// The claims of the signed-in person's ID token. The claims present depend
/// on the scopes asked for; the common ones are properties, and the `[]`
/// operator reads any other, such as the Environment's custom claims.
@immutable
class CanopyIdTokenClaims {
  /// Claims with these [values].
  const CanopyIdTokenClaims(this.values);

  /// Every claim: a `String`, a `bool`, an `int` (a whole number), a `double`
  /// (any other number), a `List<Object?>`, a `Map<Object?, Object?>`, or
  /// `null`.
  final Map<String, Object?> values;

  /// The claim [name], or `null` when the token does not carry it.
  Object? operator [](String name) => values[name];

  /// The identity's id: the stable user identifier.
  String get subject => _string(values['sub']) ?? '';

  /// The issuer: the Environment's issuer, or your custom auth domain.
  String get issuer => _string(values['iss']) ?? '';

  /// With the `email` scope.
  String? get email => _string(values['email']);

  /// With the `email` scope.
  bool? get emailVerified => _bool(values['email_verified']);

  /// With the `profile` scope.
  String? get name => _string(values['name']);

  /// The organization the session is inside, when the Environment's
  /// organizations are on.
  String? get organizationId => _string(values['org_id']);

  /// The person's roles in that organization, by name.
  List<String>? get organizationRoles => _strings(values['org_roles']);

  /// How the sign-in was proven: `pwd`, `otp`, `sso`, `hwk` for a passkey,
  /// plus `mfa` once a second factor was verified.
  List<String>? get authenticationMethods => _strings(values['amr']);
}

/// The claims of the current access token, read for display and gating only:
/// the app cannot check the token's signature, and your API must verify every
/// token it receives.
@immutable
class CanopyAccessTokenClaims {
  /// Claims with these [values].
  const CanopyAccessTokenClaims(this.values);

  /// Every claim, as [CanopyIdTokenClaims.values] holds them.
  final Map<String, Object?> values;

  /// The claim [name], or `null` when the token does not carry it.
  Object? operator [](String name) => values[name];

  /// The identity's id.
  String get subject => _string(values['sub']) ?? '';

  /// With the `permissions` scope: the keys the person holds anywhere in the
  /// Environment.
  List<String>? get permissions => _strings(values['permissions']);

  /// True when [permissions] did not all fit on the token, so a key missing
  /// from it is unknown.
  bool get permissionsOverflow =>
      _bool(values['permissions_overflow']) ?? false;

  /// The organization the session is inside.
  String? get organizationId => _string(values['org_id']);

  /// The person's roles in that organization, by name.
  List<String>? get organizationRoles => _strings(values['org_roles']);

  /// With the `permissions` scope, inside an organization: what the person
  /// holds there.
  List<String>? get organizationPermissions =>
      _strings(values['org_permissions']);

  /// True when [organizationPermissions] did not all fit on the token.
  bool get organizationPermissionsOverflow =>
      _bool(values['org_permissions_overflow']) ?? false;
}

String? _string(Object? value) => value is String ? value : null;

bool? _bool(Object? value) => value is bool ? value : null;

List<String>? _strings(Object? value) {
  if (value is! List<Object?>) {
    return null;
  }

  return [
    for (final item in value)
      if (item is String) item,
  ];
}

/// Whether the hosted pages may skip the form.
enum CanopyPrompt {
  /// Show the sign-in form whatever session the browser holds.
  login,

  /// Show no page: answer at once from the browser's Canopy session, or fail
  /// with an error whose [CanopyException.needsSignIn] is true.
  none,
}

/// One question about the signed-in person's own permission.
@immutable
class CanopyPermissionCheck {
  /// A check of [permission] at [nodeId], or anywhere without one.
  const CanopyPermissionCheck(this.permission, {this.nodeId});

  /// The permission key, for example `deals.read`.
  final String permission;

  /// The node to ask at, walking its ancestors. Without one, the question is
  /// whether the person holds the permission anywhere in the Environment.
  final String? nodeId;

  @override
  bool operator ==(Object other) =>
      other is CanopyPermissionCheck &&
      other.permission == permission &&
      other.nodeId == nodeId;

  @override
  int get hashCode => Object.hash(permission, nodeId);
}

/// What the client knows about one check. Show a gated control only on
/// [CanopyPermissionAllowed]: loading and failure hide it, so nothing appears
/// that the person cannot use.
@immutable
sealed class CanopyPermissionState {
  const CanopyPermissionState();
}

/// No answer yet.
final class CanopyPermissionLoading extends CanopyPermissionState {
  /// No answer yet.
  const CanopyPermissionLoading();
}

/// The person holds the permission.
final class CanopyPermissionAllowed extends CanopyPermissionState {
  /// The person holds the permission.
  const CanopyPermissionAllowed();
}

/// The person does not hold the permission.
final class CanopyPermissionDenied extends CanopyPermissionState {
  /// A denial, for [reason].
  const CanopyPermissionDenied(this.reason);

  /// The API's denial reason, `not_in_token` when the token's own list said
  /// so, or `signed_out`.
  final String? reason;
}

/// The check failed. It is asked again by the first check after its wait.
final class CanopyPermissionFailed extends CanopyPermissionState {
  /// A failure, with [error].
  const CanopyPermissionFailed(this.error);

  /// The failure.
  final CanopyException error;
}

/// An organization the signed-in person belongs to, as the API names it.
@immutable
class CanopyOrganization {
  /// An organization with these fields.
  const CanopyOrganization({
    required this.id,
    required this.name,
    required this.slug,
    required this.roles,
    required this.administers,
    required this.portalAccess,
  });

  /// The organization's id: what `CanopyClient.signIn` takes as its
  /// `organization` to switch into it.
  final String id;

  /// Its name.
  final String name;

  /// Its slug.
  final String slug;

  /// The roles the person holds at the organization, in effect now.
  final List<CanopyOrganizationRole> roles;

  /// A role held here manages the organization itself.
  final bool administers;

  /// The person administers something inside the organization.
  final bool portalAccess;
}

/// A role the person holds at an organization.
@immutable
class CanopyOrganizationRole {
  /// A role with [id] and [name].
  const CanopyOrganizationRole({required this.id, required this.name});

  /// The role's id.
  final String id;

  /// The role's name.
  final String name;
}

/// What the client knows about the person's organizations now.
@immutable
sealed class CanopyOrganizationsState {
  const CanopyOrganizationsState();
}

/// Not read yet.
final class CanopyOrganizationsLoading extends CanopyOrganizationsState {
  /// Not read yet.
  const CanopyOrganizationsLoading();
}

/// Read and held.
final class CanopyOrganizationsLoaded extends CanopyOrganizationsState {
  /// The [organizations], by name.
  const CanopyOrganizationsLoaded(this.organizations);

  /// The organizations, by name.
  final List<CanopyOrganization> organizations;
}

/// The read failed. It is asked again by the first read after its wait.
final class CanopyOrganizationsFailed extends CanopyOrganizationsState {
  /// A failure, with [error].
  const CanopyOrganizationsFailed(this.error);

  /// The failure.
  final CanopyException error;
}

// Conversions from the channel's messages, used by the client.

/// The snapshot a message describes.
CanopySessionSnapshot snapshotOf(SnapshotMessage message) {
  final claims = message.claims;
  final error = message.error;

  return CanopySessionSnapshot(
    status: switch (message.status) {
      StatusMessage.loading => CanopySessionStatus.loading,
      StatusMessage.signedIn => CanopySessionStatus.signedIn,
      StatusMessage.signedOut => CanopySessionStatus.signedOut,
    },
    claims: claims == null ? null : CanopyIdTokenClaims(claims),
    error: error == null ? null : exceptionOf(error),
  );
}

/// The permission state a message describes.
CanopyPermissionState permissionStateOf(PermissionStateMessage message) {
  final error = message.error;

  return switch (message.kind) {
    PermissionStateKind.loading => const CanopyPermissionLoading(),
    PermissionStateKind.allowed => const CanopyPermissionAllowed(),
    PermissionStateKind.denied => CanopyPermissionDenied(message.reason),
    PermissionStateKind.error => CanopyPermissionFailed(
      error == null
          ? const CanopyRefusedException(code: 'server_error')
          : exceptionOf(error),
    ),
  };
}

/// The organization a message describes.
CanopyOrganization organizationOf(OrganizationMessage message) =>
    CanopyOrganization(
      id: message.id,
      name: message.name,
      slug: message.slug,
      roles: [
        for (final role in message.roles)
          CanopyOrganizationRole(id: role.id, name: role.name),
      ],
      administers: message.administers,
      portalAccess: message.portalAccess,
    );

/// The organizations state a message describes.
CanopyOrganizationsState organizationsStateOf(
  OrganizationsStateMessage message,
) {
  final error = message.error;

  return switch (message.kind) {
    OrganizationsStateKind.loading => const CanopyOrganizationsLoading(),
    OrganizationsStateKind.loaded => CanopyOrganizationsLoaded([
      for (final organization
          in message.organizations ?? <OrganizationMessage>[])
        organizationOf(organization),
    ]),
    OrganizationsStateKind.error => CanopyOrganizationsFailed(
      error == null
          ? const CanopyRefusedException(code: 'server_error')
          : exceptionOf(error),
    ),
  };
}
