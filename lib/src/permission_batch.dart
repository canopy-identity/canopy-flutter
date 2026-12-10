import 'dart:async';

import 'errors.dart';
import 'messages.g.dart';
import 'types.dart';

/// The permission checks one frame asks of a client, crossing to the native
/// side in one message: every check asked before the current microtasks run
/// out goes together, so the native SDK sends those that need the API in one
/// request. Nothing here waits on a timer or keeps an answer.
class PermissionBatch {
  /// A batch that sends each frame's checks through `send`.
  PermissionBatch(this._send);

  final Future<List<CheckResultMessage>> Function(List<CheckMessage> checks)
  _send;

  final List<_PendingCheck> _queue = [];
  bool _flushScheduled = false;

  /// Whether the signed-in person holds [check]'s permission. Throws the
  /// check's failure as a [CanopyException].
  Future<bool> check(CanopyPermissionCheck check) async {
    final result = await _ask(check);
    final error = result.error;

    if (error != null) {
      throw exceptionOf(error);
    }

    return result.allowed ?? false;
  }

  /// [check] for several checks at once, answered in their order. Throws the
  /// first check's failure, if any fails.
  Future<List<bool>> checkAll(List<CanopyPermissionCheck> checks) async {
    final results = await Future.wait([
      for (final check in checks) _ask(check),
    ]);

    return [
      for (final result in results)
        if (result.error case final error?)
          throw exceptionOf(error)
        else
          result.allowed ?? false,
    ];
  }

  /// Queue [check] to cross with every other check asked before the current
  /// microtasks run out.
  Future<CheckResultMessage> _ask(CanopyPermissionCheck check) {
    final completer = Completer<CheckResultMessage>();

    _queue.add(_PendingCheck(check, completer));

    if (!_flushScheduled) {
      _flushScheduled = true;
      scheduleMicrotask(_flushSoon);
    }

    return completer.future;
  }

  void _flushSoon() {
    unawaited(_flush());
  }

  Future<void> _flush() async {
    _flushScheduled = false;

    final batch = List<_PendingCheck>.of(_queue);

    _queue.clear();

    // The same check asked twice in one frame crosses once.
    final unique = <CanopyPermissionCheck>[
      ...{for (final pending in batch) pending.check},
    ];

    try {
      final results = await _send([
        for (final check in unique)
          CheckMessage(permission: check.permission, nodeId: check.nodeId),
      ]);

      for (final pending in batch) {
        final index = unique.indexOf(pending.check);

        if (index < results.length) {
          pending.completer.complete(results[index]);
        } else {
          pending.completer.completeError(
            StateError('The native side answered fewer checks than asked.'),
          );
        }
      }
    } catch (error, stackTrace) {
      for (final pending in batch) {
        pending.completer.completeError(error, stackTrace);
      }
    }
  }
}

class _PendingCheck {
  _PendingCheck(this.check, this.completer);

  final CanopyPermissionCheck check;
  final Completer<CheckResultMessage> completer;
}
