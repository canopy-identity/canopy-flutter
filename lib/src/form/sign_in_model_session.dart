part of 'sign_in_model.dart';

// Following the client's session: an invitation read for one person is read
// again when another is signed in.

/// Following the client's session.
extension SignInModelSession on SignInModel {
  /// Follows the client's session while the form is shown: each change reads
  /// an invitation again when it was read for someone else. It ends when the
  /// model is disposed, or with [stopFollowingSession].
  void followSession() {
    _following ??= client.changes.listen((_) {
      unawaited(sessionChanged());
    });
  }

  /// Stops following the client's session.
  void stopFollowingSession() {
    unawaited(_following?.cancel());
    _following = null;
  }

  /// Waits for the check made after an invitation screen was drawn, if one
  /// is out.
  Future<void> followingSettled() async {
    while (true) {
      final check = _check;

      if (check == null) {
        return;
      }

      _check = null;
      await check;
    }
  }

  /// Each invitation screen drawn asks whether it was read for the session
  /// held now.
  void _checkSessionAfterDraw() {
    if (_rereading) {
      return;
    }

    _check = sessionChanged();
  }

  /// An invitation read for one session while another is held now is read
  /// again, once, and shown; a session that changes while it is read leads to
  /// one more read, and none is dropped. Only an invitation for someone who
  /// already holds an account asks who is signed in, and nothing is read
  /// while the session is still being restored.
  Future<void> sessionChanged() async {
    final asked = state;
    final page = asked?.page;

    if (asked == null || page is! AcceptInvitePage) {
      return;
    }

    final invite = page.invite;

    if (invite == null) {
      return;
    }

    final holder =
        invite.intent == CanopyInvitationIntent.grant ||
        invite.intent == CanopyInvitationIntent.addToApp;

    if (page.refusal != null ||
        page.accepted != null ||
        !holder ||
        busy ||
        _rereading) {
      return;
    }

    final snapshot = await client.getSnapshot();

    if (_disposed || snapshot.status == CanopySessionStatus.loading) {
      return;
    }

    final held = snapshot.status == CanopySessionStatus.signedIn
        ? snapshot.identity?.email
        : null;

    if (held == page.readAs) {
      return;
    }

    _rereading = true;

    SignInState? next;

    try {
      next = await readInvitation(page.token);
    } on Exception {
      // An invitation that cannot be read again leaves the one read on
      // screen.
      next = null;
    }

    _rereading = false;

    if (next == null || _disposed) {
      return;
    }

    if (state == asked && !busy) {
      go(next);

      return;
    }

    // The screen moved on while this was read: ask again of what it shows
    // now.
    await sessionChanged();
  }

  /// The invitation, read with the session held now, and who that was. A
  /// refusal names why it can no longer be accepted, `invalid` when it names
  /// no reason of its own; an invitation that could not be read at all is
  /// thrown. A session still being restored as the form opens decides who
  /// the invitation is read as, so the read waits for it to settle.
  Future<SignInState> readInvitation(String token) async {
    if ((await client.getSnapshot()).status == CanopySessionStatus.loading) {
      await _sessionSettled();
    }

    final readAs = await _heldEmail();

    _signedInEmail = readAs;

    try {
      final invite = await client.getInvitation(token);

      return SignInState(
        AcceptInvitePage(token, invite: invite, readAs: readAs),
      );
    } on CanopyRefusedException catch (refused) {
      return SignInModel.invitationRefused(
        token,
        null,
        SignInFlow.inviteRefusals[refused.code] ?? InviteRefusal.invalid,
        refused,
      );
    }
  }

  /// Waits, at most [SignInModel.sessionSettle], for the session to be restored.
  Future<void> _sessionSettled() async {
    final settled = Completer<void>();
    final listening = client.changes.listen((snapshot) {
      if (snapshot.status != CanopySessionStatus.loading &&
          !settled.isCompleted) {
        settled.complete();
      }
    });

    try {
      if ((await client.getSnapshot()).status != CanopySessionStatus.loading) {
        return;
      }

      await settled.future.timeout(SignInModel.sessionSettle, onTimeout: () {});
    } finally {
      // Nothing is left to wait for once the listener is gone.
      unawaited(listening.cancel());
    }
  }
}
