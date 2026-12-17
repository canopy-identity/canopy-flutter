import 'dart:async';

import 'package:canopy_flutter/src/messages.g.dart';
import 'package:canopy_flutter/src/platform.dart';
import 'package:flutter/services.dart';

import 'fake_direct_host.dart';
import 'fake_form_host.dart';

/// One call the Dart API made of the native side.
class Call {
  Call(this.method, [this.arguments = const []]);

  final String method;
  final List<Object?> arguments;

  @override
  String toString() => '$method$arguments';
}

/// Stands in for the native side: records every call, answers from what a
/// test set, and sends the events a test asks for.
class FakePlatform extends CanopyPlatform {
  FakePlatform({this.handle = 7});

  final int handle;
  final List<Call> calls = [];
  final StreamController<PlatformEvent> _events =
      StreamController<PlatformEvent>.broadcast(sync: true);
  final StreamController<DirectPlatformEvent> _directEvents =
      StreamController<DirectPlatformEvent>.broadcast(sync: true);

  /// The Direct API's side.
  @override
  final FakeDirectHost direct = FakeDirectHost();

  /// The sign-in form's side.
  @override
  final FakeFormHost form = FakeFormHost();

  @override
  Stream<DirectPlatformEvent> get directEvents => _directEvents.stream;

  void sendDirectChange(DirectSnapshotMessage snapshot, {int? client}) {
    _directEvents.add(DirectChangeEvent(client ?? direct.handle, snapshot));
  }

  void sendDirectSessionEnd(ErrorMessage error, {int? client}) {
    _directEvents.add(DirectSessionEndEvent(client ?? direct.handle, error));
  }

  /// What `getSnapshot` answers.
  SnapshotMessage snapshot = SnapshotMessage(status: StatusMessage.loading);

  /// What each check answers, by permission and node; `allowed: false` when
  /// unset.
  final Map<String, CheckResultMessage> answers = {};

  /// Thrown by every call but `open` when set.
  Object? failure;

  /// Holds every `checkPermissions` answer until it completes, when set.
  Completer<void>? checkGate;

  /// Holds `open`'s answer until it completes, when set.
  Completer<void>? openGate;

  /// Thrown by `open` when set.
  Object? openFailure;

  /// Answers the calls that return something, when a test sets them.
  String? accessToken;
  Map<String, Object?>? claims;
  Map<String, Object?>? accessTokenClaims;
  PermissionStateMessage permissionState = PermissionStateMessage(
    kind: PermissionStateKind.loading,
  );
  List<String> permissions = [];
  List<OrganizationMessage> organizations = [];
  OrganizationsStateMessage organizationsState = OrganizationsStateMessage(
    kind: OrganizationsStateKind.loading,
  );

  /// The checks each `checkPermissions` message carried.
  List<List<CheckMessage>> get checkMessages => [
    for (final call in calls)
      if (call.method == 'checkPermissions')
        call.arguments[1]! as List<CheckMessage>,
  ];

  void sendChange(SnapshotMessage snapshot, {int? client}) {
    _events.add(ChangeEvent(client ?? handle, snapshot));
  }

  void sendSessionEnd(ErrorMessage error, {int? client}) {
    _events.add(SessionEndEvent(client ?? handle, error));
  }

  Future<void> close() async {
    await _events.close();
    await _directEvents.close();
  }

  static String key(CheckMessage check) =>
      '${check.permission}@${check.nodeId}';

  Future<T> _answer<T>(String method, List<Object?> arguments, T value) {
    calls.add(Call(method, arguments));

    final failure = this.failure;

    if (failure != null) {
      return Future<T>.error(failure);
    }

    return Future<T>.value(value);
  }

  @override
  Stream<PlatformEvent> get events => _events.stream;

  @override
  Future<int> open(ConfigurationMessage configuration) async {
    calls.add(Call('open', [configuration]));
    await openGate?.future;

    final failure = openFailure;

    if (failure != null) {
      throw failure;
    }

    return handle;
  }

  @override
  Future<void> restoreSession(int client) =>
      _answer('restoreSession', [client], null);

  @override
  Future<void> signIn(int client, SignInMessage options) =>
      _answer('signIn', [client, options], null);

  @override
  Future<void> signOut(int client) => _answer('signOut', [client], null);

  @override
  Future<String?> getAccessToken(int client) =>
      _answer('getAccessToken', [client], accessToken);

  @override
  Future<void> refresh(int client) => _answer('refresh', [client], null);

  @override
  Future<SnapshotMessage> getSnapshot(int client) =>
      _answer('getSnapshot', [client], snapshot);

  @override
  Future<bool> isSignedIn(int client) => _answer('isSignedIn', [
    client,
  ], snapshot.status == StatusMessage.signedIn);

  @override
  Future<Map<String, Object?>?> getClaims(int client) =>
      _answer('getClaims', [client], claims);

  @override
  Future<Map<String, Object?>?> getAccessTokenClaims(int client) =>
      _answer('getAccessTokenClaims', [client], accessTokenClaims);

  @override
  Future<List<CheckResultMessage>> checkPermissions(
    int client,
    List<CheckMessage> checks,
  ) async {
    calls.add(Call('checkPermissions', [client, checks]));
    await checkGate?.future;

    final failure = this.failure;

    if (failure != null) {
      throw failure;
    }

    return [
      for (final check in checks)
        answers[key(check)] ?? CheckResultMessage(allowed: false),
    ];
  }

  @override
  Future<PermissionStateMessage> getPermissionState(
    int client,
    CheckMessage check,
  ) => _answer('getPermissionState', [client, check], permissionState);

  @override
  Future<List<String>> listPermissions(int client) =>
      _answer('listPermissions', [client], permissions);

  @override
  Future<List<OrganizationMessage>> listOrganizations(int client) =>
      _answer('listOrganizations', [client], organizations);

  @override
  Future<OrganizationsStateMessage> getOrganizationsState(int client) =>
      _answer('getOrganizationsState', [client], organizationsState);
}

/// The failure the native side throws for `message`.
PlatformException canopyFailure(ErrorMessage message) =>
    PlatformException(code: 'canopy', message: 'for logs', details: message);
