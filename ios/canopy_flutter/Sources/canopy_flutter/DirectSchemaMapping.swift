import Canopy
import Foundation

// The Canopy SDK for iOS's Direct API reads as the channel's messages, field for field. An open
// set of values crosses as its raw value. None of these carries a session token.

extension DirectAuthConfig {
  var message: DirectAuthConfigMessage {
    DirectAuthConfigMessage(
      environmentId: environmentID,
      passwordLoginEnabled: passwordLoginEnabled,
      emailOtpLoginEnabled: emailOtpLoginEnabled,
      passkeyLoginEnabled: passkeyLoginEnabled,
      nativePasskeysAvailable: nativePasskeysAvailable,
      ssoLoginEnabled: ssoLoginEnabled,
      socialProviders: socialProviders.map(\.message),
      allowSelfSignup: allowSelfSignup,
      organizationsCreateOnSignup: organizationsCreateOnSignup,
      organizationsMembershipRequired: organizationsMembershipRequired,
      requireCaptchaLogin: requireCaptchaLogin,
      requireCaptchaSignup: requireCaptchaSignup,
      authLinksBaseUrl: authLinksBaseURL,
      mfaTrustedDeviceDays: Int64(mfaTrustedDeviceDays),
      passwordPolicy: passwordPolicy.message,
      branding: branding.message,
      signupFields: signupFields.map(\.message),
      productDisplayName: productDisplayName,
      languages: languages,
      defaultLanguage: defaultLanguage
    )
  }
}

extension SocialProvider {
  var message: SocialProviderMessage {
    SocialProviderMessage(
      slug: slug,
      kind: kind.rawValue,
      displayName: displayName
    )
  }
}

extension PasswordPolicy {
  var message: PasswordPolicyMessage {
    PasswordPolicyMessage(
      minLength: Int64(minLength),
      maxLength: Int64(maxLength),
      requireUppercase: requireUppercase,
      requireLowercase: requireLowercase,
      requireNumbers: requireNumbers,
      requireSpecialChar: requireSpecialChar,
      breachCheck: breachCheck
    )
  }
}

extension DirectAuthBranding {
  var message: DirectAuthBrandingMessage {
    DirectAuthBrandingMessage(
      productName: productName,
      logoUrl: logoURL,
      logoKind: logoKind.rawValue,
      hostedProductName: hostedProductName.rawValue,
      hostedLogo: hostedLogo.rawValue,
      logoDarkUrl: logoDarkURL,
      faviconUrl: faviconURL,
      colorScheme: colorScheme.rawValue,
      primaryColor: primaryColor,
      backgroundColor: backgroundColor,
      textColor: textColor,
      surfaceColor: surfaceColor,
      primaryDarkColor: primaryDarkColor,
      backgroundDarkColor: backgroundDarkColor,
      textDarkColor: textDarkColor,
      surfaceDarkColor: surfaceDarkColor,
      layout: layout.rawValue,
      backgroundStyle: backgroundStyle.rawValue,
      gradientStartColor: gradientStartColor,
      gradientEndColor: gradientEndColor,
      gradientStartDarkColor: gradientStartDarkColor,
      gradientEndDarkColor: gradientEndDarkColor,
      backgroundImageUrl: backgroundImageURL,
      backgroundImageDarkUrl: backgroundImageDarkURL,
      panelHeading: panelHeading,
      panelText: panelText,
      panelImageUrl: panelImageURL,
      panelImageDarkUrl: panelImageDarkURL,
      cornerRadius: cornerRadius.rawValue,
      cardStyle: cardStyle.rawValue,
      cardShadow: cardShadow.rawValue,
      headingFont: headingFont,
      bodyFont: bodyFont,
      supportUrl: supportURL,
      termsUrl: termsURL,
      privacyUrl: privacyURL,
      noticeHtml: noticeHtml,
      footerHtml: footerHtml,
      attribution: attribution
    )
  }
}

extension SignupField {
  var message: SignupFieldMessage {
    SignupFieldMessage(
      key: key,
      type: type.rawValue,
      required: required,
      label: label,
      helpText: helpText,
      personCanSee: personCanSee,
      personCanEdit: personCanEdit,
      choices: choices?.map(\.message),
      maxLength: maxLength.map { Int64($0) },
      min: min,
      max: max,
      pattern: pattern,
      patternMessage: patternMessage
    )
  }
}

extension SignupFieldChoice {
  var message: SignupFieldChoiceMessage {
    SignupFieldChoiceMessage(
      value: value,
      label: label
    )
  }
}

extension DirectAuthText {
  var message: DirectAuthTextMessage {
    DirectAuthTextMessage(
      language: language,
      direction: direction.rawValue,
      texts: texts,
      refusals: refusals
    )
  }
}

extension DirectAuthTheme {
  var message: DirectAuthThemeMessage {
    DirectAuthThemeMessage(
      colorScheme: colorScheme.rawValue,
      light: light.message,
      dark: dark.message,
      radius: radius.message,
      card: card.message,
      fonts: fonts.message,
      brand: brand?.message,
      metrics: metrics.message
    )
  }
}

extension DirectAuthThemeColors {
  var message: DirectAuthThemeColorsMessage {
    DirectAuthThemeColorsMessage(
      background: background,
      footer: footer,
      surface: surface,
      surface2: surface2,
      surface3: surface3,
      fieldBackground: fieldBackground,
      text: text,
      textSecondary: textSecondary,
      textMuted: textMuted,
      line: line,
      fieldBorder: fieldBorder,
      button: button,
      buttonText: buttonText,
      buttonHover: buttonHover,
      link: link,
      focus: focus,
      tint: tint,
      tintStrong: tintStrong,
      error: error,
      dangerButton: dangerButton,
      dangerButtonText: dangerButtonText,
      status: status.message
    )
  }
}

extension DirectAuthThemeStatuses {
  var message: DirectAuthThemeStatusesMessage {
    DirectAuthThemeStatusesMessage(
      red: red.message,
      green: green.message,
      amber: amber.message
    )
  }
}

extension DirectAuthThemeStatus {
  var message: DirectAuthThemeStatusMessage {
    DirectAuthThemeStatusMessage(
      accent: accent,
      tint: tint,
      line: line,
      ink: ink
    )
  }
}

extension DirectAuthThemeRadius {
  var message: DirectAuthThemeRadiusMessage {
    DirectAuthThemeRadiusMessage(
      card: card,
      mark: mark,
      panel: panel,
      icon: icon,
      control: control
    )
  }
}

extension DirectAuthThemeCard {
  var message: DirectAuthThemeCardMessage {
    DirectAuthThemeCardMessage(
      bordered: bordered,
      borderWidth: borderWidth,
      shadow: shadow.map(\.message)
    )
  }
}

extension DirectAuthThemeShadowLayer {
  var message: DirectAuthThemeShadowLayerMessage {
    DirectAuthThemeShadowLayerMessage(
      x: x,
      y: y,
      blur: blur,
      spread: spread,
      color: color,
      opacity: opacity
    )
  }
}

extension DirectAuthThemeFonts {
  var message: DirectAuthThemeFontsMessage {
    DirectAuthThemeFontsMessage(
      body: body?.message,
      heading: heading?.message
    )
  }
}

extension DirectAuthThemeFont {
  var message: DirectAuthThemeFontMessage {
    DirectAuthThemeFontMessage(
      family: family,
      kind: kind.rawValue
    )
  }
}

extension DirectAuthThemeBrand {
  var message: DirectAuthThemeBrandMessage {
    DirectAuthThemeBrandMessage(
      logo: logo?.message,
      name: name
    )
  }
}

extension DirectAuthThemeLogo {
  var message: DirectAuthThemeLogoMessage {
    DirectAuthThemeLogoMessage(
      kind: kind.rawValue,
      url: url,
      darkUrl: darkURL,
      alt: alt
    )
  }
}

extension DirectAuthThemeMetrics {
  var message: DirectAuthThemeMetricsMessage {
    DirectAuthThemeMetricsMessage(
      text: text.message,
      card: card.message,
      brand: brand.message,
      heading: heading.message,
      spacing: spacing.message,
      fields: fields.message,
      buttons: buttons.message,
      links: links.message,
      alerts: alerts.message,
      checkbox: checkbox.message,
      methodRows: methodRows.message,
      codes: codes.message,
      qr: qr.message,
      tabs: tabs.message,
      footer: footer.message,
      compact: compact.message
    )
  }
}

extension DirectAuthThemeTextMetrics {
  var message: DirectAuthThemeTextMetricsMessage {
    DirectAuthThemeTextMetricsMessage(
      fontSize: fontSize,
      lineHeight: lineHeight
    )
  }
}

extension DirectAuthThemeCardMetrics {
  var message: DirectAuthThemeCardMetricsMessage {
    DirectAuthThemeCardMetricsMessage(
      paddingTop: paddingTop,
      paddingInline: paddingInline,
      paddingBottom: paddingBottom,
      maxWidth: maxWidth,
      wideMaxWidth: wideMaxWidth,
      columnGap: columnGap,
      pagePaddingBlock: pagePaddingBlock,
      pagePaddingInline: pagePaddingInline
    )
  }
}

extension DirectAuthThemeBrandMetrics {
  var message: DirectAuthThemeBrandMetricsMessage {
    DirectAuthThemeBrandMetricsMessage(
      marginBottom: marginBottom,
      logoMaxHeight: logoMaxHeight,
      logoMaxWidth: logoMaxWidth,
      iconSize: iconSize,
      iconGap: iconGap,
      wordmarkFontSize: wordmarkFontSize,
      wordmarkFontWeight: Int64(wordmarkFontWeight),
      wordmarkLetterSpacing: wordmarkLetterSpacing
    )
  }
}

extension DirectAuthThemeHeadingMetrics {
  var message: DirectAuthThemeHeadingMetricsMessage {
    DirectAuthThemeHeadingMetricsMessage(
      fontSize: fontSize,
      fontWeight: Int64(fontWeight),
      lineHeight: lineHeight,
      letterSpacing: letterSpacing,
      subtitleGap: subtitleGap,
      markSize: markSize,
      markIconSize: markIconSize,
      markGap: markGap,
      contextFontSize: contextFontSize,
      contextGap: contextGap
    )
  }
}

extension DirectAuthThemeSpacingMetrics {
  var message: DirectAuthThemeSpacingMetricsMessage {
    DirectAuthThemeSpacingMetricsMessage(
      bodyGap: bodyGap,
      fieldGap: fieldGap,
      alertGap: alertGap,
      alertBodyGap: alertBodyGap
    )
  }
}

extension DirectAuthThemeFieldsMetrics {
  var message: DirectAuthThemeFieldsMetricsMessage {
    DirectAuthThemeFieldsMetricsMessage(
      labelFontSize: labelFontSize,
      labelFontWeight: Int64(labelFontWeight),
      labelGap: labelGap,
      height: height,
      borderWidth: borderWidth,
      paddingBlock: paddingBlock,
      paddingInline: paddingInline,
      fontSize: fontSize,
      codeLetterSpacing: codeLetterSpacing,
      focusRingWidth: focusRingWidth,
      focusHaloWidth: focusHaloWidth,
      hintFontSize: hintFontSize,
      hintGap: hintGap,
      errorFontSize: errorFontSize,
      errorFontWeight: Int64(errorFontWeight),
      errorGap: errorGap,
      errorIconSize: errorIconSize,
      pairGap: pairGap,
      pairColumns: Int64(pairColumns)
    )
  }
}

extension DirectAuthThemeButtonsMetrics {
  var message: DirectAuthThemeButtonsMetricsMessage {
    DirectAuthThemeButtonsMetricsMessage(
      height: height,
      paddingBlock: paddingBlock,
      paddingInline: paddingInline,
      fontSize: fontSize,
      fontWeight: Int64(fontWeight),
      gap: gap,
      iconSize: iconSize,
      borderWidth: borderWidth,
      smallHeight: smallHeight,
      smallPaddingBlock: smallPaddingBlock,
      smallPaddingInline: smallPaddingInline,
      smallFontSize: smallFontSize,
      socialGap: socialGap,
      socialIconSize: socialIconSize,
      socialIconGap: socialIconGap,
      actionsGap: actionsGap
    )
  }
}

extension DirectAuthThemeLinksMetrics {
  var message: DirectAuthThemeLinksMetricsMessage {
    DirectAuthThemeLinksMetricsMessage(
      fontSize: fontSize,
      fontWeight: Int64(fontWeight),
      gap: gap,
      underlineOffset: underlineOffset,
      underlineThickness: underlineThickness,
      dividerFontSize: dividerFontSize,
      dividerGap: dividerGap
    )
  }
}

extension DirectAuthThemeAlertsMetrics {
  var message: DirectAuthThemeAlertsMetricsMessage {
    DirectAuthThemeAlertsMetricsMessage(
      paddingBlock: paddingBlock,
      paddingInline: paddingInline,
      fontSize: fontSize,
      lineHeight: lineHeight,
      gap: gap,
      iconSize: iconSize,
      titleFontWeight: Int64(titleFontWeight)
    )
  }
}

extension DirectAuthThemeCheckboxMetrics {
  var message: DirectAuthThemeCheckboxMetricsMessage {
    DirectAuthThemeCheckboxMetricsMessage(
      size: size,
      gap: gap,
      fontSize: fontSize
    )
  }
}

extension DirectAuthThemeMethodRowsMetrics {
  var message: DirectAuthThemeMethodRowsMetricsMessage {
    DirectAuthThemeMethodRowsMetricsMessage(
      gap: gap,
      minHeight: minHeight,
      paddingBlock: paddingBlock,
      paddingInline: paddingInline,
      contentGap: contentGap,
      iconSize: iconSize,
      iconGlyphSize: iconGlyphSize,
      titleFontSize: titleFontSize,
      titleFontWeight: Int64(titleFontWeight),
      detailFontSize: detailFontSize
    )
  }
}

extension DirectAuthThemeCodesMetrics {
  var message: DirectAuthThemeCodesMetricsMessage {
    DirectAuthThemeCodesMetricsMessage(
      columns: Int64(columns),
      fontSize: fontSize,
      rowGap: rowGap,
      columnGap: columnGap,
      paddingBlock: paddingBlock,
      paddingInline: paddingInline,
      keyFontSize: keyFontSize,
      keyLetterSpacing: keyLetterSpacing,
      keyPaddingBlock: keyPaddingBlock,
      keyPaddingInline: keyPaddingInline
    )
  }
}

extension DirectAuthThemeQrMetrics {
  var message: DirectAuthThemeQrMetricsMessage {
    DirectAuthThemeQrMetricsMessage(
      background: background,
      size: size,
      gap: gap
    )
  }
}

extension DirectAuthThemeTabsMetrics {
  var message: DirectAuthThemeTabsMetricsMessage {
    DirectAuthThemeTabsMetricsMessage(
      marginTop: marginTop,
      padding: padding,
      gap: gap,
      minHeight: minHeight,
      fontSize: fontSize,
      fontWeight: Int64(fontWeight)
    )
  }
}

extension DirectAuthThemeFooterMetrics {
  var message: DirectAuthThemeFooterMetricsMessage {
    DirectAuthThemeFooterMetricsMessage(
      fontSize: fontSize,
      rowGap: rowGap,
      columnGap: columnGap,
      attributionSize: attributionSize
    )
  }
}

extension DirectAuthThemeCompactMetrics {
  var message: DirectAuthThemeCompactMetricsMessage {
    DirectAuthThemeCompactMetricsMessage(
      breakpoint: Int64(breakpoint),
      cardShadow: cardShadow.map(\.message),
      pagePaddingBottom: pagePaddingBottom,
      columnGap: columnGap,
      cardRadius: cardRadius,
      cardBorderWidth: cardBorderWidth,
      cardBorderBottomWidth: cardBorderBottomWidth,
      cardPaddingTop: cardPaddingTop,
      cardPaddingInline: cardPaddingInline,
      cardPaddingBottom: cardPaddingBottom,
      headingFontSize: headingFontSize,
      fieldPairColumns: Int64(fieldPairColumns),
      codesColumns: Int64(codesColumns),
      codesFontSize: codesFontSize,
      codesLetterSpacing: codesLetterSpacing,
      codesPadding: codesPadding
    )
  }
}

extension EmailVerificationLink {
  var message: EmailVerificationLinkMessage {
    EmailVerificationLinkMessage(
      state: state.rawValue
    )
  }
}

extension PasswordResetLink {
  var message: PasswordResetLinkMessage {
    PasswordResetLinkMessage(
      state: state.rawValue
    )
  }
}

extension InvitationInfo {
  var message: InvitationInfoMessage {
    InvitationInfoMessage(
      email: email,
      intent: intent.rawValue,
      organizationName: organizationName,
      nodeName: nodeName,
      roleName: roleName,
      effectiveFrom: effectiveFrom,
      effectiveTo: effectiveTo,
      inviterName: inviterName,
      proofMethods: proofMethods.map(\.rawValue),
      firstName: firstName,
      lastName: lastName,
      appName: appName,
      inviterEmail: inviterEmail,
      ssoAvailable: ssoAvailable,
      existingLogin: existingLogin,
      requiresSso: requiresSso,
      signupFields: signupFields?.map(\.message),
      signedInAsInvitee: signedInAsInvitee
    )
  }
}

extension AcceptedInvitation {
  var message: AcceptedInvitationMessage {
    AcceptedInvitationMessage(
      intent: intent.rawValue,
      appName: appName,
      organizationName: organizationName,
      nodeName: nodeName,
      roleName: roleName,
      effectiveFrom: effectiveFrom,
      alreadyMember: alreadyMember
    )
  }
}

extension SsoRoute {
  var message: SsoRouteMessage {
    SsoRouteMessage(
      ssoAvailable: ssoAvailable,
      connectionId: connectionID,
      type: type,
      allowedMethods: allowedMethods
    )
  }
}

extension LinkedAccount {
  var message: LinkedAccountMessage {
    LinkedAccountMessage(
      id: id,
      label: label,
      slug: slug,
      kind: kind?.rawValue,
      email: email,
      linkedAt: linkedAt,
      lastUsedAt: lastUsedAt
    )
  }
}

extension DirectIdentity {
  var message: DirectIdentityMessage {
    DirectIdentityMessage(
      id: id,
      email: email,
      firstName: firstName,
      lastName: lastName
    )
  }
}

extension MfaEnrollmentTotp {
  var message: MfaEnrollmentTotpMessage {
    MfaEnrollmentTotpMessage(
      otpauthUri: otpauthURI,
      manualEntryKey: manualEntryKey
    )
  }
}

extension SignupFieldProblem {
  /// Named apart from the problem's own `message`, its description for logs.
  var channelMessage: SignupFieldProblemMessage {
    SignupFieldProblemMessage(
      key: key,
      code: code.rawValue,
      maxLength: maxLength.map { Int64($0) },
      min: min,
      max: max,
      message: message
    )
  }
}
