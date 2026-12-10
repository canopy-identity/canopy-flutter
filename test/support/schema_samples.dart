import 'package:canopy_flutter/canopy_flutter.dart';
import 'package:canopy_flutter/src/messages.g.dart';
import 'package:flutter_test/flutter_test.dart';

// A sample message of every Direct API read, each field a value of its own, and a deep check
// that a public value carries every field of the message it was read from.

DirectAuthConfigMessage sampleDirectAuthConfigMessage() =>
    DirectAuthConfigMessage(
      environmentId: 'environmentId-1',
      passwordLoginEnabled: false,
      emailOtpLoginEnabled: true,
      passkeyLoginEnabled: false,
      nativePasskeysAvailable: true,
      ssoLoginEnabled: false,
      socialProviders: [sampleSocialProviderMessage()],
      allowSelfSignup: false,
      organizationsCreateOnSignup: true,
      organizationsMembershipRequired: false,
      requireCaptchaLogin: true,
      requireCaptchaSignup: false,
      authLinksBaseUrl: 'authLinksBaseUrl-13',
      mfaTrustedDeviceDays: 14,
      passwordPolicy: samplePasswordPolicyMessage(),
      branding: sampleDirectAuthBrandingMessage(),
      signupFields: [sampleSignupFieldMessage()],
      productDisplayName: 'productDisplayName-18',
      languages: ['languages-19'],
      defaultLanguage: 'defaultLanguage-20',
    );

SocialProviderMessage sampleSocialProviderMessage() => SocialProviderMessage(
  slug: 'slug-21',
  kind: 'microsoft',
  displayName: 'displayName-23',
);

PasswordPolicyMessage samplePasswordPolicyMessage() => PasswordPolicyMessage(
  minLength: 24,
  maxLength: 25,
  requireUppercase: false,
  requireLowercase: true,
  requireNumbers: false,
  requireSpecialChar: true,
  breachCheck: false,
);

DirectAuthBrandingMessage sampleDirectAuthBrandingMessage() =>
    DirectAuthBrandingMessage(
      productName: 'productName-31',
      logoUrl: 'logoUrl-32',
      logoKind: 'icon',
      hostedProductName: 'show',
      hostedLogo: 'hide',
      logoDarkUrl: 'logoDarkUrl-36',
      faviconUrl: 'faviconUrl-37',
      colorScheme: 'system',
      primaryColor: 'primaryColor-39',
      backgroundColor: 'backgroundColor-40',
      textColor: 'textColor-41',
      surfaceColor: 'surfaceColor-42',
      primaryDarkColor: 'primaryDarkColor-43',
      backgroundDarkColor: 'backgroundDarkColor-44',
      textDarkColor: 'textDarkColor-45',
      surfaceDarkColor: 'surfaceDarkColor-46',
      layout: 'split',
      backgroundStyle: 'color',
      gradientStartColor: 'gradientStartColor-49',
      gradientEndColor: 'gradientEndColor-50',
      gradientStartDarkColor: 'gradientStartDarkColor-51',
      gradientEndDarkColor: 'gradientEndDarkColor-52',
      backgroundImageUrl: 'backgroundImageUrl-53',
      backgroundImageDarkUrl: 'backgroundImageDarkUrl-54',
      panelHeading: 'panelHeading-55',
      panelText: 'panelText-56',
      panelImageUrl: 'panelImageUrl-57',
      panelImageDarkUrl: 'panelImageDarkUrl-58',
      cornerRadius: 'large',
      cardStyle: 'border',
      cardShadow: 'soft',
      headingFont: 'headingFont-62',
      bodyFont: 'bodyFont-63',
      supportUrl: 'supportUrl-64',
      termsUrl: 'termsUrl-65',
      privacyUrl: 'privacyUrl-66',
      noticeHtml: 'noticeHtml-67',
      footerHtml: 'footerHtml-68',
      attribution: true,
    );

SignupFieldMessage sampleSignupFieldMessage() => SignupFieldMessage(
  key: 'key-70',
  type: 'number',
  required: false,
  label: 'label-73',
  helpText: 'helpText-74',
  personCanSee: true,
  personCanEdit: false,
  choices: [sampleSignupFieldChoiceMessage()],
  maxLength: 78,
  min: 79.5,
  max: 80.5,
  pattern: 'pattern-81',
  patternMessage: 'patternMessage-82',
);

SignupFieldChoiceMessage sampleSignupFieldChoiceMessage() =>
    SignupFieldChoiceMessage(value: 'value-83', label: 'label-84');

DirectAuthTextMessage sampleDirectAuthTextMessage() => DirectAuthTextMessage(
  language: 'language-85',
  direction: 'ltr',
  texts: {'texts.key': 'texts-87'},
  refusals: {'refusals.key': 'refusals-88'},
);

DirectAuthThemeMessage sampleDirectAuthThemeMessage() => DirectAuthThemeMessage(
  colorScheme: 'system',
  light: sampleDirectAuthThemeColorsMessage(),
  dark: sampleDirectAuthThemeColorsMessage(),
  radius: sampleDirectAuthThemeRadiusMessage(),
  card: sampleDirectAuthThemeCardMessage(),
  fonts: sampleDirectAuthThemeFontsMessage(),
  brand: sampleDirectAuthThemeBrandMessage(),
  metrics: sampleDirectAuthThemeMetricsMessage(),
);

DirectAuthThemeColorsMessage sampleDirectAuthThemeColorsMessage() =>
    DirectAuthThemeColorsMessage(
      background: 'background-97',
      footer: 'footer-98',
      surface: 'surface-99',
      surface2: 'surface2-100',
      surface3: 'surface3-101',
      fieldBackground: 'fieldBackground-102',
      text: 'text-103',
      textSecondary: 'textSecondary-104',
      textMuted: 'textMuted-105',
      line: 'line-106',
      fieldBorder: 'fieldBorder-107',
      button: 'button-108',
      buttonText: 'buttonText-109',
      buttonHover: 'buttonHover-110',
      link: 'link-111',
      focus: 'focus-112',
      tint: 'tint-113',
      tintStrong: 'tintStrong-114',
      error: 'error-115',
      dangerButton: 'dangerButton-116',
      dangerButtonText: 'dangerButtonText-117',
      status: sampleDirectAuthThemeStatusesMessage(),
    );

DirectAuthThemeStatusesMessage sampleDirectAuthThemeStatusesMessage() =>
    DirectAuthThemeStatusesMessage(
      red: sampleDirectAuthThemeStatusMessage(),
      green: sampleDirectAuthThemeStatusMessage(),
      amber: sampleDirectAuthThemeStatusMessage(),
    );

DirectAuthThemeStatusMessage sampleDirectAuthThemeStatusMessage() =>
    DirectAuthThemeStatusMessage(
      accent: 'accent-122',
      tint: 'tint-123',
      line: 'line-124',
      ink: 'ink-125',
    );

DirectAuthThemeRadiusMessage sampleDirectAuthThemeRadiusMessage() =>
    DirectAuthThemeRadiusMessage(
      card: 126.5,
      mark: 127.5,
      panel: 128.5,
      icon: 129.5,
      control: 130.5,
    );

DirectAuthThemeCardMessage sampleDirectAuthThemeCardMessage() =>
    DirectAuthThemeCardMessage(
      bordered: true,
      borderWidth: 132.5,
      shadow: [sampleDirectAuthThemeShadowLayerMessage()],
    );

DirectAuthThemeShadowLayerMessage sampleDirectAuthThemeShadowLayerMessage() =>
    DirectAuthThemeShadowLayerMessage(
      x: 134.5,
      y: 135.5,
      blur: 136.5,
      spread: 137.5,
      color: 'color-138',
      opacity: 139.5,
    );

DirectAuthThemeFontsMessage sampleDirectAuthThemeFontsMessage() =>
    DirectAuthThemeFontsMessage(
      body: sampleDirectAuthThemeFontMessage(),
      heading: sampleDirectAuthThemeFontMessage(),
    );

DirectAuthThemeFontMessage sampleDirectAuthThemeFontMessage() =>
    DirectAuthThemeFontMessage(family: 'family-142', kind: 'monospace');

DirectAuthThemeBrandMessage sampleDirectAuthThemeBrandMessage() =>
    DirectAuthThemeBrandMessage(
      logo: sampleDirectAuthThemeLogoMessage(),
      name: 'name-145',
    );

DirectAuthThemeLogoMessage sampleDirectAuthThemeLogoMessage() =>
    DirectAuthThemeLogoMessage(
      kind: 'full',
      url: 'url-147',
      darkUrl: 'darkUrl-148',
      alt: 'alt-149',
    );

DirectAuthThemeMetricsMessage sampleDirectAuthThemeMetricsMessage() =>
    DirectAuthThemeMetricsMessage(
      text: sampleDirectAuthThemeTextMetricsMessage(),
      card: sampleDirectAuthThemeCardMetricsMessage(),
      brand: sampleDirectAuthThemeBrandMetricsMessage(),
      heading: sampleDirectAuthThemeHeadingMetricsMessage(),
      spacing: sampleDirectAuthThemeSpacingMetricsMessage(),
      fields: sampleDirectAuthThemeFieldsMetricsMessage(),
      buttons: sampleDirectAuthThemeButtonsMetricsMessage(),
      links: sampleDirectAuthThemeLinksMetricsMessage(),
      alerts: sampleDirectAuthThemeAlertsMetricsMessage(),
      checkbox: sampleDirectAuthThemeCheckboxMetricsMessage(),
      methodRows: sampleDirectAuthThemeMethodRowsMetricsMessage(),
      codes: sampleDirectAuthThemeCodesMetricsMessage(),
      qr: sampleDirectAuthThemeQrMetricsMessage(),
      tabs: sampleDirectAuthThemeTabsMetricsMessage(),
      footer: sampleDirectAuthThemeFooterMetricsMessage(),
      compact: sampleDirectAuthThemeCompactMetricsMessage(),
    );

DirectAuthThemeTextMetricsMessage sampleDirectAuthThemeTextMetricsMessage() =>
    DirectAuthThemeTextMetricsMessage(fontSize: 166.5, lineHeight: 167.5);

DirectAuthThemeCardMetricsMessage sampleDirectAuthThemeCardMetricsMessage() =>
    DirectAuthThemeCardMetricsMessage(
      paddingTop: 168.5,
      paddingInline: 169.5,
      paddingBottom: 170.5,
      maxWidth: 171.5,
      wideMaxWidth: 172.5,
      columnGap: 173.5,
      pagePaddingBlock: 174.5,
      pagePaddingInline: 175.5,
    );

DirectAuthThemeBrandMetricsMessage sampleDirectAuthThemeBrandMetricsMessage() =>
    DirectAuthThemeBrandMetricsMessage(
      marginBottom: 176.5,
      logoMaxHeight: 177.5,
      logoMaxWidth: 178.5,
      iconSize: 179.5,
      iconGap: 180.5,
      wordmarkFontSize: 181.5,
      wordmarkFontWeight: 182,
      wordmarkLetterSpacing: 183.5,
    );

DirectAuthThemeHeadingMetricsMessage
sampleDirectAuthThemeHeadingMetricsMessage() =>
    DirectAuthThemeHeadingMetricsMessage(
      fontSize: 184.5,
      fontWeight: 185,
      lineHeight: 186.5,
      letterSpacing: 187.5,
      subtitleGap: 188.5,
      markSize: 189.5,
      markIconSize: 190.5,
      markGap: 191.5,
      contextFontSize: 192.5,
      contextGap: 193.5,
    );

DirectAuthThemeSpacingMetricsMessage
sampleDirectAuthThemeSpacingMetricsMessage() =>
    DirectAuthThemeSpacingMetricsMessage(
      bodyGap: 194.5,
      fieldGap: 195.5,
      alertGap: 196.5,
      alertBodyGap: 197.5,
    );

DirectAuthThemeFieldsMetricsMessage
sampleDirectAuthThemeFieldsMetricsMessage() =>
    DirectAuthThemeFieldsMetricsMessage(
      labelFontSize: 198.5,
      labelFontWeight: 199,
      labelGap: 200.5,
      height: 201.5,
      borderWidth: 202.5,
      paddingBlock: 203.5,
      paddingInline: 204.5,
      fontSize: 205.5,
      codeLetterSpacing: 206.5,
      focusRingWidth: 207.5,
      focusHaloWidth: 208.5,
      hintFontSize: 209.5,
      hintGap: 210.5,
      errorFontSize: 211.5,
      errorFontWeight: 212,
      errorGap: 213.5,
      errorIconSize: 214.5,
      pairGap: 215.5,
      pairColumns: 216,
    );

DirectAuthThemeButtonsMetricsMessage
sampleDirectAuthThemeButtonsMetricsMessage() =>
    DirectAuthThemeButtonsMetricsMessage(
      height: 217.5,
      paddingBlock: 218.5,
      paddingInline: 219.5,
      fontSize: 220.5,
      fontWeight: 221,
      gap: 222.5,
      iconSize: 223.5,
      borderWidth: 224.5,
      smallHeight: 225.5,
      smallPaddingBlock: 226.5,
      smallPaddingInline: 227.5,
      smallFontSize: 228.5,
      socialGap: 229.5,
      socialIconSize: 230.5,
      socialIconGap: 231.5,
      actionsGap: 232.5,
    );

DirectAuthThemeLinksMetricsMessage sampleDirectAuthThemeLinksMetricsMessage() =>
    DirectAuthThemeLinksMetricsMessage(
      fontSize: 233.5,
      fontWeight: 234,
      gap: 235.5,
      underlineOffset: 236.5,
      underlineThickness: 237.5,
      dividerFontSize: 238.5,
      dividerGap: 239.5,
    );

DirectAuthThemeAlertsMetricsMessage
sampleDirectAuthThemeAlertsMetricsMessage() =>
    DirectAuthThemeAlertsMetricsMessage(
      paddingBlock: 240.5,
      paddingInline: 241.5,
      fontSize: 242.5,
      lineHeight: 243.5,
      gap: 244.5,
      iconSize: 245.5,
      titleFontWeight: 246,
    );

DirectAuthThemeCheckboxMetricsMessage
sampleDirectAuthThemeCheckboxMetricsMessage() =>
    DirectAuthThemeCheckboxMetricsMessage(
      size: 247.5,
      gap: 248.5,
      fontSize: 249.5,
    );

DirectAuthThemeMethodRowsMetricsMessage
sampleDirectAuthThemeMethodRowsMetricsMessage() =>
    DirectAuthThemeMethodRowsMetricsMessage(
      gap: 250.5,
      minHeight: 251.5,
      paddingBlock: 252.5,
      paddingInline: 253.5,
      contentGap: 254.5,
      iconSize: 255.5,
      iconGlyphSize: 256.5,
      titleFontSize: 257.5,
      titleFontWeight: 258,
      detailFontSize: 259.5,
    );

DirectAuthThemeCodesMetricsMessage sampleDirectAuthThemeCodesMetricsMessage() =>
    DirectAuthThemeCodesMetricsMessage(
      columns: 260,
      fontSize: 261.5,
      rowGap: 262.5,
      columnGap: 263.5,
      paddingBlock: 264.5,
      paddingInline: 265.5,
      keyFontSize: 266.5,
      keyLetterSpacing: 267.5,
      keyPaddingBlock: 268.5,
      keyPaddingInline: 269.5,
    );

DirectAuthThemeQrMetricsMessage sampleDirectAuthThemeQrMetricsMessage() =>
    DirectAuthThemeQrMetricsMessage(
      background: 'background-270',
      size: 271.5,
      gap: 272.5,
    );

DirectAuthThemeTabsMetricsMessage sampleDirectAuthThemeTabsMetricsMessage() =>
    DirectAuthThemeTabsMetricsMessage(
      marginTop: 273.5,
      padding: 274.5,
      gap: 275.5,
      minHeight: 276.5,
      fontSize: 277.5,
      fontWeight: 278,
    );

DirectAuthThemeFooterMetricsMessage
sampleDirectAuthThemeFooterMetricsMessage() =>
    DirectAuthThemeFooterMetricsMessage(
      fontSize: 279.5,
      rowGap: 280.5,
      columnGap: 281.5,
      attributionSize: 282.5,
    );

DirectAuthThemeCompactMetricsMessage
sampleDirectAuthThemeCompactMetricsMessage() =>
    DirectAuthThemeCompactMetricsMessage(
      breakpoint: 283,
      cardShadow: [sampleDirectAuthThemeShadowLayerMessage()],
      pagePaddingBottom: 285.5,
      columnGap: 286.5,
      cardRadius: 287.5,
      cardBorderWidth: 288.5,
      cardBorderBottomWidth: 289.5,
      cardPaddingTop: 290.5,
      cardPaddingInline: 291.5,
      cardPaddingBottom: 292.5,
      headingFontSize: 293.5,
      fieldPairColumns: 294,
      codesColumns: 295,
      codesFontSize: 296.5,
      codesLetterSpacing: 297.5,
      codesPadding: 298.5,
    );

EmailVerificationLinkMessage sampleEmailVerificationLinkMessage() =>
    EmailVerificationLinkMessage(state: 'replaced');

PasswordResetLinkMessage samplePasswordResetLinkMessage() =>
    PasswordResetLinkMessage(state: 'valid');

InvitationInfoMessage sampleInvitationInfoMessage() => InvitationInfoMessage(
  email: 'email-301',
  intent: 'grant',
  organizationName: 'organizationName-303',
  nodeName: 'nodeName-304',
  roleName: 'roleName-305',
  effectiveFrom: 'effectiveFrom-306',
  effectiveTo: 'effectiveTo-307',
  inviterName: 'inviterName-308',
  proofMethods: ['session'],
  firstName: 'firstName-310',
  lastName: 'lastName-311',
  appName: 'appName-312',
  inviterEmail: 'inviterEmail-313',
  ssoAvailable: false,
  existingLogin: true,
  requiresSso: false,
  signupFields: [sampleSignupFieldMessage()],
  signedInAsInvitee: false,
);

AcceptedInvitationMessage sampleAcceptedInvitationMessage() =>
    AcceptedInvitationMessage(
      intent: 'password_reset',
      appName: 'appName-320',
      organizationName: 'organizationName-321',
      nodeName: 'nodeName-322',
      roleName: 'roleName-323',
      effectiveFrom: 'effectiveFrom-324',
      alreadyMember: true,
    );

SsoRouteMessage sampleSsoRouteMessage() => SsoRouteMessage(
  ssoAvailable: false,
  connectionId: 'connectionId-327',
  type: 'type-328',
  allowedMethods: ['allowedMethods-329'],
);

LinkedAccountMessage sampleLinkedAccountMessage() => LinkedAccountMessage(
  id: 'id-330',
  label: 'label-331',
  slug: 'slug-332',
  kind: 'apple',
  email: 'email-334',
  linkedAt: 'linkedAt-335',
  lastUsedAt: 'lastUsedAt-336',
);

DirectIdentityMessage sampleDirectIdentityMessage() => DirectIdentityMessage(
  id: 'id-337',
  email: 'email-338',
  firstName: 'firstName-339',
  lastName: 'lastName-340',
);

MfaEnrollmentTotpMessage sampleMfaEnrollmentTotpMessage() =>
    MfaEnrollmentTotpMessage(
      otpauthUri: 'otpauthUri-341',
      manualEntryKey: 'manualEntryKey-342',
    );

SignupFieldProblemMessage sampleSignupFieldProblemMessage() =>
    SignupFieldProblemMessage(
      key: 'key-343',
      code: 'too_low',
      maxLength: 345,
      min: 346.5,
      max: 347.5,
      message: 'message-348',
    );

void expectDirectAuthConfigMessage(
  CanopyDirectAuthConfig value,
  DirectAuthConfigMessage message,
) {
  expect(
    value.environmentId,
    message.environmentId,
    reason: 'DirectAuthConfig.environmentId',
  );
  expect(
    value.passwordLoginEnabled,
    message.passwordLoginEnabled,
    reason: 'DirectAuthConfig.passwordLoginEnabled',
  );
  expect(
    value.emailOtpLoginEnabled,
    message.emailOtpLoginEnabled,
    reason: 'DirectAuthConfig.emailOtpLoginEnabled',
  );
  expect(
    value.passkeyLoginEnabled,
    message.passkeyLoginEnabled,
    reason: 'DirectAuthConfig.passkeyLoginEnabled',
  );
  expect(
    value.nativePasskeysAvailable,
    message.nativePasskeysAvailable,
    reason: 'DirectAuthConfig.nativePasskeysAvailable',
  );
  expect(
    value.ssoLoginEnabled,
    message.ssoLoginEnabled,
    reason: 'DirectAuthConfig.ssoLoginEnabled',
  );
  expect(value.socialProviders.length, message.socialProviders.length);
  for (var index = 0; index < (message.socialProviders.length); index++) {
    expectSocialProviderMessage(
      value.socialProviders[index],
      message.socialProviders[index],
    );
  }
  expect(
    value.allowSelfSignup,
    message.allowSelfSignup,
    reason: 'DirectAuthConfig.allowSelfSignup',
  );
  expect(
    value.organizationsCreateOnSignup,
    message.organizationsCreateOnSignup,
    reason: 'DirectAuthConfig.organizationsCreateOnSignup',
  );
  expect(
    value.organizationsMembershipRequired,
    message.organizationsMembershipRequired,
    reason: 'DirectAuthConfig.organizationsMembershipRequired',
  );
  expect(
    value.requireCaptchaLogin,
    message.requireCaptchaLogin,
    reason: 'DirectAuthConfig.requireCaptchaLogin',
  );
  expect(
    value.requireCaptchaSignup,
    message.requireCaptchaSignup,
    reason: 'DirectAuthConfig.requireCaptchaSignup',
  );
  expect(
    value.authLinksBaseUrl,
    message.authLinksBaseUrl,
    reason: 'DirectAuthConfig.authLinksBaseUrl',
  );
  expect(
    value.mfaTrustedDeviceDays,
    message.mfaTrustedDeviceDays,
    reason: 'DirectAuthConfig.mfaTrustedDeviceDays',
  );
  expectPasswordPolicyMessage(value.passwordPolicy, message.passwordPolicy);
  expectDirectAuthBrandingMessage(value.branding, message.branding);
  expect(value.signupFields.length, message.signupFields.length);
  for (var index = 0; index < (message.signupFields.length); index++) {
    expectSignupFieldMessage(
      value.signupFields[index],
      message.signupFields[index],
    );
  }
  expect(
    value.productDisplayName,
    message.productDisplayName,
    reason: 'DirectAuthConfig.productDisplayName',
  );
  expect(
    value.languages,
    message.languages,
    reason: 'DirectAuthConfig.languages',
  );
  expect(
    value.defaultLanguage,
    message.defaultLanguage,
    reason: 'DirectAuthConfig.defaultLanguage',
  );
}

void expectSocialProviderMessage(
  CanopySocialProvider value,
  SocialProviderMessage message,
) {
  expect(value.slug, message.slug, reason: 'SocialProvider.slug');
  expect(value.kind.rawValue, message.kind, reason: 'SocialProvider.kind');
  expect(
    value.displayName,
    message.displayName,
    reason: 'SocialProvider.displayName',
  );
}

void expectPasswordPolicyMessage(
  CanopyPasswordPolicy value,
  PasswordPolicyMessage message,
) {
  expect(
    value.minLength,
    message.minLength,
    reason: 'PasswordPolicy.minLength',
  );
  expect(
    value.maxLength,
    message.maxLength,
    reason: 'PasswordPolicy.maxLength',
  );
  expect(
    value.requireUppercase,
    message.requireUppercase,
    reason: 'PasswordPolicy.requireUppercase',
  );
  expect(
    value.requireLowercase,
    message.requireLowercase,
    reason: 'PasswordPolicy.requireLowercase',
  );
  expect(
    value.requireNumbers,
    message.requireNumbers,
    reason: 'PasswordPolicy.requireNumbers',
  );
  expect(
    value.requireSpecialChar,
    message.requireSpecialChar,
    reason: 'PasswordPolicy.requireSpecialChar',
  );
  expect(
    value.breachCheck,
    message.breachCheck,
    reason: 'PasswordPolicy.breachCheck',
  );
}

void expectDirectAuthBrandingMessage(
  CanopyDirectAuthBranding value,
  DirectAuthBrandingMessage message,
) {
  expect(
    value.productName,
    message.productName,
    reason: 'DirectAuthBranding.productName',
  );
  expect(value.logoUrl, message.logoUrl, reason: 'DirectAuthBranding.logoUrl');
  expect(
    value.logoKind.rawValue,
    message.logoKind,
    reason: 'DirectAuthBranding.logoKind',
  );
  expect(
    value.hostedProductName.rawValue,
    message.hostedProductName,
    reason: 'DirectAuthBranding.hostedProductName',
  );
  expect(
    value.hostedLogo.rawValue,
    message.hostedLogo,
    reason: 'DirectAuthBranding.hostedLogo',
  );
  expect(
    value.logoDarkUrl,
    message.logoDarkUrl,
    reason: 'DirectAuthBranding.logoDarkUrl',
  );
  expect(
    value.faviconUrl,
    message.faviconUrl,
    reason: 'DirectAuthBranding.faviconUrl',
  );
  expect(
    value.colorScheme.rawValue,
    message.colorScheme,
    reason: 'DirectAuthBranding.colorScheme',
  );
  expect(
    value.primaryColor,
    message.primaryColor,
    reason: 'DirectAuthBranding.primaryColor',
  );
  expect(
    value.backgroundColor,
    message.backgroundColor,
    reason: 'DirectAuthBranding.backgroundColor',
  );
  expect(
    value.textColor,
    message.textColor,
    reason: 'DirectAuthBranding.textColor',
  );
  expect(
    value.surfaceColor,
    message.surfaceColor,
    reason: 'DirectAuthBranding.surfaceColor',
  );
  expect(
    value.primaryDarkColor,
    message.primaryDarkColor,
    reason: 'DirectAuthBranding.primaryDarkColor',
  );
  expect(
    value.backgroundDarkColor,
    message.backgroundDarkColor,
    reason: 'DirectAuthBranding.backgroundDarkColor',
  );
  expect(
    value.textDarkColor,
    message.textDarkColor,
    reason: 'DirectAuthBranding.textDarkColor',
  );
  expect(
    value.surfaceDarkColor,
    message.surfaceDarkColor,
    reason: 'DirectAuthBranding.surfaceDarkColor',
  );
  expect(
    value.layout.rawValue,
    message.layout,
    reason: 'DirectAuthBranding.layout',
  );
  expect(
    value.backgroundStyle.rawValue,
    message.backgroundStyle,
    reason: 'DirectAuthBranding.backgroundStyle',
  );
  expect(
    value.gradientStartColor,
    message.gradientStartColor,
    reason: 'DirectAuthBranding.gradientStartColor',
  );
  expect(
    value.gradientEndColor,
    message.gradientEndColor,
    reason: 'DirectAuthBranding.gradientEndColor',
  );
  expect(
    value.gradientStartDarkColor,
    message.gradientStartDarkColor,
    reason: 'DirectAuthBranding.gradientStartDarkColor',
  );
  expect(
    value.gradientEndDarkColor,
    message.gradientEndDarkColor,
    reason: 'DirectAuthBranding.gradientEndDarkColor',
  );
  expect(
    value.backgroundImageUrl,
    message.backgroundImageUrl,
    reason: 'DirectAuthBranding.backgroundImageUrl',
  );
  expect(
    value.backgroundImageDarkUrl,
    message.backgroundImageDarkUrl,
    reason: 'DirectAuthBranding.backgroundImageDarkUrl',
  );
  expect(
    value.panelHeading,
    message.panelHeading,
    reason: 'DirectAuthBranding.panelHeading',
  );
  expect(
    value.panelText,
    message.panelText,
    reason: 'DirectAuthBranding.panelText',
  );
  expect(
    value.panelImageUrl,
    message.panelImageUrl,
    reason: 'DirectAuthBranding.panelImageUrl',
  );
  expect(
    value.panelImageDarkUrl,
    message.panelImageDarkUrl,
    reason: 'DirectAuthBranding.panelImageDarkUrl',
  );
  expect(
    value.cornerRadius.rawValue,
    message.cornerRadius,
    reason: 'DirectAuthBranding.cornerRadius',
  );
  expect(
    value.cardStyle.rawValue,
    message.cardStyle,
    reason: 'DirectAuthBranding.cardStyle',
  );
  expect(
    value.cardShadow.rawValue,
    message.cardShadow,
    reason: 'DirectAuthBranding.cardShadow',
  );
  expect(
    value.headingFont,
    message.headingFont,
    reason: 'DirectAuthBranding.headingFont',
  );
  expect(
    value.bodyFont,
    message.bodyFont,
    reason: 'DirectAuthBranding.bodyFont',
  );
  expect(
    value.supportUrl,
    message.supportUrl,
    reason: 'DirectAuthBranding.supportUrl',
  );
  expect(
    value.termsUrl,
    message.termsUrl,
    reason: 'DirectAuthBranding.termsUrl',
  );
  expect(
    value.privacyUrl,
    message.privacyUrl,
    reason: 'DirectAuthBranding.privacyUrl',
  );
  expect(
    value.noticeHtml,
    message.noticeHtml,
    reason: 'DirectAuthBranding.noticeHtml',
  );
  expect(
    value.footerHtml,
    message.footerHtml,
    reason: 'DirectAuthBranding.footerHtml',
  );
  expect(
    value.attribution,
    message.attribution,
    reason: 'DirectAuthBranding.attribution',
  );
}

void expectSignupFieldMessage(
  CanopySignupField value,
  SignupFieldMessage message,
) {
  expect(value.key, message.key, reason: 'SignupField.key');
  expect(value.type.rawValue, message.type, reason: 'SignupField.type');
  expect(value.required, message.required, reason: 'SignupField.required');
  expect(value.label, message.label, reason: 'SignupField.label');
  expect(value.helpText, message.helpText, reason: 'SignupField.helpText');
  expect(
    value.personCanSee,
    message.personCanSee,
    reason: 'SignupField.personCanSee',
  );
  expect(
    value.personCanEdit,
    message.personCanEdit,
    reason: 'SignupField.personCanEdit',
  );
  expect(value.choices?.length, message.choices?.length);
  for (var index = 0; index < (message.choices?.length ?? 0); index++) {
    expectSignupFieldChoiceMessage(
      value.choices![index],
      message.choices![index],
    );
  }
  expect(value.maxLength, message.maxLength, reason: 'SignupField.maxLength');
  expect(value.min, message.min, reason: 'SignupField.min');
  expect(value.max, message.max, reason: 'SignupField.max');
  expect(value.pattern, message.pattern, reason: 'SignupField.pattern');
  expect(
    value.patternMessage,
    message.patternMessage,
    reason: 'SignupField.patternMessage',
  );
}

void expectSignupFieldChoiceMessage(
  CanopySignupFieldChoice value,
  SignupFieldChoiceMessage message,
) {
  expect(value.value, message.value, reason: 'SignupFieldChoice.value');
  expect(value.label, message.label, reason: 'SignupFieldChoice.label');
}

void expectDirectAuthTextMessage(
  CanopyDirectAuthText value,
  DirectAuthTextMessage message,
) {
  expect(value.language, message.language, reason: 'DirectAuthText.language');
  expect(
    value.direction.rawValue,
    message.direction,
    reason: 'DirectAuthText.direction',
  );
  expect(value.texts, message.texts, reason: 'DirectAuthText.texts');
  expect(value.refusals, message.refusals, reason: 'DirectAuthText.refusals');
}

void expectDirectAuthThemeMessage(
  CanopyDirectAuthTheme value,
  DirectAuthThemeMessage message,
) {
  expect(
    value.colorScheme.rawValue,
    message.colorScheme,
    reason: 'DirectAuthTheme.colorScheme',
  );
  expectDirectAuthThemeColorsMessage(value.light, message.light);
  expectDirectAuthThemeColorsMessage(value.dark, message.dark);
  expectDirectAuthThemeRadiusMessage(value.radius, message.radius);
  expectDirectAuthThemeCardMessage(value.card, message.card);
  expectDirectAuthThemeFontsMessage(value.fonts, message.fonts);
  expect(value.brand == null, message.brand == null);
  if (message.brand != null) {
    expectDirectAuthThemeBrandMessage(value.brand!, message.brand!);
  }
  expectDirectAuthThemeMetricsMessage(value.metrics, message.metrics);
}

void expectDirectAuthThemeColorsMessage(
  CanopyDirectAuthThemeColors value,
  DirectAuthThemeColorsMessage message,
) {
  expect(
    value.background,
    message.background,
    reason: 'DirectAuthThemeColors.background',
  );
  expect(value.footer, message.footer, reason: 'DirectAuthThemeColors.footer');
  expect(
    value.surface,
    message.surface,
    reason: 'DirectAuthThemeColors.surface',
  );
  expect(
    value.surface2,
    message.surface2,
    reason: 'DirectAuthThemeColors.surface2',
  );
  expect(
    value.surface3,
    message.surface3,
    reason: 'DirectAuthThemeColors.surface3',
  );
  expect(
    value.fieldBackground,
    message.fieldBackground,
    reason: 'DirectAuthThemeColors.fieldBackground',
  );
  expect(value.text, message.text, reason: 'DirectAuthThemeColors.text');
  expect(
    value.textSecondary,
    message.textSecondary,
    reason: 'DirectAuthThemeColors.textSecondary',
  );
  expect(
    value.textMuted,
    message.textMuted,
    reason: 'DirectAuthThemeColors.textMuted',
  );
  expect(value.line, message.line, reason: 'DirectAuthThemeColors.line');
  expect(
    value.fieldBorder,
    message.fieldBorder,
    reason: 'DirectAuthThemeColors.fieldBorder',
  );
  expect(value.button, message.button, reason: 'DirectAuthThemeColors.button');
  expect(
    value.buttonText,
    message.buttonText,
    reason: 'DirectAuthThemeColors.buttonText',
  );
  expect(
    value.buttonHover,
    message.buttonHover,
    reason: 'DirectAuthThemeColors.buttonHover',
  );
  expect(value.link, message.link, reason: 'DirectAuthThemeColors.link');
  expect(value.focus, message.focus, reason: 'DirectAuthThemeColors.focus');
  expect(value.tint, message.tint, reason: 'DirectAuthThemeColors.tint');
  expect(
    value.tintStrong,
    message.tintStrong,
    reason: 'DirectAuthThemeColors.tintStrong',
  );
  expect(value.error, message.error, reason: 'DirectAuthThemeColors.error');
  expect(
    value.dangerButton,
    message.dangerButton,
    reason: 'DirectAuthThemeColors.dangerButton',
  );
  expect(
    value.dangerButtonText,
    message.dangerButtonText,
    reason: 'DirectAuthThemeColors.dangerButtonText',
  );
  expectDirectAuthThemeStatusesMessage(value.status, message.status);
}

void expectDirectAuthThemeStatusesMessage(
  CanopyDirectAuthThemeStatuses value,
  DirectAuthThemeStatusesMessage message,
) {
  expectDirectAuthThemeStatusMessage(value.red, message.red);
  expectDirectAuthThemeStatusMessage(value.green, message.green);
  expectDirectAuthThemeStatusMessage(value.amber, message.amber);
}

void expectDirectAuthThemeStatusMessage(
  CanopyDirectAuthThemeStatus value,
  DirectAuthThemeStatusMessage message,
) {
  expect(value.accent, message.accent, reason: 'DirectAuthThemeStatus.accent');
  expect(value.tint, message.tint, reason: 'DirectAuthThemeStatus.tint');
  expect(value.line, message.line, reason: 'DirectAuthThemeStatus.line');
  expect(value.ink, message.ink, reason: 'DirectAuthThemeStatus.ink');
}

void expectDirectAuthThemeRadiusMessage(
  CanopyDirectAuthThemeRadius value,
  DirectAuthThemeRadiusMessage message,
) {
  expect(value.card, message.card, reason: 'DirectAuthThemeRadius.card');
  expect(value.mark, message.mark, reason: 'DirectAuthThemeRadius.mark');
  expect(value.panel, message.panel, reason: 'DirectAuthThemeRadius.panel');
  expect(value.icon, message.icon, reason: 'DirectAuthThemeRadius.icon');
  expect(
    value.control,
    message.control,
    reason: 'DirectAuthThemeRadius.control',
  );
}

void expectDirectAuthThemeCardMessage(
  CanopyDirectAuthThemeCard value,
  DirectAuthThemeCardMessage message,
) {
  expect(
    value.bordered,
    message.bordered,
    reason: 'DirectAuthThemeCard.bordered',
  );
  expect(
    value.borderWidth,
    message.borderWidth,
    reason: 'DirectAuthThemeCard.borderWidth',
  );
  expect(value.shadow.length, message.shadow.length);
  for (var index = 0; index < (message.shadow.length); index++) {
    expectDirectAuthThemeShadowLayerMessage(
      value.shadow[index],
      message.shadow[index],
    );
  }
}

void expectDirectAuthThemeShadowLayerMessage(
  CanopyDirectAuthThemeShadowLayer value,
  DirectAuthThemeShadowLayerMessage message,
) {
  expect(value.x, message.x, reason: 'DirectAuthThemeShadowLayer.x');
  expect(value.y, message.y, reason: 'DirectAuthThemeShadowLayer.y');
  expect(value.blur, message.blur, reason: 'DirectAuthThemeShadowLayer.blur');
  expect(
    value.spread,
    message.spread,
    reason: 'DirectAuthThemeShadowLayer.spread',
  );
  expect(
    value.color,
    message.color,
    reason: 'DirectAuthThemeShadowLayer.color',
  );
  expect(
    value.opacity,
    message.opacity,
    reason: 'DirectAuthThemeShadowLayer.opacity',
  );
}

void expectDirectAuthThemeFontsMessage(
  CanopyDirectAuthThemeFonts value,
  DirectAuthThemeFontsMessage message,
) {
  expect(value.body == null, message.body == null);
  if (message.body != null) {
    expectDirectAuthThemeFontMessage(value.body!, message.body!);
  }
  expect(value.heading == null, message.heading == null);
  if (message.heading != null) {
    expectDirectAuthThemeFontMessage(value.heading!, message.heading!);
  }
}

void expectDirectAuthThemeFontMessage(
  CanopyDirectAuthThemeFont value,
  DirectAuthThemeFontMessage message,
) {
  expect(value.family, message.family, reason: 'DirectAuthThemeFont.family');
  expect(value.kind.rawValue, message.kind, reason: 'DirectAuthThemeFont.kind');
}

void expectDirectAuthThemeBrandMessage(
  CanopyDirectAuthThemeBrand value,
  DirectAuthThemeBrandMessage message,
) {
  expect(value.logo == null, message.logo == null);
  if (message.logo != null) {
    expectDirectAuthThemeLogoMessage(value.logo!, message.logo!);
  }
  expect(value.name, message.name, reason: 'DirectAuthThemeBrand.name');
}

void expectDirectAuthThemeLogoMessage(
  CanopyDirectAuthThemeLogo value,
  DirectAuthThemeLogoMessage message,
) {
  expect(value.kind.rawValue, message.kind, reason: 'DirectAuthThemeLogo.kind');
  expect(value.url, message.url, reason: 'DirectAuthThemeLogo.url');
  expect(value.darkUrl, message.darkUrl, reason: 'DirectAuthThemeLogo.darkUrl');
  expect(value.alt, message.alt, reason: 'DirectAuthThemeLogo.alt');
}

void expectDirectAuthThemeMetricsMessage(
  CanopyDirectAuthThemeMetrics value,
  DirectAuthThemeMetricsMessage message,
) {
  expectDirectAuthThemeTextMetricsMessage(value.text, message.text);
  expectDirectAuthThemeCardMetricsMessage(value.card, message.card);
  expectDirectAuthThemeBrandMetricsMessage(value.brand, message.brand);
  expectDirectAuthThemeHeadingMetricsMessage(value.heading, message.heading);
  expectDirectAuthThemeSpacingMetricsMessage(value.spacing, message.spacing);
  expectDirectAuthThemeFieldsMetricsMessage(value.fields, message.fields);
  expectDirectAuthThemeButtonsMetricsMessage(value.buttons, message.buttons);
  expectDirectAuthThemeLinksMetricsMessage(value.links, message.links);
  expectDirectAuthThemeAlertsMetricsMessage(value.alerts, message.alerts);
  expectDirectAuthThemeCheckboxMetricsMessage(value.checkbox, message.checkbox);
  expectDirectAuthThemeMethodRowsMetricsMessage(
    value.methodRows,
    message.methodRows,
  );
  expectDirectAuthThemeCodesMetricsMessage(value.codes, message.codes);
  expectDirectAuthThemeQrMetricsMessage(value.qr, message.qr);
  expectDirectAuthThemeTabsMetricsMessage(value.tabs, message.tabs);
  expectDirectAuthThemeFooterMetricsMessage(value.footer, message.footer);
  expectDirectAuthThemeCompactMetricsMessage(value.compact, message.compact);
}

void expectDirectAuthThemeTextMetricsMessage(
  CanopyDirectAuthThemeTextMetrics value,
  DirectAuthThemeTextMetricsMessage message,
) {
  expect(
    value.fontSize,
    message.fontSize,
    reason: 'DirectAuthThemeTextMetrics.fontSize',
  );
  expect(
    value.lineHeight,
    message.lineHeight,
    reason: 'DirectAuthThemeTextMetrics.lineHeight',
  );
}

void expectDirectAuthThemeCardMetricsMessage(
  CanopyDirectAuthThemeCardMetrics value,
  DirectAuthThemeCardMetricsMessage message,
) {
  expect(
    value.paddingTop,
    message.paddingTop,
    reason: 'DirectAuthThemeCardMetrics.paddingTop',
  );
  expect(
    value.paddingInline,
    message.paddingInline,
    reason: 'DirectAuthThemeCardMetrics.paddingInline',
  );
  expect(
    value.paddingBottom,
    message.paddingBottom,
    reason: 'DirectAuthThemeCardMetrics.paddingBottom',
  );
  expect(
    value.maxWidth,
    message.maxWidth,
    reason: 'DirectAuthThemeCardMetrics.maxWidth',
  );
  expect(
    value.wideMaxWidth,
    message.wideMaxWidth,
    reason: 'DirectAuthThemeCardMetrics.wideMaxWidth',
  );
  expect(
    value.columnGap,
    message.columnGap,
    reason: 'DirectAuthThemeCardMetrics.columnGap',
  );
  expect(
    value.pagePaddingBlock,
    message.pagePaddingBlock,
    reason: 'DirectAuthThemeCardMetrics.pagePaddingBlock',
  );
  expect(
    value.pagePaddingInline,
    message.pagePaddingInline,
    reason: 'DirectAuthThemeCardMetrics.pagePaddingInline',
  );
}

void expectDirectAuthThemeBrandMetricsMessage(
  CanopyDirectAuthThemeBrandMetrics value,
  DirectAuthThemeBrandMetricsMessage message,
) {
  expect(
    value.marginBottom,
    message.marginBottom,
    reason: 'DirectAuthThemeBrandMetrics.marginBottom',
  );
  expect(
    value.logoMaxHeight,
    message.logoMaxHeight,
    reason: 'DirectAuthThemeBrandMetrics.logoMaxHeight',
  );
  expect(
    value.logoMaxWidth,
    message.logoMaxWidth,
    reason: 'DirectAuthThemeBrandMetrics.logoMaxWidth',
  );
  expect(
    value.iconSize,
    message.iconSize,
    reason: 'DirectAuthThemeBrandMetrics.iconSize',
  );
  expect(
    value.iconGap,
    message.iconGap,
    reason: 'DirectAuthThemeBrandMetrics.iconGap',
  );
  expect(
    value.wordmarkFontSize,
    message.wordmarkFontSize,
    reason: 'DirectAuthThemeBrandMetrics.wordmarkFontSize',
  );
  expect(
    value.wordmarkFontWeight,
    message.wordmarkFontWeight,
    reason: 'DirectAuthThemeBrandMetrics.wordmarkFontWeight',
  );
  expect(
    value.wordmarkLetterSpacing,
    message.wordmarkLetterSpacing,
    reason: 'DirectAuthThemeBrandMetrics.wordmarkLetterSpacing',
  );
}

void expectDirectAuthThemeHeadingMetricsMessage(
  CanopyDirectAuthThemeHeadingMetrics value,
  DirectAuthThemeHeadingMetricsMessage message,
) {
  expect(
    value.fontSize,
    message.fontSize,
    reason: 'DirectAuthThemeHeadingMetrics.fontSize',
  );
  expect(
    value.fontWeight,
    message.fontWeight,
    reason: 'DirectAuthThemeHeadingMetrics.fontWeight',
  );
  expect(
    value.lineHeight,
    message.lineHeight,
    reason: 'DirectAuthThemeHeadingMetrics.lineHeight',
  );
  expect(
    value.letterSpacing,
    message.letterSpacing,
    reason: 'DirectAuthThemeHeadingMetrics.letterSpacing',
  );
  expect(
    value.subtitleGap,
    message.subtitleGap,
    reason: 'DirectAuthThemeHeadingMetrics.subtitleGap',
  );
  expect(
    value.markSize,
    message.markSize,
    reason: 'DirectAuthThemeHeadingMetrics.markSize',
  );
  expect(
    value.markIconSize,
    message.markIconSize,
    reason: 'DirectAuthThemeHeadingMetrics.markIconSize',
  );
  expect(
    value.markGap,
    message.markGap,
    reason: 'DirectAuthThemeHeadingMetrics.markGap',
  );
  expect(
    value.contextFontSize,
    message.contextFontSize,
    reason: 'DirectAuthThemeHeadingMetrics.contextFontSize',
  );
  expect(
    value.contextGap,
    message.contextGap,
    reason: 'DirectAuthThemeHeadingMetrics.contextGap',
  );
}

void expectDirectAuthThemeSpacingMetricsMessage(
  CanopyDirectAuthThemeSpacingMetrics value,
  DirectAuthThemeSpacingMetricsMessage message,
) {
  expect(
    value.bodyGap,
    message.bodyGap,
    reason: 'DirectAuthThemeSpacingMetrics.bodyGap',
  );
  expect(
    value.fieldGap,
    message.fieldGap,
    reason: 'DirectAuthThemeSpacingMetrics.fieldGap',
  );
  expect(
    value.alertGap,
    message.alertGap,
    reason: 'DirectAuthThemeSpacingMetrics.alertGap',
  );
  expect(
    value.alertBodyGap,
    message.alertBodyGap,
    reason: 'DirectAuthThemeSpacingMetrics.alertBodyGap',
  );
}

void expectDirectAuthThemeFieldsMetricsMessage(
  CanopyDirectAuthThemeFieldsMetrics value,
  DirectAuthThemeFieldsMetricsMessage message,
) {
  expect(
    value.labelFontSize,
    message.labelFontSize,
    reason: 'DirectAuthThemeFieldsMetrics.labelFontSize',
  );
  expect(
    value.labelFontWeight,
    message.labelFontWeight,
    reason: 'DirectAuthThemeFieldsMetrics.labelFontWeight',
  );
  expect(
    value.labelGap,
    message.labelGap,
    reason: 'DirectAuthThemeFieldsMetrics.labelGap',
  );
  expect(
    value.height,
    message.height,
    reason: 'DirectAuthThemeFieldsMetrics.height',
  );
  expect(
    value.borderWidth,
    message.borderWidth,
    reason: 'DirectAuthThemeFieldsMetrics.borderWidth',
  );
  expect(
    value.paddingBlock,
    message.paddingBlock,
    reason: 'DirectAuthThemeFieldsMetrics.paddingBlock',
  );
  expect(
    value.paddingInline,
    message.paddingInline,
    reason: 'DirectAuthThemeFieldsMetrics.paddingInline',
  );
  expect(
    value.fontSize,
    message.fontSize,
    reason: 'DirectAuthThemeFieldsMetrics.fontSize',
  );
  expect(
    value.codeLetterSpacing,
    message.codeLetterSpacing,
    reason: 'DirectAuthThemeFieldsMetrics.codeLetterSpacing',
  );
  expect(
    value.focusRingWidth,
    message.focusRingWidth,
    reason: 'DirectAuthThemeFieldsMetrics.focusRingWidth',
  );
  expect(
    value.focusHaloWidth,
    message.focusHaloWidth,
    reason: 'DirectAuthThemeFieldsMetrics.focusHaloWidth',
  );
  expect(
    value.hintFontSize,
    message.hintFontSize,
    reason: 'DirectAuthThemeFieldsMetrics.hintFontSize',
  );
  expect(
    value.hintGap,
    message.hintGap,
    reason: 'DirectAuthThemeFieldsMetrics.hintGap',
  );
  expect(
    value.errorFontSize,
    message.errorFontSize,
    reason: 'DirectAuthThemeFieldsMetrics.errorFontSize',
  );
  expect(
    value.errorFontWeight,
    message.errorFontWeight,
    reason: 'DirectAuthThemeFieldsMetrics.errorFontWeight',
  );
  expect(
    value.errorGap,
    message.errorGap,
    reason: 'DirectAuthThemeFieldsMetrics.errorGap',
  );
  expect(
    value.errorIconSize,
    message.errorIconSize,
    reason: 'DirectAuthThemeFieldsMetrics.errorIconSize',
  );
  expect(
    value.pairGap,
    message.pairGap,
    reason: 'DirectAuthThemeFieldsMetrics.pairGap',
  );
  expect(
    value.pairColumns,
    message.pairColumns,
    reason: 'DirectAuthThemeFieldsMetrics.pairColumns',
  );
}

void expectDirectAuthThemeButtonsMetricsMessage(
  CanopyDirectAuthThemeButtonsMetrics value,
  DirectAuthThemeButtonsMetricsMessage message,
) {
  expect(
    value.height,
    message.height,
    reason: 'DirectAuthThemeButtonsMetrics.height',
  );
  expect(
    value.paddingBlock,
    message.paddingBlock,
    reason: 'DirectAuthThemeButtonsMetrics.paddingBlock',
  );
  expect(
    value.paddingInline,
    message.paddingInline,
    reason: 'DirectAuthThemeButtonsMetrics.paddingInline',
  );
  expect(
    value.fontSize,
    message.fontSize,
    reason: 'DirectAuthThemeButtonsMetrics.fontSize',
  );
  expect(
    value.fontWeight,
    message.fontWeight,
    reason: 'DirectAuthThemeButtonsMetrics.fontWeight',
  );
  expect(value.gap, message.gap, reason: 'DirectAuthThemeButtonsMetrics.gap');
  expect(
    value.iconSize,
    message.iconSize,
    reason: 'DirectAuthThemeButtonsMetrics.iconSize',
  );
  expect(
    value.borderWidth,
    message.borderWidth,
    reason: 'DirectAuthThemeButtonsMetrics.borderWidth',
  );
  expect(
    value.smallHeight,
    message.smallHeight,
    reason: 'DirectAuthThemeButtonsMetrics.smallHeight',
  );
  expect(
    value.smallPaddingBlock,
    message.smallPaddingBlock,
    reason: 'DirectAuthThemeButtonsMetrics.smallPaddingBlock',
  );
  expect(
    value.smallPaddingInline,
    message.smallPaddingInline,
    reason: 'DirectAuthThemeButtonsMetrics.smallPaddingInline',
  );
  expect(
    value.smallFontSize,
    message.smallFontSize,
    reason: 'DirectAuthThemeButtonsMetrics.smallFontSize',
  );
  expect(
    value.socialGap,
    message.socialGap,
    reason: 'DirectAuthThemeButtonsMetrics.socialGap',
  );
  expect(
    value.socialIconSize,
    message.socialIconSize,
    reason: 'DirectAuthThemeButtonsMetrics.socialIconSize',
  );
  expect(
    value.socialIconGap,
    message.socialIconGap,
    reason: 'DirectAuthThemeButtonsMetrics.socialIconGap',
  );
  expect(
    value.actionsGap,
    message.actionsGap,
    reason: 'DirectAuthThemeButtonsMetrics.actionsGap',
  );
}

void expectDirectAuthThemeLinksMetricsMessage(
  CanopyDirectAuthThemeLinksMetrics value,
  DirectAuthThemeLinksMetricsMessage message,
) {
  expect(
    value.fontSize,
    message.fontSize,
    reason: 'DirectAuthThemeLinksMetrics.fontSize',
  );
  expect(
    value.fontWeight,
    message.fontWeight,
    reason: 'DirectAuthThemeLinksMetrics.fontWeight',
  );
  expect(value.gap, message.gap, reason: 'DirectAuthThemeLinksMetrics.gap');
  expect(
    value.underlineOffset,
    message.underlineOffset,
    reason: 'DirectAuthThemeLinksMetrics.underlineOffset',
  );
  expect(
    value.underlineThickness,
    message.underlineThickness,
    reason: 'DirectAuthThemeLinksMetrics.underlineThickness',
  );
  expect(
    value.dividerFontSize,
    message.dividerFontSize,
    reason: 'DirectAuthThemeLinksMetrics.dividerFontSize',
  );
  expect(
    value.dividerGap,
    message.dividerGap,
    reason: 'DirectAuthThemeLinksMetrics.dividerGap',
  );
}

void expectDirectAuthThemeAlertsMetricsMessage(
  CanopyDirectAuthThemeAlertsMetrics value,
  DirectAuthThemeAlertsMetricsMessage message,
) {
  expect(
    value.paddingBlock,
    message.paddingBlock,
    reason: 'DirectAuthThemeAlertsMetrics.paddingBlock',
  );
  expect(
    value.paddingInline,
    message.paddingInline,
    reason: 'DirectAuthThemeAlertsMetrics.paddingInline',
  );
  expect(
    value.fontSize,
    message.fontSize,
    reason: 'DirectAuthThemeAlertsMetrics.fontSize',
  );
  expect(
    value.lineHeight,
    message.lineHeight,
    reason: 'DirectAuthThemeAlertsMetrics.lineHeight',
  );
  expect(value.gap, message.gap, reason: 'DirectAuthThemeAlertsMetrics.gap');
  expect(
    value.iconSize,
    message.iconSize,
    reason: 'DirectAuthThemeAlertsMetrics.iconSize',
  );
  expect(
    value.titleFontWeight,
    message.titleFontWeight,
    reason: 'DirectAuthThemeAlertsMetrics.titleFontWeight',
  );
}

void expectDirectAuthThemeCheckboxMetricsMessage(
  CanopyDirectAuthThemeCheckboxMetrics value,
  DirectAuthThemeCheckboxMetricsMessage message,
) {
  expect(
    value.size,
    message.size,
    reason: 'DirectAuthThemeCheckboxMetrics.size',
  );
  expect(value.gap, message.gap, reason: 'DirectAuthThemeCheckboxMetrics.gap');
  expect(
    value.fontSize,
    message.fontSize,
    reason: 'DirectAuthThemeCheckboxMetrics.fontSize',
  );
}

void expectDirectAuthThemeMethodRowsMetricsMessage(
  CanopyDirectAuthThemeMethodRowsMetrics value,
  DirectAuthThemeMethodRowsMetricsMessage message,
) {
  expect(
    value.gap,
    message.gap,
    reason: 'DirectAuthThemeMethodRowsMetrics.gap',
  );
  expect(
    value.minHeight,
    message.minHeight,
    reason: 'DirectAuthThemeMethodRowsMetrics.minHeight',
  );
  expect(
    value.paddingBlock,
    message.paddingBlock,
    reason: 'DirectAuthThemeMethodRowsMetrics.paddingBlock',
  );
  expect(
    value.paddingInline,
    message.paddingInline,
    reason: 'DirectAuthThemeMethodRowsMetrics.paddingInline',
  );
  expect(
    value.contentGap,
    message.contentGap,
    reason: 'DirectAuthThemeMethodRowsMetrics.contentGap',
  );
  expect(
    value.iconSize,
    message.iconSize,
    reason: 'DirectAuthThemeMethodRowsMetrics.iconSize',
  );
  expect(
    value.iconGlyphSize,
    message.iconGlyphSize,
    reason: 'DirectAuthThemeMethodRowsMetrics.iconGlyphSize',
  );
  expect(
    value.titleFontSize,
    message.titleFontSize,
    reason: 'DirectAuthThemeMethodRowsMetrics.titleFontSize',
  );
  expect(
    value.titleFontWeight,
    message.titleFontWeight,
    reason: 'DirectAuthThemeMethodRowsMetrics.titleFontWeight',
  );
  expect(
    value.detailFontSize,
    message.detailFontSize,
    reason: 'DirectAuthThemeMethodRowsMetrics.detailFontSize',
  );
}

void expectDirectAuthThemeCodesMetricsMessage(
  CanopyDirectAuthThemeCodesMetrics value,
  DirectAuthThemeCodesMetricsMessage message,
) {
  expect(
    value.columns,
    message.columns,
    reason: 'DirectAuthThemeCodesMetrics.columns',
  );
  expect(
    value.fontSize,
    message.fontSize,
    reason: 'DirectAuthThemeCodesMetrics.fontSize',
  );
  expect(
    value.rowGap,
    message.rowGap,
    reason: 'DirectAuthThemeCodesMetrics.rowGap',
  );
  expect(
    value.columnGap,
    message.columnGap,
    reason: 'DirectAuthThemeCodesMetrics.columnGap',
  );
  expect(
    value.paddingBlock,
    message.paddingBlock,
    reason: 'DirectAuthThemeCodesMetrics.paddingBlock',
  );
  expect(
    value.paddingInline,
    message.paddingInline,
    reason: 'DirectAuthThemeCodesMetrics.paddingInline',
  );
  expect(
    value.keyFontSize,
    message.keyFontSize,
    reason: 'DirectAuthThemeCodesMetrics.keyFontSize',
  );
  expect(
    value.keyLetterSpacing,
    message.keyLetterSpacing,
    reason: 'DirectAuthThemeCodesMetrics.keyLetterSpacing',
  );
  expect(
    value.keyPaddingBlock,
    message.keyPaddingBlock,
    reason: 'DirectAuthThemeCodesMetrics.keyPaddingBlock',
  );
  expect(
    value.keyPaddingInline,
    message.keyPaddingInline,
    reason: 'DirectAuthThemeCodesMetrics.keyPaddingInline',
  );
}

void expectDirectAuthThemeQrMetricsMessage(
  CanopyDirectAuthThemeQrMetrics value,
  DirectAuthThemeQrMetricsMessage message,
) {
  expect(
    value.background,
    message.background,
    reason: 'DirectAuthThemeQrMetrics.background',
  );
  expect(value.size, message.size, reason: 'DirectAuthThemeQrMetrics.size');
  expect(value.gap, message.gap, reason: 'DirectAuthThemeQrMetrics.gap');
}

void expectDirectAuthThemeTabsMetricsMessage(
  CanopyDirectAuthThemeTabsMetrics value,
  DirectAuthThemeTabsMetricsMessage message,
) {
  expect(
    value.marginTop,
    message.marginTop,
    reason: 'DirectAuthThemeTabsMetrics.marginTop',
  );
  expect(
    value.padding,
    message.padding,
    reason: 'DirectAuthThemeTabsMetrics.padding',
  );
  expect(value.gap, message.gap, reason: 'DirectAuthThemeTabsMetrics.gap');
  expect(
    value.minHeight,
    message.minHeight,
    reason: 'DirectAuthThemeTabsMetrics.minHeight',
  );
  expect(
    value.fontSize,
    message.fontSize,
    reason: 'DirectAuthThemeTabsMetrics.fontSize',
  );
  expect(
    value.fontWeight,
    message.fontWeight,
    reason: 'DirectAuthThemeTabsMetrics.fontWeight',
  );
}

void expectDirectAuthThemeFooterMetricsMessage(
  CanopyDirectAuthThemeFooterMetrics value,
  DirectAuthThemeFooterMetricsMessage message,
) {
  expect(
    value.fontSize,
    message.fontSize,
    reason: 'DirectAuthThemeFooterMetrics.fontSize',
  );
  expect(
    value.rowGap,
    message.rowGap,
    reason: 'DirectAuthThemeFooterMetrics.rowGap',
  );
  expect(
    value.columnGap,
    message.columnGap,
    reason: 'DirectAuthThemeFooterMetrics.columnGap',
  );
  expect(
    value.attributionSize,
    message.attributionSize,
    reason: 'DirectAuthThemeFooterMetrics.attributionSize',
  );
}

void expectDirectAuthThemeCompactMetricsMessage(
  CanopyDirectAuthThemeCompactMetrics value,
  DirectAuthThemeCompactMetricsMessage message,
) {
  expect(
    value.breakpoint,
    message.breakpoint,
    reason: 'DirectAuthThemeCompactMetrics.breakpoint',
  );
  expect(value.cardShadow.length, message.cardShadow.length);
  for (var index = 0; index < (message.cardShadow.length); index++) {
    expectDirectAuthThemeShadowLayerMessage(
      value.cardShadow[index],
      message.cardShadow[index],
    );
  }
  expect(
    value.pagePaddingBottom,
    message.pagePaddingBottom,
    reason: 'DirectAuthThemeCompactMetrics.pagePaddingBottom',
  );
  expect(
    value.columnGap,
    message.columnGap,
    reason: 'DirectAuthThemeCompactMetrics.columnGap',
  );
  expect(
    value.cardRadius,
    message.cardRadius,
    reason: 'DirectAuthThemeCompactMetrics.cardRadius',
  );
  expect(
    value.cardBorderWidth,
    message.cardBorderWidth,
    reason: 'DirectAuthThemeCompactMetrics.cardBorderWidth',
  );
  expect(
    value.cardBorderBottomWidth,
    message.cardBorderBottomWidth,
    reason: 'DirectAuthThemeCompactMetrics.cardBorderBottomWidth',
  );
  expect(
    value.cardPaddingTop,
    message.cardPaddingTop,
    reason: 'DirectAuthThemeCompactMetrics.cardPaddingTop',
  );
  expect(
    value.cardPaddingInline,
    message.cardPaddingInline,
    reason: 'DirectAuthThemeCompactMetrics.cardPaddingInline',
  );
  expect(
    value.cardPaddingBottom,
    message.cardPaddingBottom,
    reason: 'DirectAuthThemeCompactMetrics.cardPaddingBottom',
  );
  expect(
    value.headingFontSize,
    message.headingFontSize,
    reason: 'DirectAuthThemeCompactMetrics.headingFontSize',
  );
  expect(
    value.fieldPairColumns,
    message.fieldPairColumns,
    reason: 'DirectAuthThemeCompactMetrics.fieldPairColumns',
  );
  expect(
    value.codesColumns,
    message.codesColumns,
    reason: 'DirectAuthThemeCompactMetrics.codesColumns',
  );
  expect(
    value.codesFontSize,
    message.codesFontSize,
    reason: 'DirectAuthThemeCompactMetrics.codesFontSize',
  );
  expect(
    value.codesLetterSpacing,
    message.codesLetterSpacing,
    reason: 'DirectAuthThemeCompactMetrics.codesLetterSpacing',
  );
  expect(
    value.codesPadding,
    message.codesPadding,
    reason: 'DirectAuthThemeCompactMetrics.codesPadding',
  );
}

void expectEmailVerificationLinkMessage(
  CanopyEmailVerificationLink value,
  EmailVerificationLinkMessage message,
) {
  expect(
    value.state.rawValue,
    message.state,
    reason: 'EmailVerificationLink.state',
  );
}

void expectPasswordResetLinkMessage(
  CanopyPasswordResetLink value,
  PasswordResetLinkMessage message,
) {
  expect(
    value.state.rawValue,
    message.state,
    reason: 'PasswordResetLink.state',
  );
}

void expectInvitationInfoMessage(
  CanopyInvitationInfo value,
  InvitationInfoMessage message,
) {
  expect(value.email, message.email, reason: 'InvitationInfo.email');
  expect(
    value.intent.rawValue,
    message.intent,
    reason: 'InvitationInfo.intent',
  );
  expect(
    value.organizationName,
    message.organizationName,
    reason: 'InvitationInfo.organizationName',
  );
  expect(value.nodeName, message.nodeName, reason: 'InvitationInfo.nodeName');
  expect(value.roleName, message.roleName, reason: 'InvitationInfo.roleName');
  expect(
    value.effectiveFrom,
    message.effectiveFrom,
    reason: 'InvitationInfo.effectiveFrom',
  );
  expect(
    value.effectiveTo,
    message.effectiveTo,
    reason: 'InvitationInfo.effectiveTo',
  );
  expect(
    value.inviterName,
    message.inviterName,
    reason: 'InvitationInfo.inviterName',
  );
  expect(
    value.proofMethods.map((item) => item.rawValue).toList(),
    message.proofMethods,
    reason: 'InvitationInfo.proofMethods',
  );
  expect(
    value.firstName,
    message.firstName,
    reason: 'InvitationInfo.firstName',
  );
  expect(value.lastName, message.lastName, reason: 'InvitationInfo.lastName');
  expect(value.appName, message.appName, reason: 'InvitationInfo.appName');
  expect(
    value.inviterEmail,
    message.inviterEmail,
    reason: 'InvitationInfo.inviterEmail',
  );
  expect(
    value.ssoAvailable,
    message.ssoAvailable,
    reason: 'InvitationInfo.ssoAvailable',
  );
  expect(
    value.existingLogin,
    message.existingLogin,
    reason: 'InvitationInfo.existingLogin',
  );
  expect(
    value.requiresSso,
    message.requiresSso,
    reason: 'InvitationInfo.requiresSso',
  );
  expect(value.signupFields?.length, message.signupFields?.length);
  for (var index = 0; index < (message.signupFields?.length ?? 0); index++) {
    expectSignupFieldMessage(
      value.signupFields![index],
      message.signupFields![index],
    );
  }
  expect(
    value.signedInAsInvitee,
    message.signedInAsInvitee,
    reason: 'InvitationInfo.signedInAsInvitee',
  );
}

void expectAcceptedInvitationMessage(
  CanopyAcceptedInvitation value,
  AcceptedInvitationMessage message,
) {
  expect(
    value.intent.rawValue,
    message.intent,
    reason: 'AcceptedInvitation.intent',
  );
  expect(value.appName, message.appName, reason: 'AcceptedInvitation.appName');
  expect(
    value.organizationName,
    message.organizationName,
    reason: 'AcceptedInvitation.organizationName',
  );
  expect(
    value.nodeName,
    message.nodeName,
    reason: 'AcceptedInvitation.nodeName',
  );
  expect(
    value.roleName,
    message.roleName,
    reason: 'AcceptedInvitation.roleName',
  );
  expect(
    value.effectiveFrom,
    message.effectiveFrom,
    reason: 'AcceptedInvitation.effectiveFrom',
  );
  expect(
    value.alreadyMember,
    message.alreadyMember,
    reason: 'AcceptedInvitation.alreadyMember',
  );
}

void expectSsoRouteMessage(CanopySsoRoute value, SsoRouteMessage message) {
  expect(
    value.ssoAvailable,
    message.ssoAvailable,
    reason: 'SsoRoute.ssoAvailable',
  );
  expect(
    value.connectionId,
    message.connectionId,
    reason: 'SsoRoute.connectionId',
  );
  expect(value.type, message.type, reason: 'SsoRoute.type');
  expect(
    value.allowedMethods,
    message.allowedMethods,
    reason: 'SsoRoute.allowedMethods',
  );
}

void expectLinkedAccountMessage(
  CanopyLinkedAccount value,
  LinkedAccountMessage message,
) {
  expect(value.id, message.id, reason: 'LinkedAccount.id');
  expect(value.label, message.label, reason: 'LinkedAccount.label');
  expect(value.slug, message.slug, reason: 'LinkedAccount.slug');
  expect(value.kind?.rawValue, message.kind, reason: 'LinkedAccount.kind');
  expect(value.email, message.email, reason: 'LinkedAccount.email');
  expect(value.linkedAt, message.linkedAt, reason: 'LinkedAccount.linkedAt');
  expect(
    value.lastUsedAt,
    message.lastUsedAt,
    reason: 'LinkedAccount.lastUsedAt',
  );
}

void expectDirectIdentityMessage(
  CanopyDirectIdentity value,
  DirectIdentityMessage message,
) {
  expect(value.id, message.id, reason: 'DirectIdentity.id');
  expect(value.email, message.email, reason: 'DirectIdentity.email');
  expect(
    value.firstName,
    message.firstName,
    reason: 'DirectIdentity.firstName',
  );
  expect(value.lastName, message.lastName, reason: 'DirectIdentity.lastName');
}

void expectMfaEnrollmentTotpMessage(
  CanopyMfaEnrollmentTotp value,
  MfaEnrollmentTotpMessage message,
) {
  expect(
    value.otpauthUri,
    message.otpauthUri,
    reason: 'MfaEnrollmentTotp.otpauthUri',
  );
  expect(
    value.manualEntryKey,
    message.manualEntryKey,
    reason: 'MfaEnrollmentTotp.manualEntryKey',
  );
}

void expectSignupFieldProblemMessage(
  CanopySignupFieldProblem value,
  SignupFieldProblemMessage message,
) {
  expect(value.key, message.key, reason: 'SignupFieldProblem.key');
  expect(value.code.rawValue, message.code, reason: 'SignupFieldProblem.code');
  expect(
    value.maxLength,
    message.maxLength,
    reason: 'SignupFieldProblem.maxLength',
  );
  expect(value.min, message.min, reason: 'SignupFieldProblem.min');
  expect(value.max, message.max, reason: 'SignupFieldProblem.max');
  expect(value.message, message.message, reason: 'SignupFieldProblem.message');
}
