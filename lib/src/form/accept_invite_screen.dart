import '../direct_api_types.dart';
import 'blocks.dart';
import 'fields.dart';
import 'form_action.dart';
import 'form_state.dart';
import 'formats.dart';
import 'screen_content.dart';
import 'screens.dart';
import 'sign_up_screens.dart';
import 'signup_fields.dart';
import 'wording_key.dart';
import 'words.dart';

/// What every invitation screen for someone holding an account shares.
typedef _SharedInvite = ({
  String heading,
  String? context,
  Block? summary,
  Block? consent,
  FieldBlock email,
  Block submit,
});

/// The mark each refused invitation wears.
ScreenMark inviteRefusalMark(InviteRefusal refusal) => switch (refusal) {
  InviteRefusal.expired ||
  InviteRefusal.windowEnded => const ScreenMark(FormIcon.clock, MarkTone.quiet),
  InviteRefusal.accepted => const ScreenMark(
    FormIcon.success,
    MarkTone.success,
  ),
  InviteRefusal.superseded => const ScreenMark(FormIcon.mail, MarkTone.quiet),
  _ => const ScreenMark(FormIcon.lock, MarkTone.quiet),
};

/// The describers of an invitation.
extension AcceptInviteScreen on Screens {
  /// "Accept your invitation", as `#acceptInvite`, chosen by the invitation:
  /// `activate` asks for the names, the Environment's sign-up fields and a
  /// new password twice; `password_reset` for a new password twice;
  /// `add_to_app` and `grant` for the person's own password, or for nothing
  /// while they are signed in here as the invited address. Accept is never
  /// drawn where the API would refuse it.
  ScreenContent acceptInvite(AcceptInvitePage page, FormMessage? alert) {
    final invite = page.invite;
    final refusal = page.refusal;

    if (refusal != null || invite == null) {
      return inviteRefusal(refusal ?? InviteRefusal.invalid, page.endedAt);
    }

    final accepted = page.accepted;

    if (accepted != null) {
      return inviteAccepted(accepted);
    }

    final intent = invite.intent;
    final isReset = intent == CanopyInvitationIntent.passwordReset;
    final heading = t(
      isReset
          ? WordingKey.acceptInviteResetTitle
          : WordingKey.acceptInviteTitle,
    );
    final context = !isReset && invite.appName.isNotEmpty
        ? t(WordingKey.acceptInviteInvitedTo, {
            'app': WordValue.of(invite.appName),
          })
        : null;
    final summary = _offerSummary(invite);
    final organization = invite.organizationName;
    final consent =
        intent == CanopyInvitationIntent.grant && organization != null
        ? ConsentBlock(
            t(WordingKey.acceptInviteConsent, {
              'org': WordValue.of(organization),
            }),
          )
        : null;
    // Shown, not sent: the invitation already names the address.
    final readOnlyEmail = field(
      FieldName.email,
      FieldRole.email,
      t(WordingKey.acceptInviteEmailLabel),
      readOnly: true,
    );
    final submit = button(
      t(WordingKey.acceptInviteSubmit),
      FormCommand.acceptInvitation,
    );
    final _SharedInvite shared = (
      heading: heading,
      context: context,
      summary: summary,
      consent: consent,
      email: readOnlyEmail,
      submit: submit,
    );

    if (intent == CanopyInvitationIntent.grant ||
        intent == CanopyInvitationIntent.addToApp) {
      return _proveItIsYou(page, invite, alert, shared);
    }

    final password = field(
      FieldName.password,
      FieldRole.newPassword,
      t(WordingKey.acceptInvitePasswordLabel),
      error: page.errorField == PasswordField.password
          ? t(WordingKey.acceptInviteChooseDifferent)
          : null,
      submit: FormCommand.acceptInvitation,
    );
    final confirm = field(
      FieldName.confirmPassword,
      FieldRole.newPassword,
      t(WordingKey.acceptInviteConfirmLabel),
      note: t(WordingKey.acceptInvitePolicyHint, policy()),
      error: page.errorField == PasswordField.confirmPassword
          ? t(WordingKey.acceptInviteEnterSameTwice)
          : null,
      submit: FormCommand.acceptInvitation,
    );
    // A new person is asked what the invitation's Environment asks at
    // sign-up, the address shown and not typed; a reset asks a password.
    // Where the list places the password, both password fields go there; a
    // list without one, and a reset, ask them last.
    final asked = intent == CanopyInvitationIntent.activate
        ? askFields(
            invite.signupFields ?? const [],
            page.problems,
            t(WordingKey.acceptInviteFirstNameLabel),
            t(WordingKey.acceptInviteLastNameLabel),
            email: readOnlyEmail,
            password: password,
            confirm: confirm,
            submit: FormCommand.acceptInvitation,
          )
        : null;
    final placed = asked?.blocks.contains(password) ?? false;
    final askedSummary = asked?.summary;
    final blocks = <Block>[
      ?askedSummary,
      if (asked != null && summary != null) summary,
      ...?asked?.blocks,
      if (!placed) ...[password, confirm],
      button(
        t(
          isReset
              ? WordingKey.acceptInviteResetSubmit
              : WordingKey.acceptInviteSubmit,
        ),
        FormCommand.acceptInvitation,
      ),
    ];
    final focus = switch (page.errorField) {
      PasswordField.confirmPassword => const FieldFocus(
        FieldName.confirmPassword,
      ),
      PasswordField.password => const FieldFocus(FieldName.password),
      null =>
        askedSummary != null
            ? const ErrorSummaryFocus()
            : FieldFocus(
                asked?.refused.firstOrNull ??
                    asked?.opening ??
                    FieldName.password,
              ),
    };

    return ScreenContent(
      heading: heading,
      subtitle: t(
        isReset
            ? WordingKey.acceptInviteSubtitlePasswordReset
            : WordingKey.acceptInviteSubtitleActivate,
      ),
      context: context,
      alert: (asked?.stray ?? false) ? genericError() : alert,
      focus: focus,
      sections: [blocks],
    );
  }

  /// Someone already holding an account proves it is them. Which way is open
  /// to them decides what the screen draws: nothing to type while signed in
  /// here as the invited address; Sign out while signed in as someone else;
  /// their password; or, where the invitation takes no password, signing in
  /// first.
  ScreenContent _proveItIsYou(
    AcceptInvitePage page,
    CanopyInvitationInfo invite,
    FormMessage? alert,
    _SharedInvite shared,
  ) {
    final email = WordValue.of(invite.email);
    final isGrant = invite.intent == CanopyInvitationIntent.grant;
    // The API says whether the person signed in here is the invitee, from the
    // token the invitation was read with; absent, nobody is.
    final invitee = page.preferPassword ? null : invite.signedInAsInvitee;
    final passwordAllowed = invite.proofMethods.contains(
      CanopyInvitationProofMethod.password,
    );

    if (invitee == true) {
      return ScreenContent(
        heading: shared.heading,
        subtitle: t(WordingKey.acceptInviteSubtitleGrantSession, {
          'email': email,
        }),
        context: shared.context,
        alert: alert,
        sections: [
          [
            ?shared.summary,
            shared.email,
            WhoLineBlock(
              t(WordingKey.acceptInviteSignedInAs, {'email': email}),
              FormIcon.user,
              ok: true,
            ),
            ?shared.consent,
            shared.submit,
          ],
        ],
      );
    }

    if (invitee == false) {
      // The API never names who is signed in; the client knows it when the
      // session is its own.
      final signedIn = signedInEmail;

      return ScreenContent(
        heading: shared.heading,
        subtitle: t(WordingKey.acceptInviteSubtitleGrant),
        context: shared.context,
        alert: alert,
        sections: [
          [
            ?shared.summary,
            if (signedIn != null)
              WhoLineBlock(
                t(WordingKey.acceptInviteSignedInAsOther, {
                  'signedIn': WordValue.of(signedIn),
                  'email': email,
                }),
                FormIcon.user,
                ok: false,
              ),
            button(
              t(WordingKey.acceptInviteSignOut),
              FormCommand.signOutForInvitation,
              style: FormButtonStyle.secondary,
              isMain: false,
              icon: FormIcon.signOut,
            ),
            if (passwordAllowed)
              LinksBlock([
                link(
                  t(WordingKey.acceptInviteUsePassword),
                  FormCommand.useInvitePassword,
                ),
              ])
            else
              ParagraphBlock(
                t(WordingKey.acceptInviteSignOutThenReopen, {'email': email}),
              ),
          ],
        ],
      );
    }

    if (!passwordAllowed) {
      final organization = invite.organizationName;
      final required = invite.requiresSso && organization != null
          ? t(WordingKey.acceptInviteSignInRequiredSso, {
              'org': WordValue.of(organization),
            })
          : null;

      return ScreenContent(
        heading: shared.heading,
        subtitle: t(WordingKey.acceptInviteSubtitleGrant),
        context: shared.context,
        alert: alert,
        sections: [
          [
            ?shared.summary,
            WhoLineBlock(
              required ?? t(WordingKey.acceptInviteSignInRequired),
              FormIcon.sso,
              ok: false,
            ),
            ?shared.consent,
            button(
              t(WordingKey.acceptInviteSignInToAccept),
              FormCommand.signInFromInvitation,
            ),
            ParagraphBlock(t(WordingKey.acceptInviteSignInThenReopen)),
          ],
        ],
      );
    }

    final password = field(
      FieldName.password,
      FieldRole.currentPassword,
      t(WordingKey.acceptInvitePasswordLabel),
      note: isGrant ? t(WordingKey.acceptInviteExistingPasswordHint) : null,
      error: page.errorField == PasswordField.password
          ? t(WordingKey.acceptInviteCheckPassword)
          : null,
      submit: FormCommand.acceptInvitation,
    );

    return ScreenContent(
      heading: shared.heading,
      subtitle: t(
        isGrant
            ? WordingKey.acceptInviteSubtitleGrant
            : WordingKey.acceptInviteSubtitleAddToApp,
      ),
      context: shared.context,
      alert: alert,
      focus: const FieldFocus(FieldName.password),
      sections: [
        [
          ?shared.summary,
          shared.email,
          password,
          ?shared.consent,
          shared.submit,
        ],
      ],
    );
  }

  /// What the invitation offers in an organization: the organization, the
  /// access, when it starts and ends, and who sent it.
  Block? _offerSummary(CanopyInvitationInfo invite) {
    final organization = invite.organizationName;

    if (organization == null) {
      return null;
    }

    final starts = _startsLater(invite.effectiveFrom);
    final ends = invite.effectiveTo;
    final window = [
      if (starts != null)
        t(WordingKey.acceptInviteStarts, {
          'date': WordValue.of(formats.inviteDate(starts)),
        }),
      if (ends != null)
        t(WordingKey.acceptInviteEnds, {
          'date': WordValue.of(formats.inviteDate(ends)),
        }),
    ].join(' · ');
    final inviter = invite.inviterName;

    return SummaryBlock([
      SummaryItem(t(WordingKey.acceptInviteSummaryOrganization), organization),
      SummaryItem(
        t(WordingKey.acceptInviteSummaryAccess),
        accessLine(organization, invite.nodeName, invite.roleName),
      ),
      if (window.isNotEmpty)
        SummaryItem(t(WordingKey.acceptInviteSummaryWhen), window),
      if (inviter != null)
        SummaryItem(t(WordingKey.acceptInviteSummaryFrom), inviter),
    ], t(WordingKey.acceptInviteSummaryLabel));
  }

  /// "Agent at EU Office", "Agent at Acme", or the access with no role, as
  /// `#accessLine`.
  String accessLine(String? organization, String? node, String? role) {
    if (role == null) {
      return t(WordingKey.acceptInviteAccessNoRole);
    }

    return t(WordingKey.acceptInviteAccessAt, {
      'role': WordValue.of(role),
      'place': WordValue.of(node ?? organization ?? ''),
    });
  }

  /// [value] when it is a time still to come.
  String? _startsLater(String? value) {
    final date = value == null ? null : ValueFormats.parse(value);

    if (date == null) {
      return null;
    }

    return date.isAfter(now) ? value : null;
  }

  /// Why the invitation can no longer be accepted, each reason in its own
  /// words, as `#inviteRefusal`. Signing in is the way on for someone who now
  /// holds an account.
  ScreenContent inviteRefusal(InviteRefusal refusal, String? endedAt) {
    final mark = inviteRefusalMark(refusal);

    switch (refusal) {
      case InviteRefusal.windowEnded:
        return ScreenContent(
          heading: t(WordingKey.acceptInviteWindowEndedTitle),
          subtitle: endedAt == null
              ? t(WordingKey.acceptInviteUnavailableBody)
              : t(WordingKey.acceptInviteWindowEndedBody, {
                  'date': WordValue.of(formats.inviteDate(endedAt)),
                }),
          mark: mark,
        );
      case InviteRefusal.unavailable || InviteRefusal.inactive:
        return ScreenContent(
          heading: t(WordingKey.acceptInviteUnavailableTitle),
          subtitle: t(
            refusal == InviteRefusal.inactive
                ? WordingKey.acceptInviteInactiveBody
                : WordingKey.acceptInviteUnavailableBody,
          ),
          mark: mark,
        );
      default:
        final (title, body) = switch (refusal) {
          InviteRefusal.expired => (
            WordingKey.acceptInviteExpiredTitle,
            WordingKey.acceptInviteExpiredBody,
          ),
          InviteRefusal.revoked => (
            WordingKey.acceptInviteRevokedTitle,
            WordingKey.acceptInviteRevokedBody,
          ),
          InviteRefusal.accepted => (
            WordingKey.acceptInviteAcceptedTitle,
            WordingKey.acceptInviteAcceptedBody,
          ),
          InviteRefusal.superseded => (
            WordingKey.acceptInviteSupersededTitle,
            WordingKey.acceptInviteSupersededBody,
          ),
          _ => (
            WordingKey.acceptInviteInvalidTitle,
            WordingKey.acceptInviteInvalidBody,
          ),
        };

        return ScreenContent(
          heading: t(title),
          subtitle: t(body),
          mark: mark,
          sections: [
            [
              if (refusal == InviteRefusal.accepted)
                LinksBlock([
                  link(
                    t(WordingKey.commonSignIn),
                    FormCommand.signInFromInvitation,
                  ),
                ]),
            ],
          ],
        );
    }
  }

  /// The invitation accepted, said from what accepting did, with the way on,
  /// as `#inviteAccepted`. Accepting opens no session: signing in follows,
  /// with the address in.
  ScreenContent inviteAccepted(CanopyAcceptedInvitation accepted) {
    final isReset = accepted.intent == CanopyInvitationIntent.passwordReset;
    final organization = accepted.organizationName;
    FormMessage success(WordingKey key) =>
        FormMessage(MessageTone.success, t(key));

    if (organization == null) {
      // An Account invitation into no Environment names no application, and
      // leaves nowhere to sign in yet.
      if (accepted.appName == null && !isReset) {
        return ScreenContent(
          heading: t(WordingKey.acceptInviteTitle),
          alert: success(WordingKey.acceptInviteSuccessDirectoryOnly),
        );
      }

      return ScreenContent(
        heading: t(
          isReset
              ? WordingKey.acceptInviteResetTitle
              : WordingKey.acceptInviteTitle,
        ),
        alert: success(WordingKey.acceptInviteSuccess),
        sections: [
          [
            LinksBlock([
              link(
                t(WordingKey.commonSignIn),
                FormCommand.signInFromInvitation,
              ),
            ]),
          ],
        ],
      );
    }

    final access = accessLine(
      organization,
      accepted.nodeName,
      accepted.roleName,
    );
    final exit = button(
      t(WordingKey.acceptInviteContinue),
      FormCommand.signInFromInvitation,
    );
    const mark = ScreenMark(FormIcon.success, MarkTone.success);
    final org = {'org': WordValue.of(organization)};

    if (accepted.alreadyMember) {
      return ScreenContent(
        heading: t(WordingKey.acceptInviteAlreadyMemberTitle, org),
        subtitle: accepted.roleName == null
            ? null
            : t(WordingKey.acceptInviteAlreadyMemberAccess, {
                'access': WordValue.of(access),
              }),
        mark: mark,
        sections: [
          [exit],
        ],
      );
    }

    final starts = _startsLater(accepted.effectiveFrom);
    final line = starts != null
        ? t(WordingKey.acceptInviteJoinedStarts, {
            'access': WordValue.of(access),
            'date': WordValue.of(formats.inviteDate(starts)),
          })
        : t(WordingKey.acceptInviteJoinedAccess, {
            'access': WordValue.of(access),
          });

    return ScreenContent(
      heading: t(WordingKey.acceptInviteJoinedTitle, org),
      subtitle: accepted.intent == CanopyInvitationIntent.grant
          ? '$line ${t(WordingKey.acceptInviteJoinedOthersUnchanged)}'
          : line,
      mark: mark,
      sections: [
        [exit],
      ],
    );
  }
}
