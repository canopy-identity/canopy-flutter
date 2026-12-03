// The channel between the Dart API and each platform's Canopy SDK. Pigeon
// generates the Dart, Kotlin and Swift sides from this file; regenerate them
// with `dart run tool/generate_messages.dart` after any change here, and
// commit the generated files with it (CONTRIBUTING.md, "Generated files").
//
// Nothing here is public API: lib/src/platform.dart turns these messages into
// the package's own types.
import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartPackageName: 'canopy_flutter',
    dartOut: 'lib/src/messages.g.dart',
    kotlinOut: 'android/src/main/kotlin/com/canopyio/flutter/Messages.g.kt',
    kotlinOptions: KotlinOptions(package: 'com.canopyio.flutter'),
    swiftOut: 'ios/canopy_flutter/Sources/canopy_flutter/Messages.g.swift',
  ),
)
/// What a client is made from. Two clients with equal configurations share
/// one native client.
class ConfigurationMessage {
  ConfigurationMessage({
    required this.issuer,
    required this.clientId,
    required this.redirectUri,
    required this.scopes,
    this.postLogoutRedirectUri,
  });

  String issuer;
  String clientId;
  String redirectUri;
  List<String> scopes;
  String? postLogoutRedirectUri;
}

/// Which native error case a failure is.
enum ErrorKind { refused, unreachable, cancelled, unsupportedRedirectUri }

/// A native error, with every field its case carries.
class ErrorMessage {
  ErrorMessage({required this.kind});

  ErrorKind kind;

  /// Refused: the code, its description (`detail`), status and wait.
  String? code;
  String? detail;
  int? status;
  double? retryAfterSeconds;

  /// Unreachable: the address and why; unsupported redirect: the address.
  String? url;
  String? reason;
}

enum StatusMessage { loading, signedIn, signedOut }

class SnapshotMessage {
  SnapshotMessage({required this.status});

  StatusMessage status;

  /// The ID token's claims while signed in.
  Map<String, Object?>? claims;
  ErrorMessage? error;
}

enum PromptMessage { login, none }

class SignInMessage {
  PromptMessage? prompt;
  String? organization;
  String? loginHint;
  String? uiLocales;
}

class CheckMessage {
  CheckMessage({required this.permission});

  String permission;
  String? nodeId;
}

/// One check's outcome: `allowed`, or the error it failed with.
class CheckResultMessage {
  bool? allowed;
  ErrorMessage? error;
}

enum PermissionStateKind { loading, allowed, denied, error }

class PermissionStateMessage {
  PermissionStateMessage({required this.kind});

  PermissionStateKind kind;
  String? reason;
  ErrorMessage? error;
}

class RoleMessage {
  RoleMessage({required this.id, required this.name});

  String id;
  String name;
}

class OrganizationMessage {
  OrganizationMessage({
    required this.id,
    required this.name,
    required this.slug,
    required this.roles,
    required this.administers,
    required this.portalAccess,
  });

  String id;
  String name;
  String slug;
  List<RoleMessage> roles;
  bool administers;
  bool portalAccess;
}

enum OrganizationsStateKind { loading, loaded, error }

class OrganizationsStateMessage {
  OrganizationsStateMessage({required this.kind});

  OrganizationsStateKind kind;
  List<OrganizationMessage>? organizations;
  ErrorMessage? error;
}

/// Calls from Dart to the native SDK. Every call names its client by the
/// handle `open` returned. A failure is thrown as an error whose code is
/// `canopy` and whose details are an `ErrorMessage`.
@HostApi()
abstract class CanopyHostApi {
  /// The handle of the native client for `configuration`, made the first time
  /// it is asked for. The calling engine receives its changes from then on.
  int open(ConfigurationMessage configuration);

  @async
  void restoreSession(int client);

  @async
  void signIn(int client, SignInMessage options);

  @async
  void signOut(int client);

  @async
  String? getAccessToken(int client);

  @async
  void refresh(int client);

  @async
  SnapshotMessage getSnapshot(int client);

  @async
  bool isSignedIn(int client);

  @async
  Map<String, Object?>? getClaims(int client);

  @async
  Map<String, Object?>? getAccessTokenClaims(int client);

  /// Every check of one Dart frame. The native side asks them all of its SDK
  /// at once, so they land in one gathering window, and answers each in order.
  @async
  List<CheckResultMessage> checkPermissions(
    int client,
    List<CheckMessage> checks,
  );

  @async
  PermissionStateMessage getPermissionState(int client, CheckMessage check);

  @async
  List<String> listPermissions(int client);

  @async
  List<OrganizationMessage> listOrganizations(int client);

  @async
  OrganizationsStateMessage getOrganizationsState(int client);
}

/// Calls from the native SDK to Dart.
@FlutterApi()
abstract class CanopyFlutterApi {
  /// The session, a permission answer or the organizations changed;
  /// `snapshot` is the session now.
  void onChange(int client, SnapshotMessage snapshot);

  /// The session ended on its own: Canopy refused a refresh.
  void onSessionEnd(int client, ErrorMessage error);
}
