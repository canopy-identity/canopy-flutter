import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'messages.g.dart';

/// Something the native side reported about one client.
@immutable
sealed class PlatformEvent {
  const PlatformEvent(this.client);

  /// The handle of the client it is about.
  final int client;
}

/// The session, a permission answer or the organizations changed.
final class ChangeEvent extends PlatformEvent {
  /// A change of `client`, whose session is now `snapshot`.
  const ChangeEvent(super.client, this.snapshot);

  /// The session after the change.
  final SnapshotMessage snapshot;
}

/// The session ended on its own.
final class SessionEndEvent extends PlatformEvent {
  /// The end of `client`'s session, for `error`.
  const SessionEndEvent(super.client, this.error);

  /// Why it ended.
  final ErrorMessage error;
}

/// Something the native side reported about one Direct API client. Its
/// handles are apart from the hosted clients': each kind counts its own.
@immutable
sealed class DirectPlatformEvent {
  const DirectPlatformEvent(this.client);

  /// The handle of the Direct API client it is about.
  final int client;
}

/// A Direct API client's session, a permission answer or the organizations
/// changed.
final class DirectChangeEvent extends DirectPlatformEvent {
  /// A change of `client`, whose session is now `snapshot`.
  const DirectChangeEvent(super.client, this.snapshot);

  /// The session after the change.
  final DirectSnapshotMessage snapshot;
}

/// A Direct API client's session ended on its own.
final class DirectSessionEndEvent extends DirectPlatformEvent {
  /// The end of `client`'s session, for `error`.
  const DirectSessionEndEvent(super.client, this.error);

  /// Why it ended.
  final ErrorMessage error;
}

/// The native side of the SDK, as the Dart API reaches it: the generated
/// channel on a device, a fake in tests.
///
/// Each call mirrors one call of `CanopyHostApi` in `messages.g.dart`, and
/// [events] carries what `CanopyFlutterApi` receives. The Direct API's calls
/// are [direct]'s, and [directEvents] carries what `CanopyDirectFlutterApi`
/// receives. The sign-in form's calls are [form]'s.
abstract class CanopyPlatform {
  /// The platform every new client uses: the channel to the native SDK.
  static CanopyPlatform get instance => _instance ??= PigeonCanopyPlatform();

  /// Replaces the platform new clients use, so tests can stand in for the
  /// native side.
  @visibleForTesting
  static set instance(CanopyPlatform platform) {
    _instance = platform;
  }

  static CanopyPlatform? _instance;

  /// What the native side reports, for every client.
  Stream<PlatformEvent> get events;

  /// The handle of the native client for `configuration`.
  Future<int> open(ConfigurationMessage configuration);

  /// See `CanopyClient.restoreSession`.
  Future<void> restoreSession(int client);

  /// See `CanopyClient.signIn`.
  Future<void> signIn(int client, SignInMessage options);

  /// See `CanopyClient.signOut`.
  Future<void> signOut(int client);

  /// See `CanopyClient.getAccessToken`.
  Future<String?> getAccessToken(int client);

  /// See `CanopyClient.refresh`.
  Future<void> refresh(int client);

  /// See `CanopyClient.getSnapshot`.
  Future<SnapshotMessage> getSnapshot(int client);

  /// See `CanopyClient.isSignedIn`.
  Future<bool> isSignedIn(int client);

  /// See `CanopyClient.getClaims`.
  Future<Map<String, Object?>?> getClaims(int client);

  /// See `CanopyClient.getAccessTokenClaims`.
  Future<Map<String, Object?>?> getAccessTokenClaims(int client);

  /// Every check of one frame, answered in their order.
  Future<List<CheckResultMessage>> checkPermissions(
    int client,
    List<CheckMessage> checks,
  );

  /// See `CanopyClient.getPermissionState`.
  Future<PermissionStateMessage> getPermissionState(
    int client,
    CheckMessage check,
  );

  /// See `CanopyClient.listPermissions`.
  Future<List<String>> listPermissions(int client);

  /// See `CanopyClient.listOrganizations`.
  Future<List<OrganizationMessage>> listOrganizations(int client);

  /// See `CanopyClient.getOrganizationsState`.
  Future<OrganizationsStateMessage> getOrganizationsState(int client);

  /// The Direct API's calls, one per call of `CanopyDirectClient`.
  CanopyDirectHostApi get direct;

  /// What the native side reports about every Direct API client.
  Stream<DirectPlatformEvent> get directEvents;

  /// The sign-in form's hand-offs to the system and the device's formats.
  CanopyFormHostApi get form;
}

/// The platform on a device: the channel Pigeon generates.
class PigeonCanopyPlatform extends CanopyPlatform implements CanopyFlutterApi {
  /// Listens for the native side's notifications from now on.
  PigeonCanopyPlatform() {
    CanopyFlutterApi.setUp(this);
    CanopyDirectFlutterApi.setUp(_DirectReceiver(_directEvents));
  }

  final CanopyHostApi _host = CanopyHostApi();

  @override
  final CanopyDirectHostApi direct = CanopyDirectHostApi();

  @override
  final CanopyFormHostApi form = CanopyFormHostApi();

  // Never closed: they live as long as the app, as the channel does.
  // ignore: close_sinks
  final StreamController<PlatformEvent> _events =
      StreamController<PlatformEvent>.broadcast();

  // ignore: close_sinks
  final StreamController<DirectPlatformEvent> _directEvents =
      StreamController<DirectPlatformEvent>.broadcast();

  @override
  Stream<PlatformEvent> get events => _events.stream;

  @override
  Stream<DirectPlatformEvent> get directEvents => _directEvents.stream;

  @override
  void onChange(int client, SnapshotMessage snapshot) {
    _events.add(ChangeEvent(client, snapshot));
  }

  @override
  void onSessionEnd(int client, ErrorMessage error) {
    _events.add(SessionEndEvent(client, error));
  }

  @override
  Future<int> open(ConfigurationMessage configuration) =>
      _host.open(configuration);

  @override
  Future<void> restoreSession(int client) => _host.restoreSession(client);

  @override
  Future<void> signIn(int client, SignInMessage options) =>
      _host.signIn(client, options);

  @override
  Future<void> signOut(int client) => _host.signOut(client);

  @override
  Future<String?> getAccessToken(int client) => _host.getAccessToken(client);

  @override
  Future<void> refresh(int client) => _host.refresh(client);

  @override
  Future<SnapshotMessage> getSnapshot(int client) => _host.getSnapshot(client);

  @override
  Future<bool> isSignedIn(int client) => _host.isSignedIn(client);

  @override
  Future<Map<String, Object?>?> getClaims(int client) =>
      _host.getClaims(client);

  @override
  Future<Map<String, Object?>?> getAccessTokenClaims(int client) =>
      _host.getAccessTokenClaims(client);

  @override
  Future<List<CheckResultMessage>> checkPermissions(
    int client,
    List<CheckMessage> checks,
  ) => _host.checkPermissions(client, checks);

  @override
  Future<PermissionStateMessage> getPermissionState(
    int client,
    CheckMessage check,
  ) => _host.getPermissionState(client, check);

  @override
  Future<List<String>> listPermissions(int client) =>
      _host.listPermissions(client);

  @override
  Future<List<OrganizationMessage>> listOrganizations(int client) =>
      _host.listOrganizations(client);

  @override
  Future<OrganizationsStateMessage> getOrganizationsState(int client) =>
      _host.getOrganizationsState(client);
}

/// What `CanopyDirectFlutterApi` receives, passed on as events. Apart from
/// [PigeonCanopyPlatform], whose `onChange` and `onSessionEnd` take the hosted
/// clients' messages.
class _DirectReceiver implements CanopyDirectFlutterApi {
  _DirectReceiver(this._events);

  final StreamController<DirectPlatformEvent> _events;

  @override
  void onChange(int client, DirectSnapshotMessage snapshot) {
    _events.add(DirectChangeEvent(client, snapshot));
  }

  @override
  void onSessionEnd(int client, ErrorMessage error) {
    _events.add(DirectSessionEndEvent(client, error));
  }
}

/// The code the native side gives every failure it reports as a Canopy error.
const String canopyErrorCode = 'canopy';

/// The Canopy error a channel failure carries, or `null` when it is not one.
ErrorMessage? errorMessageOf(Object error) {
  if (error is PlatformException && error.code == canopyErrorCode) {
    final details = error.details;

    if (details is ErrorMessage) {
      return details;
    }
  }

  return null;
}
