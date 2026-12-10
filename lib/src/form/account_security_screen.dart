part of 'account_screens.dart';

/// The security settings: how you sign in, two-step verification while it is
/// on or can be set up, where you're signed in, and the trusted devices while
/// there are any.
extension AccountSecurityScreen on AccountScreens {
  /// The security settings showing [data].
  ScreenContent security(AccountOverview data, FormMessage? alert) {
    final security = data.security;
    final secondFactors = [
      for (final factor in data.factors)
        if (factor.countsAsSecondFactor) factor,
    ];
    final twoStepOn = secondFactors.isNotEmpty;
    final twoStepShown = twoStepOn || security.canAddSecondFactor;
    final sections = [
      SectionBlock(
        title: m(AccountWordingKey.signInSectionTitle),
        detail: m(AccountWordingKey.signInSectionDetail),
        icon: FormIcon.lock,
        blocks: [RowsBlock(_signInRows(data))],
      ),
      if (twoStepShown)
        SectionBlock(
          title: m(AccountWordingKey.twoStepSectionTitle),
          detail: m(
            twoStepOn
                ? AccountWordingKey.twoStepSectionDetail
                : AccountWordingKey.twoStepOffDetail,
          ),
          icon: FormIcon.key,
          badge: twoStepOn
              ? BadgeBlock(m(AccountWordingKey.twoStepStateOn))
              : BadgeBlock(
                  m(AccountWordingKey.twoStepStateOff),
                  BadgeTone.warning,
                ),
          blocks: [_twoStep(security, secondFactors)],
        ),
      SectionBlock(
        title: m(AccountWordingKey.signedInSectionTitle),
        detail: m(AccountWordingKey.signedInSectionDetail),
        icon: FormIcon.laptop,
        blocks: [_sessions(data.sessions, data.sessionsTotal)],
      ),
      if (data.devices.isNotEmpty)
        SectionBlock(
          title: m(AccountWordingKey.signedInTrustedTitle),
          detail: m(AccountWordingKey.signedInTrustedDetail),
          icon: FormIcon.shield,
          blocks: [_trusted(data.devices)],
        ),
    ];

    return ScreenContent(
      heading: m(AccountWordingKey.title),
      subtitle: m(AccountWordingKey.subtitle),
      alert: alert,
      sections: [
        for (final section in sections) [section],
      ],
      tabs: tabs(CanopyAccountStart.security),
      wide: true,
      sectionsOnCard: true,
    );
  }

  /// How you sign in: the address, the password, the passkeys that are not a
  /// second factor, and the providers. A row is left out only when there is
  /// nothing the person could do or know there; on this device, adding a
  /// passkey needs passkeys, and linking a provider needs the app's return
  /// address.
  List<ListRow> _signInRows(AccountOverview data) {
    final security = data.security;
    final profile = data.profile;

    return [
      ListRow(
        mark: const RowIcon(FormIcon.mail),
        title: m(AccountWordingKey.signInEmailLabel),
        detail: security.canChangeEmail
            ? profile.email
            : '${profile.email} · ${m(AccountWordingKey.signInEmailManaged)}',
        action: security.canChangeEmail
            ? RowButton(
                m(AccountWordingKey.signInChange),
                const OpenChange(ChangeEmailChange()),
              )
            : null,
      ),
      if (security.canChangePassword || security.canSetPassword)
        ListRow(
          mark: const RowIcon(FormIcon.lock),
          title: m(AccountWordingKey.signInPasswordLabel),
          detail: security.canChangePassword
              ? m(AccountWordingKey.passwordSet)
              : '${m(AccountWordingKey.passwordNotSet)} · '
                    '${m(AccountWordingKey.signInNotSetDetail)}',
          action: RowButton(
            m(
              security.canChangePassword
                  ? AccountWordingKey.signInChange
                  : AccountWordingKey.passwordSetLink,
            ),
            const OpenChange(PasswordChange()),
          ),
        ),
      for (final factor in data.factors)
        if (!factor.countsAsSecondFactor)
          ListRow(
            mark: const RowIcon(FormIcon.key),
            title: factor.label,
            detail:
                '${m(AccountWordingKey.signInPasskeyLabel)} · '
                '${_lastUse(factor)}',
            action: _removeMenu(factor),
          ),
      if (security.canAddSignInPasskey && platform.passkeys)
        ListRow(
          mark: const RowIcon(FormIcon.key),
          title: m(AccountWordingKey.signInPasskeyLabel),
          detail: m(AccountWordingKey.signInPasskeyAddDetail),
          action: RowButton(
            m(AccountWordingKey.signInPasskeyAddLink),
            const OpenChange(AddSignInPasskeyChange()),
          ),
        ),
      for (final link in data.links)
        ListRow(
          mark: RowProvider(
            AccountScreens.providerMark(link.kind?.rawValue ?? 'oidc'),
          ),
          title: link.label,
          detail: [
            ?link.email,
            m(AccountWordingKey.linkedAccountsLinkedOn, {
              'date': WordValue.of(date(link.linkedAt)),
            }),
          ].where((it) => it.isNotEmpty).join(' · '),
          action: RowMenu(_actions(link.label), [
            MenuItem(
              label: m(AccountWordingKey.linkedAccountsUnlinkLink),
              action: OpenChange(UnlinkChange(link.id)),
              danger: true,
            ),
          ]),
        ),
      if (hasReturnUrl)
        for (final provider in security.linkableSocialProviders)
          ListRow(
            mark: RowProvider(AccountScreens.providerMark(provider.kind)),
            title: provider.label,
            detail: m(AccountWordingKey.linkedAccountsNotLinked),
            action: RowButton(
              m(AccountWordingKey.linkedAccountsLinkLink),
              OpenChange(LinkChange(provider.slug)),
            ),
          ),
    ];
  }

  /// Two-step verification: the empty state with the first method to set
  /// up, or the second factors, the recovery codes, and the footer.
  Block _twoStep(
    CanopyAccountSecurity security,
    List<CanopyAccountFactor> secondFactors,
  ) {
    if (secondFactors.isEmpty) {
      return EmptyStateBlock(
        icon: FormIcon.key,
        title: m(AccountWordingKey.twoStepEmptyTitle),
        detail: m(AccountWordingKey.twoStepEmptyDetail),
        action: canAddMethod(security)
            ? SectionButton(
                label: m(AccountWordingKey.twoStepSetUpFirst),
                action: const OpenChange(AddSecondFactorChange()),
                style: SectionButtonStyle.primary,
                icon: FormIcon.plus,
              )
            : null,
      );
    }

    final rows = [
      for (final factor in secondFactors)
        ListRow(
          mark: RowIcon(
            factor.type == CanopyFactorType.totp
                ? FormIcon.phone
                : FormIcon.key,
          ),
          title: factor.label,
          badges: factor.allowed
              ? const []
              : [
                  BadgeBlock(
                    m(AccountWordingKey.factorsNotAllowed),
                    BadgeTone.warning,
                  ),
                ],
          detail: '${_factorType(factor)} · ${_lastUse(factor)}',
          action: _removeMenu(factor),
        ),
      ListRow(
        mark: const RowIcon(FormIcon.codes),
        title: m(AccountWordingKey.twoStepCodesTitle),
        detail: m(AccountWordingKey.twoStepCodesDetail, {
          'count': WordValue.ofInt(security.recoveryCodesRemaining),
        }),
        action: RowLink(
          m(AccountWordingKey.twoStepNewCodes),
          const OpenChange(RegenerateCodesChange()),
        ),
      ),
    ];
    final notAllowed = secondFactors.where((it) => !it.allowed).length;
    final notes = note(AccountWordingKey.twoStepFooterMethods, {
      'count': secondFactors.length,
    });
    final footerNote = notAllowed > 0
        ? [
            ...notes,
            const NoteRun(' · ', bold: false),
            ...note(AccountWordingKey.twoStepFooterNotAllowed, {
              'count': notAllowed,
            }),
          ]
        : notes;

    return RowsBlock(
      rows,
      RowsFooter(footerNote, [
        if (canAddMethod(security))
          SectionButton(
            label: m(AccountWordingKey.twoStepAddMethod),
            action: const OpenChange(AddSecondFactorChange()),
            style: SectionButtonStyle.secondary,
            icon: FormIcon.plus,
          ),
      ]),
    );
  }

  /// Where you're signed in: each session, this one marked, every other with
  /// Sign out.
  RowsBlock _sessions(List<CanopyAccountSession> listed, int total) {
    final rows = [for (final session in listed) _session(session)];

    return RowsBlock(
      rows,
      RowsFooter(
        total > listed.length
            ? note(AccountWordingKey.sessionsFooterMore, {
                'shown': listed.length,
                'total': total,
              })
            : note(AccountWordingKey.sessionsFooterCount, {
                'count': listed.length,
              }),
        [
          SectionButton(
            label: m(AccountWordingKey.signedInSignOutEverywhereElse),
            action: const OpenChange(SignOutEverywhereChange()),
            style: SectionButtonStyle.danger,
            icon: FormIcon.signOut,
          ),
        ],
      ),
    );
  }

  ListRow _session(CanopyAccountSession session) {
    final name = DeviceNames.name(
      session.userAgent,
      m(AccountWordingKey.sessionsUnknownDevice),
      words,
    );

    return ListRow(
      mark: RowIcon(DeviceNames.icon(session.userAgent)),
      title: name,
      badges: session.isCurrent
          ? [BadgeBlock(m(AccountWordingKey.sessionsThisDevice))]
          : const [],
      detail: [
        m(AccountWordingKey.sessionsSignedIn, {
          'date': WordValue.of(date(session.createdAt)),
        }),
        ?session.ipAddress,
      ].where((it) => it.isNotEmpty).join(' · '),
      action: session.isCurrent
          ? null
          : RowMenu(_actions(name), [
              MenuItem(
                label: m(AccountWordingKey.sessionsSignOutLink),
                action: SignOutSession(session.id),
                acts: true,
                danger: true,
                disabled: activity != null,
              ),
            ]),
    );
  }

  /// The trusted devices, each with Stop trusting.
  RowsBlock _trusted(List<CanopyTrustedDevice> devices) => RowsBlock(
    [for (final device in devices) _device(device)],
    RowsFooter(
      note(AccountWordingKey.signedInFooterTrusted, {'count': devices.length}),
      [
        SectionButton(
          label: m(AccountWordingKey.signedInStopTrustingAll),
          action: const OpenChange(StopTrustingDevicesChange()),
          style: SectionButtonStyle.secondary,
          icon: FormIcon.shieldOff,
        ),
      ],
    ),
  );

  ListRow _device(CanopyTrustedDevice device) {
    final name = DeviceNames.name(
      device.label,
      m(AccountWordingKey.trustedDevicesUnnamedDevice),
      words,
    );

    return ListRow(
      mark: const RowIcon(FormIcon.laptop),
      title: name,
      detail: m(AccountWordingKey.trustedDevicesLastSeen, {
        'date': WordValue.of(date(device.lastSeenAt)),
      }),
      action: RowMenu(_actions(name), [
        MenuItem(
          label: m(AccountWordingKey.signedInStopTrusting),
          action: StopTrustingDevice(device.id),
          acts: true,
          danger: true,
          disabled: activity != null,
        ),
      ]),
    );
  }

  /// What a row's menu is called: "Pixel actions".
  String _actions(String name) =>
      m(AccountWordingKey.twoStepActions, {'name': WordValue.of(name)});

  /// A passkey's or a second factor's menu, which removes it.
  RowAction _removeMenu(CanopyAccountFactor factor) =>
      RowMenu(_actions(factor.label), [
        MenuItem(
          label: m(AccountWordingKey.factorsRemoveLink),
          action: OpenChange(RemoveFactorChange(factor.id)),
          danger: true,
        ),
      ]);

  String _lastUse(CanopyAccountFactor factor) {
    final used = factor.lastUsedAt;

    return used == null
        ? m(AccountWordingKey.factorsNeverUsed)
        : m(AccountWordingKey.factorsLastUsed, {
            'date': WordValue.of(date(used)),
          });
  }

  /// A factor's type, by the key its type names (`factors.types.<type>`).
  String _factorType(CanopyAccountFactor factor) =>
      words.named('authHosted.mfaManage.factors.types.${factor.type.rawValue}');

  /// Whether the person can add a second factor on this device: the
  /// Environment allows one, and an authenticator app or a security key this
  /// device can run is among the kinds it offers. A security key needs native
  /// passkeys, so without them it is not offered at all.
  bool canAddMethod(CanopyAccountSecurity security) {
    final kinds = security.secondFactorKinds;

    return security.canAddSecondFactor &&
        (kinds.contains(CanopySecondFactorKind.totp) ||
            (kinds.contains(CanopySecondFactorKind.webauthn) &&
                platform.webAuthn));
  }
}
