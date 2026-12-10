// Each Direct API message read from a value written as the API writes it,
// member for member under the API's names, so a conformance case's
// recorded answers can stand for what the native client sends.

import 'package:canopy_flutter/src/messages.g.dart';

Map<String, Object?> _map(Object? value) =>
    (value! as Map<Object?, Object?>).cast<String, Object?>();

T? _maybe<T>(Object? value, T Function(Object value) read) =>
    value == null ? null : read(value);

String _camel(String value) => value.replaceAllMapped(
  RegExp('_([a-z])'),
  (match) => match.group(1)!.toUpperCase(),
);

T _enum<T extends Enum>(List<T> values, Object value) =>
    values.byName(_camel(value as String));

/// The `DirectAuthConfigMessage` read from [json].
DirectAuthConfigMessage directAuthConfigMessageFromJson(
  Map<String, Object?> json,
) => DirectAuthConfigMessage(
  environmentId: json['environment_id'] as String,
  passwordLoginEnabled: json['password_login_enabled'] as bool,
  emailOtpLoginEnabled: json['email_otp_login_enabled'] as bool,
  passkeyLoginEnabled: json['passkey_login_enabled'] as bool,
  nativePasskeysAvailable: json['native_passkeys_available'] as bool,
  ssoLoginEnabled: json['sso_login_enabled'] as bool,
  socialProviders: ((json['social_providers']) as List<Object?>)
      .map((it) => _socialProviderMessage(_map(it)))
      .toList(),
  allowSelfSignup: json['allow_self_signup'] as bool,
  organizationsCreateOnSignup: json['organizations_create_on_signup'] as bool,
  organizationsMembershipRequired:
      json['organizations_membership_required'] as bool,
  requireCaptchaLogin: json['require_captcha_login'] as bool,
  requireCaptchaSignup: json['require_captcha_signup'] as bool,
  authLinksBaseUrl: json['auth_links_base_url'] as String?,
  mfaTrustedDeviceDays: (json['mfa_trusted_device_days'] as num).toInt(),
  passwordPolicy: _passwordPolicyMessage(_map(json['password_policy'])),
  branding: _directAuthBrandingMessage(_map(json['branding'])),
  signupFields: ((json['signup_fields']) as List<Object?>)
      .map((it) => signupFieldMessageFromJson(_map(it)))
      .toList(),
  productDisplayName: json['product_display_name'] as String,
  languages: ((json['languages']) as List<Object?>)
      .map((it) => it as String)
      .toList(),
  defaultLanguage: json['default_language'] as String,
);

SocialProviderMessage _socialProviderMessage(Map<String, Object?> json) =>
    SocialProviderMessage(
      slug: json['slug'] as String,
      kind: json['kind'] as String,
      displayName: json['display_name'] as String,
    );

PasswordPolicyMessage _passwordPolicyMessage(Map<String, Object?> json) =>
    PasswordPolicyMessage(
      minLength: (json['min_length'] as num).toInt(),
      maxLength: (json['max_length'] as num).toInt(),
      requireUppercase: json['require_uppercase'] as bool,
      requireLowercase: json['require_lowercase'] as bool,
      requireNumbers: json['require_numbers'] as bool,
      requireSpecialChar: json['require_special_char'] as bool,
      breachCheck: json['breach_check'] as bool,
    );

DirectAuthBrandingMessage _directAuthBrandingMessage(
  Map<String, Object?> json,
) => DirectAuthBrandingMessage(
  productName: json['product_name'] as String?,
  logoUrl: json['logo_url'] as String?,
  logoKind: json['logo_kind'] as String,
  hostedProductName: json['hosted_product_name'] as String,
  hostedLogo: json['hosted_logo'] as String,
  logoDarkUrl: json['logo_dark_url'] as String?,
  faviconUrl: json['favicon_url'] as String?,
  colorScheme: json['color_scheme'] as String,
  primaryColor: json['primary_color'] as String,
  backgroundColor: json['background_color'] as String?,
  textColor: json['text_color'] as String?,
  surfaceColor: json['surface_color'] as String?,
  primaryDarkColor: json['primary_dark_color'] as String?,
  backgroundDarkColor: json['background_dark_color'] as String?,
  textDarkColor: json['text_dark_color'] as String?,
  surfaceDarkColor: json['surface_dark_color'] as String?,
  layout: json['layout'] as String,
  backgroundStyle: json['background_style'] as String,
  gradientStartColor: json['gradient_start_color'] as String?,
  gradientEndColor: json['gradient_end_color'] as String?,
  gradientStartDarkColor: json['gradient_start_dark_color'] as String?,
  gradientEndDarkColor: json['gradient_end_dark_color'] as String?,
  backgroundImageUrl: json['background_image_url'] as String?,
  backgroundImageDarkUrl: json['background_image_dark_url'] as String?,
  panelHeading: json['panel_heading'] as String?,
  panelText: json['panel_text'] as String?,
  panelImageUrl: json['panel_image_url'] as String?,
  panelImageDarkUrl: json['panel_image_dark_url'] as String?,
  cornerRadius: json['corner_radius'] as String,
  cardStyle: json['card_style'] as String,
  cardShadow: json['card_shadow'] as String,
  headingFont: json['heading_font'] as String?,
  bodyFont: json['body_font'] as String?,
  supportUrl: json['support_url'] as String?,
  termsUrl: json['terms_url'] as String?,
  privacyUrl: json['privacy_url'] as String?,
  noticeHtml: json['notice_html'] as String?,
  footerHtml: json['footer_html'] as String?,
  attribution: json['attribution'] as bool,
);

/// The `SignupFieldMessage` read from [json].
SignupFieldMessage signupFieldMessageFromJson(Map<String, Object?> json) =>
    SignupFieldMessage(
      key: json['key'] as String,
      type: json['type'] as String,
      required: json['required'] as bool,
      label: json['label'] as String?,
      helpText: json['help_text'] as String?,
      personCanSee: json['person_can_see'] as bool?,
      personCanEdit: json['person_can_edit'] as bool?,
      choices: _maybe(
        json['choices'],
        (v) => (v as List<Object?>)
            .map((it) => _signupFieldChoiceMessage(_map(it)))
            .toList(),
      ),
      maxLength: (json['max_length'] as num?)?.toInt(),
      min: (json['min'] as num?)?.toDouble(),
      max: (json['max'] as num?)?.toDouble(),
      pattern: json['pattern'] as String?,
      patternMessage: json['pattern_message'] as String?,
    );

SignupFieldChoiceMessage _signupFieldChoiceMessage(Map<String, Object?> json) =>
    SignupFieldChoiceMessage(
      value: json['value'] as String,
      label: json['label'] as String,
    );

/// The `DirectAuthTextMessage` read from [json].
DirectAuthTextMessage directAuthTextMessageFromJson(
  Map<String, Object?> json,
) => DirectAuthTextMessage(
  language: json['language'] as String,
  direction: json['direction'] as String,
  texts: _map(json['texts']).map((key, it) => MapEntry(key, it as String)),
  refusals: _map(json['refusals'])
      .map((key, it) => MapEntry(key, it as String)),
);

/// The `DirectAuthThemeMessage` read from [json].
DirectAuthThemeMessage directAuthThemeMessageFromJson(
  Map<String, Object?> json,
) => DirectAuthThemeMessage(
  colorScheme: json['color_scheme'] as String,
  light: _directAuthThemeColorsMessage(_map(json['light'])),
  dark: _directAuthThemeColorsMessage(_map(json['dark'])),
  radius: _directAuthThemeRadiusMessage(_map(json['radius'])),
  card: _directAuthThemeCardMessage(_map(json['card'])),
  fonts: _directAuthThemeFontsMessage(_map(json['fonts'])),
  brand: _maybe(json['brand'], (v) => _directAuthThemeBrandMessage(_map(v))),
  metrics: _directAuthThemeMetricsMessage(_map(json['metrics'])),
);

DirectAuthThemeColorsMessage _directAuthThemeColorsMessage(
  Map<String, Object?> json,
) => DirectAuthThemeColorsMessage(
  background: json['background'] as String,
  footer: json['footer'] as String,
  surface: json['surface'] as String,
  surface2: json['surface_2'] as String,
  surface3: json['surface_3'] as String,
  fieldBackground: json['field_background'] as String,
  text: json['text'] as String,
  textSecondary: json['text_secondary'] as String,
  textMuted: json['text_muted'] as String,
  line: json['line'] as String,
  fieldBorder: json['field_border'] as String,
  button: json['button'] as String,
  buttonText: json['button_text'] as String,
  buttonHover: json['button_hover'] as String,
  link: json['link'] as String,
  focus: json['focus'] as String,
  tint: json['tint'] as String,
  tintStrong: json['tint_strong'] as String,
  error: json['error'] as String,
  dangerButton: json['danger_button'] as String,
  dangerButtonText: json['danger_button_text'] as String,
  status: _directAuthThemeStatusesMessage(_map(json['status'])),
);

DirectAuthThemeStatusesMessage _directAuthThemeStatusesMessage(
  Map<String, Object?> json,
) => DirectAuthThemeStatusesMessage(
  red: _directAuthThemeStatusMessage(_map(json['red'])),
  green: _directAuthThemeStatusMessage(_map(json['green'])),
  amber: _directAuthThemeStatusMessage(_map(json['amber'])),
);

DirectAuthThemeStatusMessage _directAuthThemeStatusMessage(
  Map<String, Object?> json,
) => DirectAuthThemeStatusMessage(
  accent: json['accent'] as String,
  tint: json['tint'] as String,
  line: json['line'] as String,
  ink: json['ink'] as String,
);

DirectAuthThemeRadiusMessage _directAuthThemeRadiusMessage(
  Map<String, Object?> json,
) => DirectAuthThemeRadiusMessage(
  card: (json['card'] as num).toDouble(),
  mark: (json['mark'] as num).toDouble(),
  panel: (json['panel'] as num).toDouble(),
  icon: (json['icon'] as num).toDouble(),
  control: (json['control'] as num).toDouble(),
);

DirectAuthThemeCardMessage _directAuthThemeCardMessage(
  Map<String, Object?> json,
) => DirectAuthThemeCardMessage(
  bordered: json['bordered'] as bool,
  borderWidth: (json['border_width'] as num).toDouble(),
  shadow: ((json['shadow']) as List<Object?>)
      .map((it) => _directAuthThemeShadowLayerMessage(_map(it)))
      .toList(),
);

DirectAuthThemeShadowLayerMessage _directAuthThemeShadowLayerMessage(
  Map<String, Object?> json,
) => DirectAuthThemeShadowLayerMessage(
  x: (json['x'] as num).toDouble(),
  y: (json['y'] as num).toDouble(),
  blur: (json['blur'] as num).toDouble(),
  spread: (json['spread'] as num).toDouble(),
  color: json['color'] as String,
  opacity: (json['opacity'] as num).toDouble(),
);

DirectAuthThemeFontsMessage _directAuthThemeFontsMessage(
  Map<String, Object?> json,
) => DirectAuthThemeFontsMessage(
  body: _maybe(json['body'], (v) => _directAuthThemeFontMessage(_map(v))),
  heading: _maybe(json['heading'], (v) => _directAuthThemeFontMessage(_map(v))),
);

DirectAuthThemeFontMessage _directAuthThemeFontMessage(
  Map<String, Object?> json,
) => DirectAuthThemeFontMessage(
  family: json['family'] as String,
  kind: json['kind'] as String,
);

DirectAuthThemeBrandMessage _directAuthThemeBrandMessage(
  Map<String, Object?> json,
) => DirectAuthThemeBrandMessage(
  logo: _maybe(json['logo'], (v) => _directAuthThemeLogoMessage(_map(v))),
  name: json['name'] as String?,
);

DirectAuthThemeLogoMessage _directAuthThemeLogoMessage(
  Map<String, Object?> json,
) => DirectAuthThemeLogoMessage(
  kind: json['kind'] as String,
  url: json['url'] as String,
  darkUrl: json['dark_url'] as String,
  alt: json['alt'] as String,
);

DirectAuthThemeMetricsMessage _directAuthThemeMetricsMessage(
  Map<String, Object?> json,
) => DirectAuthThemeMetricsMessage(
  text: _directAuthThemeTextMetricsMessage(_map(json['text'])),
  card: _directAuthThemeCardMetricsMessage(_map(json['card'])),
  brand: _directAuthThemeBrandMetricsMessage(_map(json['brand'])),
  heading: _directAuthThemeHeadingMetricsMessage(_map(json['heading'])),
  spacing: _directAuthThemeSpacingMetricsMessage(_map(json['spacing'])),
  fields: _directAuthThemeFieldsMetricsMessage(_map(json['fields'])),
  buttons: _directAuthThemeButtonsMetricsMessage(_map(json['buttons'])),
  links: _directAuthThemeLinksMetricsMessage(_map(json['links'])),
  alerts: _directAuthThemeAlertsMetricsMessage(_map(json['alerts'])),
  checkbox: _directAuthThemeCheckboxMetricsMessage(_map(json['checkbox'])),
  methodRows: _directAuthThemeMethodRowsMetricsMessage(
    _map(json['method_rows']),
  ),
  codes: _directAuthThemeCodesMetricsMessage(_map(json['codes'])),
  qr: _directAuthThemeQrMetricsMessage(_map(json['qr'])),
  tabs: _directAuthThemeTabsMetricsMessage(_map(json['tabs'])),
  footer: _directAuthThemeFooterMetricsMessage(_map(json['footer'])),
  compact: _directAuthThemeCompactMetricsMessage(_map(json['compact'])),
);

DirectAuthThemeTextMetricsMessage _directAuthThemeTextMetricsMessage(
  Map<String, Object?> json,
) => DirectAuthThemeTextMetricsMessage(
  fontSize: (json['font_size'] as num).toDouble(),
  lineHeight: (json['line_height'] as num).toDouble(),
);

DirectAuthThemeCardMetricsMessage _directAuthThemeCardMetricsMessage(
  Map<String, Object?> json,
) => DirectAuthThemeCardMetricsMessage(
  paddingTop: (json['padding_top'] as num).toDouble(),
  paddingInline: (json['padding_inline'] as num).toDouble(),
  paddingBottom: (json['padding_bottom'] as num).toDouble(),
  maxWidth: (json['max_width'] as num).toDouble(),
  wideMaxWidth: (json['wide_max_width'] as num).toDouble(),
  columnGap: (json['column_gap'] as num).toDouble(),
  pagePaddingBlock: (json['page_padding_block'] as num).toDouble(),
  pagePaddingInline: (json['page_padding_inline'] as num).toDouble(),
);

DirectAuthThemeBrandMetricsMessage _directAuthThemeBrandMetricsMessage(
  Map<String, Object?> json,
) => DirectAuthThemeBrandMetricsMessage(
  marginBottom: (json['margin_bottom'] as num).toDouble(),
  logoMaxHeight: (json['logo_max_height'] as num).toDouble(),
  logoMaxWidth: (json['logo_max_width'] as num).toDouble(),
  iconSize: (json['icon_size'] as num).toDouble(),
  iconGap: (json['icon_gap'] as num).toDouble(),
  wordmarkFontSize: (json['wordmark_font_size'] as num).toDouble(),
  wordmarkFontWeight: (json['wordmark_font_weight'] as num).toInt(),
  wordmarkLetterSpacing: (json['wordmark_letter_spacing'] as num).toDouble(),
);

DirectAuthThemeHeadingMetricsMessage _directAuthThemeHeadingMetricsMessage(
  Map<String, Object?> json,
) => DirectAuthThemeHeadingMetricsMessage(
  fontSize: (json['font_size'] as num).toDouble(),
  fontWeight: (json['font_weight'] as num).toInt(),
  lineHeight: (json['line_height'] as num).toDouble(),
  letterSpacing: (json['letter_spacing'] as num).toDouble(),
  subtitleGap: (json['subtitle_gap'] as num).toDouble(),
  markSize: (json['mark_size'] as num).toDouble(),
  markIconSize: (json['mark_icon_size'] as num).toDouble(),
  markGap: (json['mark_gap'] as num).toDouble(),
  contextFontSize: (json['context_font_size'] as num).toDouble(),
  contextGap: (json['context_gap'] as num).toDouble(),
);

DirectAuthThemeSpacingMetricsMessage _directAuthThemeSpacingMetricsMessage(
  Map<String, Object?> json,
) => DirectAuthThemeSpacingMetricsMessage(
  bodyGap: (json['body_gap'] as num).toDouble(),
  fieldGap: (json['field_gap'] as num).toDouble(),
  alertGap: (json['alert_gap'] as num).toDouble(),
  alertBodyGap: (json['alert_body_gap'] as num).toDouble(),
);

DirectAuthThemeFieldsMetricsMessage _directAuthThemeFieldsMetricsMessage(
  Map<String, Object?> json,
) => DirectAuthThemeFieldsMetricsMessage(
  labelFontSize: (json['label_font_size'] as num).toDouble(),
  labelFontWeight: (json['label_font_weight'] as num).toInt(),
  labelGap: (json['label_gap'] as num).toDouble(),
  height: (json['height'] as num).toDouble(),
  borderWidth: (json['border_width'] as num).toDouble(),
  paddingBlock: (json['padding_block'] as num).toDouble(),
  paddingInline: (json['padding_inline'] as num).toDouble(),
  fontSize: (json['font_size'] as num).toDouble(),
  codeLetterSpacing: (json['code_letter_spacing'] as num).toDouble(),
  focusRingWidth: (json['focus_ring_width'] as num).toDouble(),
  focusHaloWidth: (json['focus_halo_width'] as num).toDouble(),
  hintFontSize: (json['hint_font_size'] as num).toDouble(),
  hintGap: (json['hint_gap'] as num).toDouble(),
  errorFontSize: (json['error_font_size'] as num).toDouble(),
  errorFontWeight: (json['error_font_weight'] as num).toInt(),
  errorGap: (json['error_gap'] as num).toDouble(),
  errorIconSize: (json['error_icon_size'] as num).toDouble(),
  pairGap: (json['pair_gap'] as num).toDouble(),
  pairColumns: (json['pair_columns'] as num).toInt(),
);

DirectAuthThemeButtonsMetricsMessage _directAuthThemeButtonsMetricsMessage(
  Map<String, Object?> json,
) => DirectAuthThemeButtonsMetricsMessage(
  height: (json['height'] as num).toDouble(),
  paddingBlock: (json['padding_block'] as num).toDouble(),
  paddingInline: (json['padding_inline'] as num).toDouble(),
  fontSize: (json['font_size'] as num).toDouble(),
  fontWeight: (json['font_weight'] as num).toInt(),
  gap: (json['gap'] as num).toDouble(),
  iconSize: (json['icon_size'] as num).toDouble(),
  borderWidth: (json['border_width'] as num).toDouble(),
  smallHeight: (json['small_height'] as num).toDouble(),
  smallPaddingBlock: (json['small_padding_block'] as num).toDouble(),
  smallPaddingInline: (json['small_padding_inline'] as num).toDouble(),
  smallFontSize: (json['small_font_size'] as num).toDouble(),
  socialGap: (json['social_gap'] as num).toDouble(),
  socialIconSize: (json['social_icon_size'] as num).toDouble(),
  socialIconGap: (json['social_icon_gap'] as num).toDouble(),
  actionsGap: (json['actions_gap'] as num).toDouble(),
);

DirectAuthThemeLinksMetricsMessage _directAuthThemeLinksMetricsMessage(
  Map<String, Object?> json,
) => DirectAuthThemeLinksMetricsMessage(
  fontSize: (json['font_size'] as num).toDouble(),
  fontWeight: (json['font_weight'] as num).toInt(),
  gap: (json['gap'] as num).toDouble(),
  underlineOffset: (json['underline_offset'] as num).toDouble(),
  underlineThickness: (json['underline_thickness'] as num).toDouble(),
  dividerFontSize: (json['divider_font_size'] as num).toDouble(),
  dividerGap: (json['divider_gap'] as num).toDouble(),
);

DirectAuthThemeAlertsMetricsMessage _directAuthThemeAlertsMetricsMessage(
  Map<String, Object?> json,
) => DirectAuthThemeAlertsMetricsMessage(
  paddingBlock: (json['padding_block'] as num).toDouble(),
  paddingInline: (json['padding_inline'] as num).toDouble(),
  fontSize: (json['font_size'] as num).toDouble(),
  lineHeight: (json['line_height'] as num).toDouble(),
  gap: (json['gap'] as num).toDouble(),
  iconSize: (json['icon_size'] as num).toDouble(),
  titleFontWeight: (json['title_font_weight'] as num).toInt(),
);

DirectAuthThemeCheckboxMetricsMessage _directAuthThemeCheckboxMetricsMessage(
  Map<String, Object?> json,
) => DirectAuthThemeCheckboxMetricsMessage(
  size: (json['size'] as num).toDouble(),
  gap: (json['gap'] as num).toDouble(),
  fontSize: (json['font_size'] as num).toDouble(),
);

DirectAuthThemeMethodRowsMetricsMessage
_directAuthThemeMethodRowsMetricsMessage(Map<String, Object?> json) =>
    DirectAuthThemeMethodRowsMetricsMessage(
      gap: (json['gap'] as num).toDouble(),
      minHeight: (json['min_height'] as num).toDouble(),
      paddingBlock: (json['padding_block'] as num).toDouble(),
      paddingInline: (json['padding_inline'] as num).toDouble(),
      contentGap: (json['content_gap'] as num).toDouble(),
      iconSize: (json['icon_size'] as num).toDouble(),
      iconGlyphSize: (json['icon_glyph_size'] as num).toDouble(),
      titleFontSize: (json['title_font_size'] as num).toDouble(),
      titleFontWeight: (json['title_font_weight'] as num).toInt(),
      detailFontSize: (json['detail_font_size'] as num).toDouble(),
    );

DirectAuthThemeCodesMetricsMessage _directAuthThemeCodesMetricsMessage(
  Map<String, Object?> json,
) => DirectAuthThemeCodesMetricsMessage(
  columns: (json['columns'] as num).toInt(),
  fontSize: (json['font_size'] as num).toDouble(),
  rowGap: (json['row_gap'] as num).toDouble(),
  columnGap: (json['column_gap'] as num).toDouble(),
  paddingBlock: (json['padding_block'] as num).toDouble(),
  paddingInline: (json['padding_inline'] as num).toDouble(),
  keyFontSize: (json['key_font_size'] as num).toDouble(),
  keyLetterSpacing: (json['key_letter_spacing'] as num).toDouble(),
  keyPaddingBlock: (json['key_padding_block'] as num).toDouble(),
  keyPaddingInline: (json['key_padding_inline'] as num).toDouble(),
);

DirectAuthThemeQrMetricsMessage _directAuthThemeQrMetricsMessage(
  Map<String, Object?> json,
) => DirectAuthThemeQrMetricsMessage(
  background: json['background'] as String,
  size: (json['size'] as num).toDouble(),
  gap: (json['gap'] as num).toDouble(),
);

DirectAuthThemeTabsMetricsMessage _directAuthThemeTabsMetricsMessage(
  Map<String, Object?> json,
) => DirectAuthThemeTabsMetricsMessage(
  marginTop: (json['margin_top'] as num).toDouble(),
  padding: (json['padding'] as num).toDouble(),
  gap: (json['gap'] as num).toDouble(),
  minHeight: (json['min_height'] as num).toDouble(),
  fontSize: (json['font_size'] as num).toDouble(),
  fontWeight: (json['font_weight'] as num).toInt(),
);

DirectAuthThemeFooterMetricsMessage _directAuthThemeFooterMetricsMessage(
  Map<String, Object?> json,
) => DirectAuthThemeFooterMetricsMessage(
  fontSize: (json['font_size'] as num).toDouble(),
  rowGap: (json['row_gap'] as num).toDouble(),
  columnGap: (json['column_gap'] as num).toDouble(),
  attributionSize: (json['attribution_size'] as num).toDouble(),
);

DirectAuthThemeCompactMetricsMessage _directAuthThemeCompactMetricsMessage(
  Map<String, Object?> json,
) => DirectAuthThemeCompactMetricsMessage(
  breakpoint: (json['breakpoint'] as num).toInt(),
  cardShadow: ((json['card_shadow']) as List<Object?>)
      .map((it) => _directAuthThemeShadowLayerMessage(_map(it)))
      .toList(),
  pagePaddingBottom: (json['page_padding_bottom'] as num).toDouble(),
  columnGap: (json['column_gap'] as num).toDouble(),
  cardRadius: (json['card_radius'] as num).toDouble(),
  cardBorderWidth: (json['card_border_width'] as num).toDouble(),
  cardBorderBottomWidth: (json['card_border_bottom_width'] as num).toDouble(),
  cardPaddingTop: (json['card_padding_top'] as num).toDouble(),
  cardPaddingInline: (json['card_padding_inline'] as num).toDouble(),
  cardPaddingBottom: (json['card_padding_bottom'] as num).toDouble(),
  headingFontSize: (json['heading_font_size'] as num).toDouble(),
  fieldPairColumns: (json['field_pair_columns'] as num).toInt(),
  codesColumns: (json['codes_columns'] as num).toInt(),
  codesFontSize: (json['codes_font_size'] as num).toDouble(),
  codesLetterSpacing: (json['codes_letter_spacing'] as num).toDouble(),
  codesPadding: (json['codes_padding'] as num).toDouble(),
);

/// The `SignInStepMessage` read from [json].
SignInStepMessage signInStepMessageFromJson(Map<String, Object?> json) =>
    SignInStepMessage(
      kind: _enum(SignInStepKind.values, json['status']!),
      identity: _maybe(
        json['identity'],
        (v) => directIdentityMessageFromJson(_map(v)),
      ),
      mfaEnrollmentPending: json['mfa_enrollment_pending'] as String?,
      deviceRemembered: json['device_remembered'] as bool?,
      recoveryCodes: _maybe(
        json['recovery_codes'],
        (v) => (v as List<Object?>).map((it) => it as String).toList(),
      ),
      factors: _maybe(
        json['factors'],
        (v) => (v as List<Object?>).map((it) => it as String).toList(),
      ),
      challengeToken: json['challenge_token'] as String?,
      expiresAt: json['expires_at'] as String?,
      enrollmentToken: json['enrollment_token'] as String?,
      totp: _maybe(json['totp'], (v) => _mfaEnrollmentTotpMessage(_map(v))),
      completionToken: json['completion_token'] as String?,
      fields: _maybe(
        json['fields'],
        (v) => (v as List<Object?>)
            .map((it) => signupFieldMessageFromJson(_map(it)))
            .toList(),
      ),
      email: json['email'] as String?,
    );

/// The `DirectIdentityMessage` read from [json].
DirectIdentityMessage directIdentityMessageFromJson(
  Map<String, Object?> json,
) => DirectIdentityMessage(
  id: json['id'] as String,
  email: json['email'] as String,
  firstName: json['first_name'] as String,
  lastName: json['last_name'] as String,
);

MfaEnrollmentTotpMessage _mfaEnrollmentTotpMessage(Map<String, Object?> json) =>
    MfaEnrollmentTotpMessage(
      otpauthUri: json['otpauth_uri'] as String,
      manualEntryKey: json['manual_entry_key'] as String,
    );

/// The `InvitationInfoMessage` read from [json].
InvitationInfoMessage invitationInfoMessageFromJson(
  Map<String, Object?> json,
) => InvitationInfoMessage(
  email: json['email'] as String,
  intent: json['intent'] as String,
  organizationName: json['organization_name'] as String?,
  nodeName: json['node_name'] as String?,
  roleName: json['role_name'] as String?,
  effectiveFrom: json['effective_from'] as String?,
  effectiveTo: json['effective_to'] as String?,
  inviterName: json['inviter_name'] as String?,
  proofMethods: ((json['proof_methods']) as List<Object?>)
      .map((it) => it as String)
      .toList(),
  firstName: json['first_name'] as String,
  lastName: json['last_name'] as String,
  appName: json['app_name'] as String,
  inviterEmail: json['inviter_email'] as String?,
  ssoAvailable: json['sso_available'] as bool?,
  existingLogin: json['existing_login'] as bool?,
  requiresSso: json['requires_sso'] as bool,
  signupFields: _maybe(
    json['signup_fields'],
    (v) => (v as List<Object?>)
        .map((it) => signupFieldMessageFromJson(_map(it)))
        .toList(),
  ),
  signedInAsInvitee: json['signed_in_as_invitee'] as bool?,
);

/// The `AcceptedInvitationMessage` read from [json].
AcceptedInvitationMessage acceptedInvitationMessageFromJson(
  Map<String, Object?> json,
) => AcceptedInvitationMessage(
  intent: json['intent'] as String,
  appName: json['app_name'] as String?,
  organizationName: json['organization_name'] as String?,
  nodeName: json['node_name'] as String?,
  roleName: json['role_name'] as String?,
  effectiveFrom: json['effective_from'] as String?,
  alreadyMember: json['already_member'] as bool,
);

/// The `SsoRouteMessage` read from [json].
SsoRouteMessage ssoRouteMessageFromJson(Map<String, Object?> json) =>
    SsoRouteMessage(
      ssoAvailable: json['sso_available'] as bool,
      connectionId: json['connection_id'] as String?,
      type: json['type'] as String?,
      allowedMethods: _maybe(
        json['allowed_methods'],
        (v) => (v as List<Object?>).map((it) => it as String).toList(),
      ),
    );

/// The `SignupFieldProblemMessage` read from [json].
SignupFieldProblemMessage signupFieldProblemMessageFromJson(
  Map<String, Object?> json,
) => SignupFieldProblemMessage(
  key: json['key'] as String,
  code: json['code'] as String,
  maxLength: (json['max_length'] as num?)?.toInt(),
  min: (json['min'] as num?)?.toDouble(),
  max: (json['max'] as num?)?.toDouble(),
  message: json['message'] as String,
);

/// The `EmailVerificationLinkMessage` read from [json].
EmailVerificationLinkMessage emailVerificationLinkMessageFromJson(
  Map<String, Object?> json,
) => EmailVerificationLinkMessage(state: json['state'] as String);

/// The `PasswordResetLinkMessage` read from [json].
PasswordResetLinkMessage passwordResetLinkMessageFromJson(
  Map<String, Object?> json,
) => PasswordResetLinkMessage(state: json['state'] as String);
