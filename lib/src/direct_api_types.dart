import 'package:flutter/foundation.dart';

import 'messages.g.dart';

// The Direct API's reads, field for field as Canopy's native SDKs give them. Times are ISO 8601
// strings in UTC, as the API sends them.

/// The kind of a social provider. An open set: a value the API sends that no
/// constant below names still reads, as itself.
extension type const CanopySocialProviderKind(String rawValue)
    implements Object {
  /// `google`.
  static const CanopySocialProviderKind google = CanopySocialProviderKind(
    'google',
  );

  /// `github`.
  static const CanopySocialProviderKind github = CanopySocialProviderKind(
    'github',
  );

  /// `microsoft`.
  static const CanopySocialProviderKind microsoft = CanopySocialProviderKind(
    'microsoft',
  );

  /// `apple`.
  static const CanopySocialProviderKind apple = CanopySocialProviderKind(
    'apple',
  );

  /// `oidc`.
  static const CanopySocialProviderKind oidc = CanopySocialProviderKind('oidc');
}

/// Which color scheme a form is drawn in. An open set: a value the API sends
/// that no constant below names still reads, as itself.
extension type const CanopyColorScheme(String rawValue) implements Object {
  /// `light`.
  static const CanopyColorScheme light = CanopyColorScheme('light');

  /// `dark`.
  static const CanopyColorScheme dark = CanopyColorScheme('dark');

  /// `system`.
  static const CanopyColorScheme system = CanopyColorScheme('system');
}

/// What a logo shows: the full logo, or an icon beside the product name. An
/// open set: a value the API sends that no constant below names still reads, as
/// itself.
extension type const CanopyLogoKind(String rawValue) implements Object {
  /// `full`.
  static const CanopyLogoKind full = CanopyLogoKind('full');

  /// `icon`.
  static const CanopyLogoKind icon = CanopyLogoKind('icon');
}

/// What an invitation does for the person it invites. An open set: a value the
/// API sends that no constant below names still reads, as itself.
extension type const CanopyInvitationIntent(String rawValue) implements Object {
  /// `activate`.
  static const CanopyInvitationIntent activate = CanopyInvitationIntent(
    'activate',
  );

  /// `add_to_app`.
  static const CanopyInvitationIntent addToApp = CanopyInvitationIntent(
    'add_to_app',
  );

  /// `grant`.
  static const CanopyInvitationIntent grant = CanopyInvitationIntent('grant');

  /// `password_reset`.
  static const CanopyInvitationIntent passwordReset = CanopyInvitationIntent(
    'password_reset',
  );
}

/// Whether the hosted pages show the product's name. An open set: a value the
/// API sends that no constant below names still reads, as itself.
extension type const CanopyHostedProductName(String rawValue)
    implements Object {
  /// `show`.
  static const CanopyHostedProductName show = CanopyHostedProductName('show');

  /// `hide`.
  static const CanopyHostedProductName hide = CanopyHostedProductName('hide');
}

/// Whether the hosted pages show the logo. An open set: a value the API sends
/// that no constant below names still reads, as itself.
extension type const CanopyHostedLogo(String rawValue) implements Object {
  /// `show`.
  static const CanopyHostedLogo show = CanopyHostedLogo('show');

  /// `hide`.
  static const CanopyHostedLogo hide = CanopyHostedLogo('hide');
}

/// How the sign-in page is laid out. An open set: a value the API sends that no
/// constant below names still reads, as itself.
extension type const CanopyBrandingLayout(String rawValue) implements Object {
  /// `card`.
  static const CanopyBrandingLayout card = CanopyBrandingLayout('card');

  /// `split`.
  static const CanopyBrandingLayout split = CanopyBrandingLayout('split');
}

/// What fills the page behind the card. An open set: a value the API sends that
/// no constant below names still reads, as itself.
extension type const CanopyBackgroundStyle(String rawValue) implements Object {
  /// `color`.
  static const CanopyBackgroundStyle color = CanopyBackgroundStyle('color');

  /// `gradient`.
  static const CanopyBackgroundStyle gradient = CanopyBackgroundStyle(
    'gradient',
  );

  /// `image`.
  static const CanopyBackgroundStyle image = CanopyBackgroundStyle('image');
}

/// How round the corners are. An open set: a value the API sends that no
/// constant below names still reads, as itself.
extension type const CanopyCornerRadius(String rawValue) implements Object {
  /// `none`.
  static const CanopyCornerRadius none = CanopyCornerRadius('none');

  /// `small`.
  static const CanopyCornerRadius small = CanopyCornerRadius('small');

  /// `medium`.
  static const CanopyCornerRadius medium = CanopyCornerRadius('medium');

  /// `large`.
  static const CanopyCornerRadius large = CanopyCornerRadius('large');
}

/// How the card is set off from the page. An open set: a value the API sends
/// that no constant below names still reads, as itself.
extension type const CanopyCardStyle(String rawValue) implements Object {
  /// `border`.
  static const CanopyCardStyle border = CanopyCardStyle('border');

  /// `flat`.
  static const CanopyCardStyle flat = CanopyCardStyle('flat');
}

/// How strong the card's shadow is. An open set: a value the API sends that no
/// constant below names still reads, as itself.
extension type const CanopyCardShadow(String rawValue) implements Object {
  /// `none`.
  static const CanopyCardShadow none = CanopyCardShadow('none');

  /// `soft`.
  static const CanopyCardShadow soft = CanopyCardShadow('soft');

  /// `strong`.
  static const CanopyCardShadow strong = CanopyCardShadow('strong');
}

/// What a sign-up field is. An open set: a value the API sends that no constant
/// below names still reads, as itself.
extension type const CanopySignupFieldType(String rawValue) implements Object {
  /// `built_in`.
  static const CanopySignupFieldType builtIn = CanopySignupFieldType(
    'built_in',
  );

  /// `short_text`.
  static const CanopySignupFieldType shortText = CanopySignupFieldType(
    'short_text',
  );

  /// `long_text`.
  static const CanopySignupFieldType longText = CanopySignupFieldType(
    'long_text',
  );

  /// `dropdown`.
  static const CanopySignupFieldType dropdown = CanopySignupFieldType(
    'dropdown',
  );

  /// `checkbox`.
  static const CanopySignupFieldType checkbox = CanopySignupFieldType(
    'checkbox',
  );

  /// `number`.
  static const CanopySignupFieldType number = CanopySignupFieldType('number');
}

/// Which way a language runs. An open set: a value the API sends that no
/// constant below names still reads, as itself.
extension type const CanopyTextDirection(String rawValue) implements Object {
  /// `ltr`.
  static const CanopyTextDirection ltr = CanopyTextDirection('ltr');

  /// `rtl`.
  static const CanopyTextDirection rtl = CanopyTextDirection('rtl');
}

/// The generic family a font falls back to. An open set: a value the API sends
/// that no constant below names still reads, as itself.
extension type const CanopyFontKind(String rawValue) implements Object {
  /// `sans-serif`.
  static const CanopyFontKind sansSerif = CanopyFontKind('sans-serif');

  /// `serif`.
  static const CanopyFontKind serif = CanopyFontKind('serif');

  /// `monospace`.
  static const CanopyFontKind monospace = CanopyFontKind('monospace');
}

/// What a verification link would do now. An open set: a value the API sends
/// that no constant below names still reads, as itself.
extension type const CanopyEmailVerificationLinkState(String rawValue)
    implements Object {
  /// `valid`.
  static const CanopyEmailVerificationLinkState valid =
      CanopyEmailVerificationLinkState('valid');

  /// `verified`.
  static const CanopyEmailVerificationLinkState verified =
      CanopyEmailVerificationLinkState('verified');

  /// `invalid`.
  static const CanopyEmailVerificationLinkState invalid =
      CanopyEmailVerificationLinkState('invalid');

  /// `expired`.
  static const CanopyEmailVerificationLinkState expired =
      CanopyEmailVerificationLinkState('expired');

  /// `replaced`.
  static const CanopyEmailVerificationLinkState replaced =
      CanopyEmailVerificationLinkState('replaced');
}

/// What a password reset link would do now. An open set: a value the API sends
/// that no constant below names still reads, as itself.
extension type const CanopyPasswordResetLinkState(String rawValue)
    implements Object {
  /// `valid`.
  static const CanopyPasswordResetLinkState valid =
      CanopyPasswordResetLinkState('valid');

  /// `invalid`.
  static const CanopyPasswordResetLinkState invalid =
      CanopyPasswordResetLinkState('invalid');

  /// `expired`.
  static const CanopyPasswordResetLinkState expired =
      CanopyPasswordResetLinkState('expired');

  /// `used`.
  static const CanopyPasswordResetLinkState used = CanopyPasswordResetLinkState(
    'used',
  );

  /// `replaced`.
  static const CanopyPasswordResetLinkState replaced =
      CanopyPasswordResetLinkState('replaced');
}

/// How a person may prove an invitation is theirs. An open set: a value the API
/// sends that no constant below names still reads, as itself.
extension type const CanopyInvitationProofMethod(String rawValue)
    implements Object {
  /// `password`.
  static const CanopyInvitationProofMethod password =
      CanopyInvitationProofMethod('password');

  /// `session`.
  static const CanopyInvitationProofMethod session =
      CanopyInvitationProofMethod('session');
}

/// Why a sign-up field was refused. An open set: a value the API sends that no
/// constant below names still reads, as itself.
extension type const CanopySignupFieldProblemCode(String rawValue)
    implements Object {
  /// `required`.
  static const CanopySignupFieldProblemCode required =
      CanopySignupFieldProblemCode('required');

  /// `not_asked`.
  static const CanopySignupFieldProblemCode notAsked =
      CanopySignupFieldProblemCode('not_asked');

  /// `not_editable`.
  static const CanopySignupFieldProblemCode notEditable =
      CanopySignupFieldProblemCode('not_editable');

  /// `not_text`.
  static const CanopySignupFieldProblemCode notText =
      CanopySignupFieldProblemCode('not_text');

  /// `not_a_number`.
  static const CanopySignupFieldProblemCode notANumber =
      CanopySignupFieldProblemCode('not_a_number');

  /// `not_a_boolean`.
  static const CanopySignupFieldProblemCode notABoolean =
      CanopySignupFieldProblemCode('not_a_boolean');

  /// `not_a_choice`.
  static const CanopySignupFieldProblemCode notAChoice =
      CanopySignupFieldProblemCode('not_a_choice');

  /// `too_long`.
  static const CanopySignupFieldProblemCode tooLong =
      CanopySignupFieldProblemCode('too_long');

  /// `too_low`.
  static const CanopySignupFieldProblemCode tooLow =
      CanopySignupFieldProblemCode('too_low');

  /// `too_high`.
  static const CanopySignupFieldProblemCode tooHigh =
      CanopySignupFieldProblemCode('too_high');

  /// `not_one_line`.
  static const CanopySignupFieldProblemCode notOneLine =
      CanopySignupFieldProblemCode('not_one_line');

  /// `pattern`.
  static const CanopySignupFieldProblemCode pattern =
      CanopySignupFieldProblemCode('pattern');
}

/// The Environment's sign-in methods, branding, sign-up fields and languages,
/// as `CanopyDirectClient.getConfig` reads them.
@immutable
class CanopyDirectAuthConfig {
  /// A value with these fields.
  const CanopyDirectAuthConfig({
    required this.environmentId,
    required this.passwordLoginEnabled,
    required this.emailOtpLoginEnabled,
    required this.passkeyLoginEnabled,
    required this.nativePasskeysAvailable,
    required this.ssoLoginEnabled,
    required this.socialProviders,
    required this.allowSelfSignup,
    required this.organizationsCreateOnSignup,
    required this.organizationsMembershipRequired,
    required this.requireCaptchaLogin,
    required this.requireCaptchaSignup,
    this.authLinksBaseUrl,
    required this.mfaTrustedDeviceDays,
    required this.passwordPolicy,
    required this.branding,
    required this.signupFields,
    required this.productDisplayName,
    required this.languages,
    required this.defaultLanguage,
  });

  /// The Environment the publishable key names: the same id an identity access
  /// token carries as its `environment_id` claim, so a page can tell whether a
  /// session it holds belongs to this Environment.
  final String environmentId;

  /// Whether password (email + password) login is enabled for this Environment.
  final bool passwordLoginEnabled;

  /// Whether passwordless email-OTP login is enabled for this Environment.
  final bool emailOtpLoginEnabled;

  /// Whether an identity holding a passkey can sign in with it alone (`POST
  /// /v1/identity/auth/login/passkey/options` and `/verify`). A passkey sign-in
  /// counts as the second factor.
  final bool passkeyLoginEnabled;

  /// Whether a phone app holding this publishable key can run a passkey
  /// ceremony in this Environment: the key is `native`, a relying party a phone
  /// will let the app use resolves (the Environment's `webauthn_rp_id` once its
  /// domain serves the files naming the apps, otherwise its active custom auth
  /// domain), and at least one active OAuth client names an iOS or Android app.
  /// Always `false` for a `web` key. When it is `false`, a passkey ceremony
  /// started with a `native` key answers `403`
  /// (`auth.native_passkeys_unavailable`), and a sign-in that requires a second
  /// factor offers none of the person's passkeys.
  final bool nativePasskeysAvailable;

  /// Whether single sign-on is a way into this Environment: an active end-user
  /// SSO connection is bound to it, the developer's or an organization's. With
  /// this, password and email-OTP login all off, an email leads nowhere, so a
  /// login page offers only its passkey and provider buttons.
  final bool ssoLoginEnabled;

  /// The social providers this Environment offers, in the order to show them:
  /// Google, GitHub, Microsoft and Apple, then custom providers by display
  /// name. Empty when none is enabled. An organization's policy may still
  /// refuse one for its members.
  final List<CanopySocialProvider> socialProviders;

  /// Whether self-signup (public registration) is enabled.
  final bool allowSelfSignup;

  /// Whether a self-signup creates an organization for the new identity and
  /// makes them its first member, so the first session after verification
  /// already carries `org_id` and `org_roles`.
  final bool organizationsCreateOnSignup;

  /// Whether this Environment refuses a session to an identity that belongs to
  /// no organization (`403 auth.organization_membership_required`), so a
  /// sign-in screen can explain the refusal rather than treat it as a wrong
  /// password.
  final bool organizationsMembershipRequired;

  /// Whether login requires a CAPTCHA token.
  final bool requireCaptchaLogin;

  /// Whether self-signup requires a CAPTCHA token.
  final bool requireCaptchaSignup;

  /// The origin this Environment's auth-email links point at, or null when they
  /// land on Canopy's hosted pages. A consumer rendering its own auth screens
  /// can confirm at boot that links will reach it, at /verify-email,
  /// /reset-password and /accept-invite.
  final String? authLinksBaseUrl;

  /// How many days a device is remembered after a second-factor challenge
  /// answered with `remember_device: true`, so that browser is not challenged
  /// again. 0 means this Environment does not remember devices:
  /// `remember_device` is accepted and does nothing, so offer the choice only
  /// when this is above 0. Set under Authentication → MFA in the Console.
  final int mfaTrustedDeviceDays;

  /// The password rules this Environment enforces, for rendering signup and
  /// reset forms accurately.
  final CanopyPasswordPolicy passwordPolicy;

  /// The Environment's branding, defaults filled in, so a consumer rendering
  /// its own sign-in screens and the organization admin portal show the same
  /// name, logo, and color as the hosted pages.
  final CanopyDirectAuthBranding branding;

  /// The questions a sign-up form asks, in order: `email` and `password`,
  /// `first_name` and `last_name` where the Environment asks them, and each
  /// field of the customer's own the person may see, with its type, whether it
  /// is required and its settings. A field kept to administrators
  /// (`person_can_see: false`) is left out. The list's built-in fields alone on
  /// a plan without hosted page customization. A field's `label`, `help_text`,
  /// `pattern_message` and choice labels here are the field's own wording; `GET
  /// /v1/identity/auth/config/text` returns them in a language under
  /// `signupFields.<key>.`.
  final List<CanopySignupField> signupFields;

  /// What to call the product in a sentence: `branding.product_name`, or the
  /// Application's name when none is set, as Canopy's emails do.
  final String productDisplayName;

  /// The languages this Environment offers its end users, as lower-case tags
  /// (`en`, `pt-br`), in the order the catalogue lists them. Always includes
  /// `default_language`. A form asks `GET /v1/identity/auth/config/text` for
  /// one of these.
  final List<String> languages;

  /// The language to show when the reader's own is not offered. Always one of
  /// `languages`.
  final String defaultLanguage;

  @override
  bool operator ==(Object other) =>
      other is CanopyDirectAuthConfig &&
      other.environmentId == environmentId &&
      other.passwordLoginEnabled == passwordLoginEnabled &&
      other.emailOtpLoginEnabled == emailOtpLoginEnabled &&
      other.passkeyLoginEnabled == passkeyLoginEnabled &&
      other.nativePasskeysAvailable == nativePasskeysAvailable &&
      other.ssoLoginEnabled == ssoLoginEnabled &&
      listEquals(other.socialProviders, socialProviders) &&
      other.allowSelfSignup == allowSelfSignup &&
      other.organizationsCreateOnSignup == organizationsCreateOnSignup &&
      other.organizationsMembershipRequired ==
          organizationsMembershipRequired &&
      other.requireCaptchaLogin == requireCaptchaLogin &&
      other.requireCaptchaSignup == requireCaptchaSignup &&
      other.authLinksBaseUrl == authLinksBaseUrl &&
      other.mfaTrustedDeviceDays == mfaTrustedDeviceDays &&
      other.passwordPolicy == passwordPolicy &&
      other.branding == branding &&
      listEquals(other.signupFields, signupFields) &&
      other.productDisplayName == productDisplayName &&
      listEquals(other.languages, languages) &&
      other.defaultLanguage == defaultLanguage;

  @override
  int get hashCode => Object.hashAll([
    environmentId,
    passwordLoginEnabled,
    emailOtpLoginEnabled,
    passkeyLoginEnabled,
    nativePasskeysAvailable,
    ssoLoginEnabled,
    Object.hashAll(socialProviders),
    allowSelfSignup,
    organizationsCreateOnSignup,
    organizationsMembershipRequired,
    requireCaptchaLogin,
    requireCaptchaSignup,
    authLinksBaseUrl,
    mfaTrustedDeviceDays,
    passwordPolicy,
    branding,
    Object.hashAll(signupFields),
    productDisplayName,
    Object.hashAll(languages),
    defaultLanguage,
  ]);
}

/// A social provider the Environment offers.
@immutable
class CanopySocialProvider {
  /// A value with these fields.
  const CanopySocialProvider({
    required this.slug,
    required this.kind,
    required this.displayName,
  });

  /// The provider's name in this Environment, which its sign-in route takes:
  /// the kind for a named provider, the developer's own name for a custom one.
  final String slug;

  /// The `kind` the API sends.
  final CanopySocialProviderKind kind;

  /// What the button says: the provider's own name for a named provider, the
  /// developer's choice for a custom one.
  final String displayName;

  @override
  bool operator ==(Object other) =>
      other is CanopySocialProvider &&
      other.slug == slug &&
      other.kind == kind &&
      other.displayName == displayName;

  @override
  int get hashCode => Object.hashAll([slug, kind, displayName]);
}

/// The password rules the Environment enforces.
@immutable
class CanopyPasswordPolicy {
  /// A value with these fields.
  const CanopyPasswordPolicy({
    required this.minLength,
    required this.maxLength,
    required this.requireUppercase,
    required this.requireLowercase,
    required this.requireNumbers,
    required this.requireSpecialChar,
    required this.breachCheck,
  });

  /// Minimum password length, in characters.
  final int minLength;

  /// Maximum password length, in characters.
  final int maxLength;

  /// Whether at least one uppercase letter is required.
  final bool requireUppercase;

  /// Whether at least one lowercase letter is required.
  final bool requireLowercase;

  /// Whether at least one digit is required.
  final bool requireNumbers;

  /// Whether at least one special character is required.
  final bool requireSpecialChar;

  /// Whether the password is checked against the HaveIBeenPwned breach corpus.
  /// The check is k-anonymous: only the first five characters of the password's
  /// SHA-1 leave the server. It fails open, if that service is unreachable the
  /// password is allowed, so read this as 'Canopy checks', not as a guarantee
  /// that every breached password is refused.
  final bool breachCheck;

  @override
  bool operator ==(Object other) =>
      other is CanopyPasswordPolicy &&
      other.minLength == minLength &&
      other.maxLength == maxLength &&
      other.requireUppercase == requireUppercase &&
      other.requireLowercase == requireLowercase &&
      other.requireNumbers == requireNumbers &&
      other.requireSpecialChar == requireSpecialChar &&
      other.breachCheck == breachCheck;

  @override
  int get hashCode => Object.hashAll([
    minLength,
    maxLength,
    requireUppercase,
    requireLowercase,
    requireNumbers,
    requireSpecialChar,
    breachCheck,
  ]);
}

/// The Environment's branding, defaults filled in.
@immutable
class CanopyDirectAuthBranding {
  /// A value with these fields.
  const CanopyDirectAuthBranding({
    this.productName,
    this.logoUrl,
    required this.logoKind,
    required this.hostedProductName,
    required this.hostedLogo,
    this.logoDarkUrl,
    this.faviconUrl,
    required this.colorScheme,
    required this.primaryColor,
    this.backgroundColor,
    this.textColor,
    this.surfaceColor,
    this.primaryDarkColor,
    this.backgroundDarkColor,
    this.textDarkColor,
    this.surfaceDarkColor,
    required this.layout,
    required this.backgroundStyle,
    this.gradientStartColor,
    this.gradientEndColor,
    this.gradientStartDarkColor,
    this.gradientEndDarkColor,
    this.backgroundImageUrl,
    this.backgroundImageDarkUrl,
    this.panelHeading,
    this.panelText,
    this.panelImageUrl,
    this.panelImageDarkUrl,
    required this.cornerRadius,
    required this.cardStyle,
    required this.cardShadow,
    this.headingFont,
    this.bodyFont,
    this.supportUrl,
    this.termsUrl,
    this.privacyUrl,
    this.noticeHtml,
    this.footerHtml,
    required this.attribution,
  });

  /// Null when the customer set none; surfaces then show no name.
  final String? productName;

  /// The `logo_url` the API sends.
  final String? logoUrl;

  /// `full`: the logo is shown alone. `icon`: it is shown at icon size with the
  /// product name beside it.
  final CanopyLogoKind logoKind;

  /// Whether the hosted pages show the product name above the heading: `show`
  /// or `hide`. Hidden there, the name still shows in the browser tab, the
  /// organization admin portal and the emails.
  final CanopyHostedProductName hostedProductName;

  /// Whether the hosted pages show the logo above the heading: `show` or
  /// `hide`. Hidden there, the logo still shows in the organization admin
  /// portal and the emails.
  final CanopyHostedLogo hostedLogo;

  /// The logo the dark look shows in place of `logo_url`, or null to show the
  /// same one.
  final String? logoDarkUrl;

  /// The `favicon_url` the API sends.
  final String? faviconUrl;

  /// Which look the hosted pages wear: `light`, `dark`, or `system` for
  /// whichever the visitor's device asks for; `light` when unset.
  final CanopyColorScheme colorScheme;

  /// Six-digit hex.
  final String primaryColor;

  /// Six-digit hex, or null for the neutral grey.
  final String? backgroundColor;

  /// Six-digit hex for text on the card, or null for the neutral ink.
  final String? textColor;

  /// Six-digit hex for the card, or null for white.
  final String? surfaceColor;

  /// Six-digit hex for buttons and links in the dark look, or null to derive it
  /// from `primary_color`.
  final String? primaryDarkColor;

  /// Six-digit hex for the page behind the card in the dark look, or null for
  /// the neutral near-black.
  final String? backgroundDarkColor;

  /// Six-digit hex for text on the card in the dark look, or null for the
  /// neutral light ink.
  final String? textDarkColor;

  /// Six-digit hex for the card in the dark look, or null for the neutral dark
  /// card.
  final String? surfaceDarkColor;

  /// How the pages are laid out: one centred `card`, or `split` with a panel
  /// beside it. `card` when unset.
  final CanopyBrandingLayout layout;

  /// What is painted behind the card in the `card` layout: the background
  /// `color`, a `gradient` or an `image`. `color` when unset.
  final CanopyBackgroundStyle backgroundStyle;

  /// Six-digit hex at the top of a gradient background, or null for the
  /// background color.
  final String? gradientStartColor;

  /// Six-digit hex at the bottom of a gradient background, or null for the
  /// background color.
  final String? gradientEndColor;

  /// The dark look's color at the top of the gradient, or null to darken the
  /// light look's.
  final String? gradientStartDarkColor;

  /// The dark look's color at the bottom of the gradient, or null to darken the
  /// light look's.
  final String? gradientEndDarkColor;

  /// The image behind the card, or null for none.
  final String? backgroundImageUrl;

  /// The image the dark look shows behind the card, or null to dim the same
  /// one.
  final String? backgroundImageDarkUrl;

  /// The heading on the split layout's panel, or null for none.
  final String? panelHeading;

  /// The text under the panel's heading, or null for none.
  final String? panelText;

  /// The image that fills the split layout's panel, or null to fill it from the
  /// primary color.
  final String? panelImageUrl;

  /// The image the dark look shows on the panel, or null to show the same one.
  final String? panelImageDarkUrl;

  /// How round the corners are; `medium` when unset.
  final CanopyCornerRadius cornerRadius;

  /// Whether the card has a border: `border` (a hairline) or `flat` (none);
  /// `border` when unset.
  final CanopyCardStyle cardStyle;

  /// The shadow under the card: `none`, `soft` or `strong`; `soft` when unset.
  final CanopyCardShadow cardShadow;

  /// The font headings are set in: a curated font's id (served at
  /// `/auth/static/fonts/<id>-400.woff2` and `-600.woff2`) or the https URL of
  /// a WOFF2 file. Null follows `body_font`.
  final String? headingFont;

  /// The font everything but headings is set in, likewise. Null is the system
  /// font.
  final String? bodyFont;

  /// The `support_url` the API sends.
  final String? supportUrl;

  /// The `terms_url` the API sends.
  final String? termsUrl;

  /// The `privacy_url` the API sends.
  final String? privacyUrl;

  /// The customer's notice shown above the sign-in card, already cleaned to the
  /// allow-listed markup the hosted pages show, or null for none. Insert it as
  /// markup.
  final String? noticeHtml;

  /// The customer's content shown under the sign-in card, before the support,
  /// terms and privacy links, already cleaned to the allow-listed markup the
  /// hosted pages show, or null for none. Insert it as markup.
  final String? footerHtml;

  /// Whether to keep the attribution mark. False only when the Account's plan
  /// removes it.
  final bool attribution;

  @override
  bool operator ==(Object other) =>
      other is CanopyDirectAuthBranding &&
      other.productName == productName &&
      other.logoUrl == logoUrl &&
      other.logoKind == logoKind &&
      other.hostedProductName == hostedProductName &&
      other.hostedLogo == hostedLogo &&
      other.logoDarkUrl == logoDarkUrl &&
      other.faviconUrl == faviconUrl &&
      other.colorScheme == colorScheme &&
      other.primaryColor == primaryColor &&
      other.backgroundColor == backgroundColor &&
      other.textColor == textColor &&
      other.surfaceColor == surfaceColor &&
      other.primaryDarkColor == primaryDarkColor &&
      other.backgroundDarkColor == backgroundDarkColor &&
      other.textDarkColor == textDarkColor &&
      other.surfaceDarkColor == surfaceDarkColor &&
      other.layout == layout &&
      other.backgroundStyle == backgroundStyle &&
      other.gradientStartColor == gradientStartColor &&
      other.gradientEndColor == gradientEndColor &&
      other.gradientStartDarkColor == gradientStartDarkColor &&
      other.gradientEndDarkColor == gradientEndDarkColor &&
      other.backgroundImageUrl == backgroundImageUrl &&
      other.backgroundImageDarkUrl == backgroundImageDarkUrl &&
      other.panelHeading == panelHeading &&
      other.panelText == panelText &&
      other.panelImageUrl == panelImageUrl &&
      other.panelImageDarkUrl == panelImageDarkUrl &&
      other.cornerRadius == cornerRadius &&
      other.cardStyle == cardStyle &&
      other.cardShadow == cardShadow &&
      other.headingFont == headingFont &&
      other.bodyFont == bodyFont &&
      other.supportUrl == supportUrl &&
      other.termsUrl == termsUrl &&
      other.privacyUrl == privacyUrl &&
      other.noticeHtml == noticeHtml &&
      other.footerHtml == footerHtml &&
      other.attribution == attribution;

  @override
  int get hashCode => Object.hashAll([
    productName,
    logoUrl,
    logoKind,
    hostedProductName,
    hostedLogo,
    logoDarkUrl,
    faviconUrl,
    colorScheme,
    primaryColor,
    backgroundColor,
    textColor,
    surfaceColor,
    primaryDarkColor,
    backgroundDarkColor,
    textDarkColor,
    surfaceDarkColor,
    layout,
    backgroundStyle,
    gradientStartColor,
    gradientEndColor,
    gradientStartDarkColor,
    gradientEndDarkColor,
    backgroundImageUrl,
    backgroundImageDarkUrl,
    panelHeading,
    panelText,
    panelImageUrl,
    panelImageDarkUrl,
    cornerRadius,
    cardStyle,
    cardShadow,
    headingFont,
    bodyFont,
    supportUrl,
    termsUrl,
    privacyUrl,
    noticeHtml,
    footerHtml,
    attribution,
  ]);
}

/// A question a sign-up form asks: a built-in field, or one of the
/// Environment's own.
@immutable
class CanopySignupField {
  /// A value with these fields.
  const CanopySignupField({
    required this.key,
    required this.type,
    required this.required,
    this.label,
    this.helpText,
    this.personCanSee,
    this.personCanEdit,
    this.choices,
    this.maxLength,
    this.min,
    this.max,
    this.pattern,
    this.patternMessage,
  });

  /// The field's key: `first_name`, `last_name`, `email` or `password` for a
  /// built-in field, and the key it was created with for a field of the
  /// customer's own.
  final String key;

  /// What the field is. `built_in` for a built-in field.
  final CanopySignupFieldType type;

  /// Whether the person must answer.
  final bool required;

  /// What the person reads above the field.
  final String? label;

  /// A line under the field, or null for none.
  final String? helpText;

  /// Whether the person is asked the field and sees their answer. False keeps
  /// it to administrators.
  final bool? personCanSee;

  /// Whether the person may change their answer after sign-up. An administrator
  /// always can.
  final bool? personCanEdit;

  /// A dropdown's choices, in the order shown; null on every other type.
  final List<CanopySignupFieldChoice>? choices;

  /// The longest answer a text field takes, in characters, or null for the
  /// type's own limit.
  final int? maxLength;

  /// The lowest a number field takes, or null for no lower bound.
  final double? min;

  /// The highest a number field takes, or null for no upper bound.
  final double? max;

  /// A regular expression a short text answer must match in full, or null for
  /// none.
  final String? pattern;

  /// What the person is told when their answer does not match `pattern`, or
  /// null for a general message.
  final String? patternMessage;

  @override
  bool operator ==(Object other) =>
      other is CanopySignupField &&
      other.key == key &&
      other.type == type &&
      other.required == required &&
      other.label == label &&
      other.helpText == helpText &&
      other.personCanSee == personCanSee &&
      other.personCanEdit == personCanEdit &&
      listEquals(other.choices, choices) &&
      other.maxLength == maxLength &&
      other.min == min &&
      other.max == max &&
      other.pattern == pattern &&
      other.patternMessage == patternMessage;

  @override
  int get hashCode => Object.hashAll([
    key,
    type,
    required,
    label,
    helpText,
    personCanSee,
    personCanEdit,
    choices == null ? null : Object.hashAll(choices!),
    maxLength,
    min,
    max,
    pattern,
    patternMessage,
  ]);
}

/// One choice of a dropdown sign-up field.
@immutable
class CanopySignupFieldChoice {
  /// A value with these fields.
  const CanopySignupFieldChoice({required this.value, required this.label});

  /// What is stored as a person's answer.
  final String value;

  /// What the person reads.
  final String label;

  @override
  bool operator ==(Object other) =>
      other is CanopySignupFieldChoice &&
      other.value == value &&
      other.label == label;

  @override
  int get hashCode => Object.hashAll([value, label]);
}

/// The words of an embedded form in one language, as
/// `CanopyDirectClient.getText` reads them.
@immutable
class CanopyDirectAuthText {
  /// A value with these fields.
  const CanopyDirectAuthText({
    required this.language,
    required this.direction,
    required this.texts,
    required this.refusals,
  });

  /// The language the text is in: the one asked for when the Environment offers
  /// it, else the Environment's default language.
  final String language;

  /// Which way the language runs, for the form's `dir`: `rtl` for Arabic and
  /// Hebrew, `ltr` for the rest.
  final CanopyTextDirection direction;

  /// Each text of the form's screens, by the key the hosted pages read it
  /// under, with the customer's own wording laid over it where the plan carries
  /// hosted page customization. The `sign-in` form: the sign-in, sign-up,
  /// password, emailed code, passkey, second-factor challenge, factor
  /// enrollment and recovery codes, email verification, forgotten and reset
  /// password, and invitation screens, and the form's own screen that takes an
  /// emailed verification code under `authHosted.formVerify.*`. The `account`
  /// form: the security overview, account changes, adding and removing a factor
  /// and regenerating recovery codes, and the form's own screen that confirms a
  /// new email address with an emailed code under
  /// `authHosted.formEmailChange.*`. Placeholders such as `{{email}}` are left
  /// in for the form to fill.
  final Map<String, String> texts;

  /// The sentence to show for each refusal a sign-in can carry, by its error
  /// `code`: the `code` of an API refusal, and the `error` a social sign-in's
  /// return URL carries. A code not listed reads
  /// `texts["authHosted.common.genericError"]`.
  final Map<String, String> refusals;

  @override
  bool operator ==(Object other) =>
      other is CanopyDirectAuthText &&
      other.language == language &&
      other.direction == direction &&
      mapEquals(other.texts, texts) &&
      mapEquals(other.refusals, refusals);

  @override
  int get hashCode => Object.hashAll([
    language,
    direction,
    Object.hashAllUnordered(
      texts.entries.map((entry) => Object.hash(entry.key, entry.value)),
    ),
    Object.hashAllUnordered(
      refusals.entries.map((entry) => Object.hash(entry.key, entry.value)),
    ),
  ]);
}

/// The embedded form's look as values (colors, fonts, sizes, the logo), as
/// `CanopyDirectClient.getTheme` reads it.
@immutable
class CanopyDirectAuthTheme {
  /// A value with these fields.
  const CanopyDirectAuthTheme({
    required this.colorScheme,
    required this.light,
    required this.dark,
    required this.radius,
    required this.card,
    required this.fonts,
    this.brand,
    required this.metrics,
  });

  /// Which look the form wears: `light`, `dark`, or `system` to follow the
  /// device's appearance.
  final CanopyColorScheme colorScheme;

  /// The light look's colors, answered whichever look the form wears.
  final CanopyDirectAuthThemeColors light;

  /// The dark look's colors, answered whichever look the form wears.
  final CanopyDirectAuthThemeColors dark;

  /// The `radius` the API sends.
  final CanopyDirectAuthThemeRadius radius;

  /// The `card` the API sends.
  final CanopyDirectAuthThemeCard card;

  /// The `fonts` the API sends.
  final CanopyDirectAuthThemeFonts fonts;

  /// The logo and product name above the heading, or null when neither is
  /// shown.
  final CanopyDirectAuthThemeBrand? brand;

  /// The hosted pages' fixed measures, the same for every Environment: sizes
  /// and spacing in CSS px (one point on iOS, one dp on Android, one logical
  /// pixel in Flutter), letter spacing in em, weights and line heights as
  /// numbers.
  final CanopyDirectAuthThemeMetrics metrics;

  @override
  bool operator ==(Object other) =>
      other is CanopyDirectAuthTheme &&
      other.colorScheme == colorScheme &&
      other.light == light &&
      other.dark == dark &&
      other.radius == radius &&
      other.card == card &&
      other.fonts == fonts &&
      other.brand == brand &&
      other.metrics == metrics;

  @override
  int get hashCode => Object.hashAll([
    colorScheme,
    light,
    dark,
    radius,
    card,
    fonts,
    brand,
    metrics,
  ]);
}

/// The form's colors in one color scheme.
@immutable
class CanopyDirectAuthThemeColors {
  /// A value with these fields.
  const CanopyDirectAuthThemeColors({
    required this.background,
    required this.footer,
    required this.surface,
    required this.surface2,
    required this.surface3,
    required this.fieldBackground,
    required this.text,
    required this.textSecondary,
    required this.textMuted,
    required this.line,
    required this.fieldBorder,
    required this.button,
    required this.buttonText,
    required this.buttonHover,
    required this.link,
    required this.focus,
    required this.tint,
    required this.tintStrong,
    required this.error,
    required this.dangerButton,
    required this.dangerButtonText,
    required this.status,
  });

  /// The page behind the card, which the footer's color is worked out against.
  /// A form on a web page does not paint it: the page around the form is the
  /// customer's.
  final String background;

  /// The support, terms and privacy links and the attribution mark under the
  /// card.
  final String footer;

  /// The card.
  final String surface;

  /// A panel on the card: the recovery codes, the tab bar, the setup key's box.
  final String surface2;

  /// A faint panel on the card.
  final String surface3;

  /// A field's fill.
  final String fieldBackground;

  /// Text on the card, the labels and the typed text.
  final String text;

  /// Strong secondary text.
  final String textSecondary;

  /// Muted text: subtitles, hints and details.
  final String textMuted;

  /// Hairlines between rows, the divider, and the card's border.
  final String line;

  /// A field's border, and a secondary button's.
  final String fieldBorder;

  /// The primary button's fill.
  final String button;

  /// The primary button's label.
  final String buttonText;

  /// The primary button's fill while it is pressed (on a web page, under the
  /// pointer).
  final String buttonHover;

  /// Links, selected states, a checked box, and the icons in tiles.
  final String link;

  /// A focused field's border and ring.
  final String focus;

  /// Selected and pressed rows, and icon tiles.
  final String tint;

  /// The halo around a focused field, and the edge of a tinted tile.
  final String tintStrong;

  /// A field's refusal and its border.
  final String error;

  /// A destructive button's fill.
  final String dangerButton;

  /// A destructive button's label.
  final String dangerButtonText;

  /// Red, green and amber, each with the tint, line and ink of a message drawn
  /// in it.
  final CanopyDirectAuthThemeStatuses status;

  @override
  bool operator ==(Object other) =>
      other is CanopyDirectAuthThemeColors &&
      other.background == background &&
      other.footer == footer &&
      other.surface == surface &&
      other.surface2 == surface2 &&
      other.surface3 == surface3 &&
      other.fieldBackground == fieldBackground &&
      other.text == text &&
      other.textSecondary == textSecondary &&
      other.textMuted == textMuted &&
      other.line == line &&
      other.fieldBorder == fieldBorder &&
      other.button == button &&
      other.buttonText == buttonText &&
      other.buttonHover == buttonHover &&
      other.link == link &&
      other.focus == focus &&
      other.tint == tint &&
      other.tintStrong == tintStrong &&
      other.error == error &&
      other.dangerButton == dangerButton &&
      other.dangerButtonText == dangerButtonText &&
      other.status == status;

  @override
  int get hashCode => Object.hashAll([
    background,
    footer,
    surface,
    surface2,
    surface3,
    fieldBackground,
    text,
    textSecondary,
    textMuted,
    line,
    fieldBorder,
    button,
    buttonText,
    buttonHover,
    link,
    focus,
    tint,
    tintStrong,
    error,
    dangerButton,
    dangerButtonText,
    status,
  ]);
}

/// The colors of the form's status notes.
@immutable
class CanopyDirectAuthThemeStatuses {
  /// A value with these fields.
  const CanopyDirectAuthThemeStatuses({
    required this.red,
    required this.green,
    required this.amber,
  });

  /// Errors and refusals.
  final CanopyDirectAuthThemeStatus red;

  /// Success.
  final CanopyDirectAuthThemeStatus green;

  /// Warnings.
  final CanopyDirectAuthThemeStatus amber;

  @override
  bool operator ==(Object other) =>
      other is CanopyDirectAuthThemeStatuses &&
      other.red == red &&
      other.green == green &&
      other.amber == amber;

  @override
  int get hashCode => Object.hashAll([red, green, amber]);
}

/// The colors of one status.
@immutable
class CanopyDirectAuthThemeStatus {
  /// A value with these fields.
  const CanopyDirectAuthThemeStatus({
    required this.accent,
    required this.tint,
    required this.line,
    required this.ink,
  });

  /// Its icons and text drawn on the card.
  final String accent;

  /// The fill of a message in it.
  final String tint;

  /// The border of that message.
  final String line;

  /// The text of that message.
  final String ink;

  @override
  bool operator ==(Object other) =>
      other is CanopyDirectAuthThemeStatus &&
      other.accent == accent &&
      other.tint == tint &&
      other.line == line &&
      other.ink == ink;

  @override
  int get hashCode => Object.hashAll([accent, tint, line, ink]);
}

/// The form's corner radii.
@immutable
class CanopyDirectAuthThemeRadius {
  /// A value with these fields.
  const CanopyDirectAuthThemeRadius({
    required this.card,
    required this.mark,
    required this.panel,
    required this.icon,
    required this.control,
  });

  /// The card.
  final double card;

  /// The icon tile above an outcome's heading.
  final double mark;

  /// Panels on the card: method rows, the recovery codes, the tab bar, the QR
  /// code.
  final double panel;

  /// An icon logo and the icon tiles in method rows.
  final double icon;

  /// Fields, buttons, messages, tabs and the setup key's box.
  final double control;

  @override
  bool operator ==(Object other) =>
      other is CanopyDirectAuthThemeRadius &&
      other.card == card &&
      other.mark == mark &&
      other.panel == panel &&
      other.icon == icon &&
      other.control == control;

  @override
  int get hashCode => Object.hashAll([card, mark, panel, icon, control]);
}

/// How the form's card is drawn.
@immutable
class CanopyDirectAuthThemeCard {
  /// A value with these fields.
  const CanopyDirectAuthThemeCard({
    required this.bordered,
    required this.borderWidth,
    required this.shadow,
  });

  /// Whether the card's border is drawn, in the look's `line` color. A card
  /// with none keeps the clear edge's width, so it keeps its size.
  final bool bordered;

  /// The border's width, in px, drawn or clear.
  final double borderWidth;

  /// The card's shadow, its layers from the top; no layers for none.
  final List<CanopyDirectAuthThemeShadowLayer> shadow;

  @override
  bool operator ==(Object other) =>
      other is CanopyDirectAuthThemeCard &&
      other.bordered == bordered &&
      other.borderWidth == borderWidth &&
      listEquals(other.shadow, shadow);

  @override
  int get hashCode =>
      Object.hashAll([bordered, borderWidth, Object.hashAll(shadow)]);
}

/// One layer of a shadow.
@immutable
class CanopyDirectAuthThemeShadowLayer {
  /// A value with these fields.
  const CanopyDirectAuthThemeShadowLayer({
    required this.x,
    required this.y,
    required this.blur,
    required this.spread,
    required this.color,
    required this.opacity,
  });

  /// Horizontal offset, in px.
  final double x;

  /// Vertical offset, in px.
  final double y;

  /// Blur, in px, as CSS draws it: about twice the radius SwiftUI and Compose
  /// take.
  final double blur;

  /// Spread, in px: how far the shadow grows (or, negative, shrinks) before it
  /// blurs.
  final double spread;

  /// Six-digit hex.
  final String color;

  /// From 0 to 1.
  final double opacity;

  @override
  bool operator ==(Object other) =>
      other is CanopyDirectAuthThemeShadowLayer &&
      other.x == x &&
      other.y == y &&
      other.blur == blur &&
      other.spread == spread &&
      other.color == color &&
      other.opacity == opacity;

  @override
  int get hashCode => Object.hashAll([x, y, blur, spread, color, opacity]);
}

/// The form's fonts.
@immutable
class CanopyDirectAuthThemeFonts {
  /// A value with these fields.
  const CanopyDirectAuthThemeFonts({this.body, this.heading});

  /// The font everything but headings is set in, or null for the system font:
  /// no font is set, or a font file is set by URL, which names no family a
  /// phone can match.
  final CanopyDirectAuthThemeFont? body;

  /// The font headings, the product name and a split layout's heading are set
  /// in: the body's where none of its own is set, and null for the system font.
  final CanopyDirectAuthThemeFont? heading;

  @override
  bool operator ==(Object other) =>
      other is CanopyDirectAuthThemeFonts &&
      other.body == body &&
      other.heading == heading;

  @override
  int get hashCode => Object.hashAll([body, heading]);
}

/// A font the form is set in.
@immutable
class CanopyDirectAuthThemeFont {
  /// A value with these fields.
  const CanopyDirectAuthThemeFont({required this.family, required this.kind});

  /// The family's name, as people know it.
  final String family;

  /// Which system font stands in where the app has no such family.
  final CanopyFontKind kind;

  @override
  bool operator ==(Object other) =>
      other is CanopyDirectAuthThemeFont &&
      other.family == family &&
      other.kind == kind;

  @override
  int get hashCode => Object.hashAll([family, kind]);
}

/// The brand above the form's heading.
@immutable
class CanopyDirectAuthThemeBrand {
  /// A value with these fields.
  const CanopyDirectAuthThemeBrand({this.logo, this.name});

  /// The logo, or null when none is shown.
  final CanopyDirectAuthThemeLogo? logo;

  /// The product name drawn beside an icon logo, or alone as a wordmark when
  /// there is no logo, in the heading font; null when none is drawn (a full
  /// logo carries it).
  final String? name;

  @override
  bool operator ==(Object other) =>
      other is CanopyDirectAuthThemeBrand &&
      other.logo == logo &&
      other.name == name;

  @override
  int get hashCode => Object.hashAll([logo, name]);
}

/// The logo above the form's heading.
@immutable
class CanopyDirectAuthThemeLogo {
  /// A value with these fields.
  const CanopyDirectAuthThemeLogo({
    required this.kind,
    required this.url,
    required this.darkUrl,
    required this.alt,
  });

  /// `full`: a logo carrying the product name, drawn alone, at most
  /// `metrics.brand.logo_max_height` tall and `logo_max_width` wide. `icon`: a
  /// square mark drawn at `metrics.brand.icon_size` with the `icon` radius, the
  /// name beside it.
  final CanopyLogoKind kind;

  /// The light look's logo, an https address.
  final String url;

  /// The dark look's logo: its own where the Environment set one, the light
  /// look's otherwise.
  final String darkUrl;

  /// Its accessibility label: the product name, or empty where the name is
  /// drawn beside it.
  final String alt;

  @override
  bool operator ==(Object other) =>
      other is CanopyDirectAuthThemeLogo &&
      other.kind == kind &&
      other.url == url &&
      other.darkUrl == darkUrl &&
      other.alt == alt;

  @override
  int get hashCode => Object.hashAll([kind, url, darkUrl, alt]);
}

/// The form's sizes and spacing, part by part.
@immutable
class CanopyDirectAuthThemeMetrics {
  /// A value with these fields.
  const CanopyDirectAuthThemeMetrics({
    required this.text,
    required this.card,
    required this.brand,
    required this.heading,
    required this.spacing,
    required this.fields,
    required this.buttons,
    required this.links,
    required this.alerts,
    required this.checkbox,
    required this.methodRows,
    required this.codes,
    required this.qr,
    required this.tabs,
    required this.footer,
    required this.compact,
  });

  /// The `text` the API sends.
  final CanopyDirectAuthThemeTextMetrics text;

  /// The `card` the API sends.
  final CanopyDirectAuthThemeCardMetrics card;

  /// The `brand` the API sends.
  final CanopyDirectAuthThemeBrandMetrics brand;

  /// The `heading` the API sends.
  final CanopyDirectAuthThemeHeadingMetrics heading;

  /// The `spacing` the API sends.
  final CanopyDirectAuthThemeSpacingMetrics spacing;

  /// The `fields` the API sends.
  final CanopyDirectAuthThemeFieldsMetrics fields;

  /// The `buttons` the API sends.
  final CanopyDirectAuthThemeButtonsMetrics buttons;

  /// The `links` the API sends.
  final CanopyDirectAuthThemeLinksMetrics links;

  /// The `alerts` the API sends.
  final CanopyDirectAuthThemeAlertsMetrics alerts;

  /// The `checkbox` the API sends.
  final CanopyDirectAuthThemeCheckboxMetrics checkbox;

  /// The `method_rows` the API sends.
  final CanopyDirectAuthThemeMethodRowsMetrics methodRows;

  /// The `codes` the API sends.
  final CanopyDirectAuthThemeCodesMetrics codes;

  /// The `qr` the API sends.
  final CanopyDirectAuthThemeQrMetrics qr;

  /// The `tabs` the API sends.
  final CanopyDirectAuthThemeTabsMetrics tabs;

  /// The `footer` the API sends.
  final CanopyDirectAuthThemeFooterMetrics footer;

  /// The `compact` the API sends.
  final CanopyDirectAuthThemeCompactMetrics compact;

  @override
  bool operator ==(Object other) =>
      other is CanopyDirectAuthThemeMetrics &&
      other.text == text &&
      other.card == card &&
      other.brand == brand &&
      other.heading == heading &&
      other.spacing == spacing &&
      other.fields == fields &&
      other.buttons == buttons &&
      other.links == links &&
      other.alerts == alerts &&
      other.checkbox == checkbox &&
      other.methodRows == methodRows &&
      other.codes == codes &&
      other.qr == qr &&
      other.tabs == tabs &&
      other.footer == footer &&
      other.compact == compact;

  @override
  int get hashCode => Object.hashAll([
    text,
    card,
    brand,
    heading,
    spacing,
    fields,
    buttons,
    links,
    alerts,
    checkbox,
    methodRows,
    codes,
    qr,
    tabs,
    footer,
    compact,
  ]);
}

/// The sizes of the form's body text.
@immutable
class CanopyDirectAuthThemeTextMetrics {
  /// A value with these fields.
  const CanopyDirectAuthThemeTextMetrics({
    required this.fontSize,
    required this.lineHeight,
  });

  /// Body text size.
  final double fontSize;

  /// Body line height, as a multiple of the size.
  final double lineHeight;

  @override
  bool operator ==(Object other) =>
      other is CanopyDirectAuthThemeTextMetrics &&
      other.fontSize == fontSize &&
      other.lineHeight == lineHeight;

  @override
  int get hashCode => Object.hashAll([fontSize, lineHeight]);
}

/// The sizes of the form's card and the page around it.
@immutable
class CanopyDirectAuthThemeCardMetrics {
  /// A value with these fields.
  const CanopyDirectAuthThemeCardMetrics({
    required this.paddingTop,
    required this.paddingInline,
    required this.paddingBottom,
    required this.maxWidth,
    required this.wideMaxWidth,
    required this.columnGap,
    required this.pagePaddingBlock,
    required this.pagePaddingInline,
  });

  /// Space inside the card above its content.
  final double paddingTop;

  /// Space inside the card at each side.
  final double paddingInline;

  /// Space inside the card below its content.
  final double paddingBottom;

  /// The widest the column, and so the card, is drawn.
  final double maxWidth;

  /// The widest a list screen's wider card is drawn.
  final double wideMaxWidth;

  /// Space between the card and what stands above and under it in its column.
  final double columnGap;

  /// Space above and below the column.
  final double pagePaddingBlock;

  /// Space at each side of the column.
  final double pagePaddingInline;

  @override
  bool operator ==(Object other) =>
      other is CanopyDirectAuthThemeCardMetrics &&
      other.paddingTop == paddingTop &&
      other.paddingInline == paddingInline &&
      other.paddingBottom == paddingBottom &&
      other.maxWidth == maxWidth &&
      other.wideMaxWidth == wideMaxWidth &&
      other.columnGap == columnGap &&
      other.pagePaddingBlock == pagePaddingBlock &&
      other.pagePaddingInline == pagePaddingInline;

  @override
  int get hashCode => Object.hashAll([
    paddingTop,
    paddingInline,
    paddingBottom,
    maxWidth,
    wideMaxWidth,
    columnGap,
    pagePaddingBlock,
    pagePaddingInline,
  ]);
}

/// The sizes of the brand above the form's heading.
@immutable
class CanopyDirectAuthThemeBrandMetrics {
  /// A value with these fields.
  const CanopyDirectAuthThemeBrandMetrics({
    required this.marginBottom,
    required this.logoMaxHeight,
    required this.logoMaxWidth,
    required this.iconSize,
    required this.iconGap,
    required this.wordmarkFontSize,
    required this.wordmarkFontWeight,
    required this.wordmarkLetterSpacing,
  });

  /// Space under the mark.
  final double marginBottom;

  /// The tallest a full logo is drawn.
  final double logoMaxHeight;

  /// The widest a full logo is drawn.
  final double logoMaxWidth;

  /// The width and height of an icon logo.
  final double iconSize;

  /// Space between an icon logo and the name beside it.
  final double iconGap;

  /// The product name's size, set in the heading font.
  final double wordmarkFontSize;

  /// The product name's weight.
  final int wordmarkFontWeight;

  /// The product name's letter spacing, in em.
  final double wordmarkLetterSpacing;

  @override
  bool operator ==(Object other) =>
      other is CanopyDirectAuthThemeBrandMetrics &&
      other.marginBottom == marginBottom &&
      other.logoMaxHeight == logoMaxHeight &&
      other.logoMaxWidth == logoMaxWidth &&
      other.iconSize == iconSize &&
      other.iconGap == iconGap &&
      other.wordmarkFontSize == wordmarkFontSize &&
      other.wordmarkFontWeight == wordmarkFontWeight &&
      other.wordmarkLetterSpacing == wordmarkLetterSpacing;

  @override
  int get hashCode => Object.hashAll([
    marginBottom,
    logoMaxHeight,
    logoMaxWidth,
    iconSize,
    iconGap,
    wordmarkFontSize,
    wordmarkFontWeight,
    wordmarkLetterSpacing,
  ]);
}

/// The sizes of the form's heading.
@immutable
class CanopyDirectAuthThemeHeadingMetrics {
  /// A value with these fields.
  const CanopyDirectAuthThemeHeadingMetrics({
    required this.fontSize,
    required this.fontWeight,
    required this.lineHeight,
    required this.letterSpacing,
    required this.subtitleGap,
    required this.markSize,
    required this.markIconSize,
    required this.markGap,
    required this.contextFontSize,
    required this.contextGap,
  });

  /// Heading size, set in the heading font.
  final double fontSize;

  /// Heading weight.
  final int fontWeight;

  /// Heading line height, as a multiple of the size.
  final double lineHeight;

  /// Heading letter spacing, in em.
  final double letterSpacing;

  /// Space between the heading and the muted line under it.
  final double subtitleGap;

  /// The width and height of the icon tile above an outcome's heading.
  final double markSize;

  /// The icon's size in that tile.
  final double markIconSize;

  /// Space under that tile.
  final double markGap;

  /// The size of the pill above a heading, such as an invitation's.
  final double contextFontSize;

  /// Space under that pill.
  final double contextGap;

  @override
  bool operator ==(Object other) =>
      other is CanopyDirectAuthThemeHeadingMetrics &&
      other.fontSize == fontSize &&
      other.fontWeight == fontWeight &&
      other.lineHeight == lineHeight &&
      other.letterSpacing == letterSpacing &&
      other.subtitleGap == subtitleGap &&
      other.markSize == markSize &&
      other.markIconSize == markIconSize &&
      other.markGap == markGap &&
      other.contextFontSize == contextFontSize &&
      other.contextGap == contextGap;

  @override
  int get hashCode => Object.hashAll([
    fontSize,
    fontWeight,
    lineHeight,
    letterSpacing,
    subtitleGap,
    markSize,
    markIconSize,
    markGap,
    contextFontSize,
    contextGap,
  ]);
}

/// The space between the form's parts.
@immutable
class CanopyDirectAuthThemeSpacingMetrics {
  /// A value with these fields.
  const CanopyDirectAuthThemeSpacingMetrics({
    required this.bodyGap,
    required this.fieldGap,
    required this.alertGap,
    required this.alertBodyGap,
  });

  /// Space between the heading and the screen's form.
  final double bodyGap;

  /// Space between one field, button or block of the form and the next.
  final double fieldGap;

  /// Space between the heading and a message above the form.
  final double alertGap;

  /// Space between that message and the form.
  final double alertBodyGap;

  @override
  bool operator ==(Object other) =>
      other is CanopyDirectAuthThemeSpacingMetrics &&
      other.bodyGap == bodyGap &&
      other.fieldGap == fieldGap &&
      other.alertGap == alertGap &&
      other.alertBodyGap == alertBodyGap;

  @override
  int get hashCode =>
      Object.hashAll([bodyGap, fieldGap, alertGap, alertBodyGap]);
}

/// The sizes of the form's fields.
@immutable
class CanopyDirectAuthThemeFieldsMetrics {
  /// A value with these fields.
  const CanopyDirectAuthThemeFieldsMetrics({
    required this.labelFontSize,
    required this.labelFontWeight,
    required this.labelGap,
    required this.height,
    required this.borderWidth,
    required this.paddingBlock,
    required this.paddingInline,
    required this.fontSize,
    required this.codeLetterSpacing,
    required this.focusRingWidth,
    required this.focusHaloWidth,
    required this.hintFontSize,
    required this.hintGap,
    required this.errorFontSize,
    required this.errorFontWeight,
    required this.errorGap,
    required this.errorIconSize,
    required this.pairGap,
    required this.pairColumns,
  });

  /// Label size.
  final double labelFontSize;

  /// Label weight.
  final int labelFontWeight;

  /// Space between the label and the box.
  final double labelGap;

  /// The box's height.
  final double height;

  /// The box's border width.
  final double borderWidth;

  /// Space above and below the text in the box.
  final double paddingBlock;

  /// Space at each side of the text in the box.
  final double paddingInline;

  /// The typed text's size.
  final double fontSize;

  /// Letter spacing of a code typed into a code field, in em, set in the system
  /// monospace font.
  final double codeLetterSpacing;

  /// The ring drawn in the focus color around a focused box, outside its
  /// border.
  final double focusRingWidth;

  /// The halo drawn in the stronger tint around that ring.
  final double focusHaloWidth;

  /// A hint's size, in the muted text color.
  final double hintFontSize;

  /// Space above a hint.
  final double hintGap;

  /// A field's refusal size, in the error color.
  final double errorFontSize;

  /// A field's refusal weight.
  final int errorFontWeight;

  /// Space above a field's refusal.
  final double errorGap;

  /// The icon beside a field's refusal.
  final double errorIconSize;

  /// Space between two fields drawn side by side, such as first and last name.
  final double pairGap;

  /// How many columns fields drawn side by side take.
  final int pairColumns;

  @override
  bool operator ==(Object other) =>
      other is CanopyDirectAuthThemeFieldsMetrics &&
      other.labelFontSize == labelFontSize &&
      other.labelFontWeight == labelFontWeight &&
      other.labelGap == labelGap &&
      other.height == height &&
      other.borderWidth == borderWidth &&
      other.paddingBlock == paddingBlock &&
      other.paddingInline == paddingInline &&
      other.fontSize == fontSize &&
      other.codeLetterSpacing == codeLetterSpacing &&
      other.focusRingWidth == focusRingWidth &&
      other.focusHaloWidth == focusHaloWidth &&
      other.hintFontSize == hintFontSize &&
      other.hintGap == hintGap &&
      other.errorFontSize == errorFontSize &&
      other.errorFontWeight == errorFontWeight &&
      other.errorGap == errorGap &&
      other.errorIconSize == errorIconSize &&
      other.pairGap == pairGap &&
      other.pairColumns == pairColumns;

  @override
  int get hashCode => Object.hashAll([
    labelFontSize,
    labelFontWeight,
    labelGap,
    height,
    borderWidth,
    paddingBlock,
    paddingInline,
    fontSize,
    codeLetterSpacing,
    focusRingWidth,
    focusHaloWidth,
    hintFontSize,
    hintGap,
    errorFontSize,
    errorFontWeight,
    errorGap,
    errorIconSize,
    pairGap,
    pairColumns,
  ]);
}

/// The sizes of the form's buttons.
@immutable
class CanopyDirectAuthThemeButtonsMetrics {
  /// A value with these fields.
  const CanopyDirectAuthThemeButtonsMetrics({
    required this.height,
    required this.paddingBlock,
    required this.paddingInline,
    required this.fontSize,
    required this.fontWeight,
    required this.gap,
    required this.iconSize,
    required this.borderWidth,
    required this.smallHeight,
    required this.smallPaddingBlock,
    required this.smallPaddingInline,
    required this.smallFontSize,
    required this.socialGap,
    required this.socialIconSize,
    required this.socialIconGap,
    required this.actionsGap,
  });

  /// A button's height.
  final double height;

  /// Space above and below a button's label.
  final double paddingBlock;

  /// Space at each side of a button's label.
  final double paddingInline;

  /// A button's label size.
  final double fontSize;

  /// A button's label weight.
  final int fontWeight;

  /// Space between a button's icon and its label.
  final double gap;

  /// A button's icon.
  final double iconSize;

  /// A button's border width: the secondary button's border is drawn in the
  /// field border color.
  final double borderWidth;

  /// A small button's height.
  final double smallHeight;

  /// Space above and below a small button's label.
  final double smallPaddingBlock;

  /// Space at each side of a small button's label.
  final double smallPaddingInline;

  /// A small button's label size.
  final double smallFontSize;

  /// Space between one social sign-in button and the next.
  final double socialGap;

  /// A social sign-in button's mark.
  final double socialIconSize;

  /// Space between that mark and the label.
  final double socialIconGap;

  /// Space between buttons drawn side by side.
  final double actionsGap;

  @override
  bool operator ==(Object other) =>
      other is CanopyDirectAuthThemeButtonsMetrics &&
      other.height == height &&
      other.paddingBlock == paddingBlock &&
      other.paddingInline == paddingInline &&
      other.fontSize == fontSize &&
      other.fontWeight == fontWeight &&
      other.gap == gap &&
      other.iconSize == iconSize &&
      other.borderWidth == borderWidth &&
      other.smallHeight == smallHeight &&
      other.smallPaddingBlock == smallPaddingBlock &&
      other.smallPaddingInline == smallPaddingInline &&
      other.smallFontSize == smallFontSize &&
      other.socialGap == socialGap &&
      other.socialIconSize == socialIconSize &&
      other.socialIconGap == socialIconGap &&
      other.actionsGap == actionsGap;

  @override
  int get hashCode => Object.hashAll([
    height,
    paddingBlock,
    paddingInline,
    fontSize,
    fontWeight,
    gap,
    iconSize,
    borderWidth,
    smallHeight,
    smallPaddingBlock,
    smallPaddingInline,
    smallFontSize,
    socialGap,
    socialIconSize,
    socialIconGap,
    actionsGap,
  ]);
}

/// The sizes of the form's links.
@immutable
class CanopyDirectAuthThemeLinksMetrics {
  /// A value with these fields.
  const CanopyDirectAuthThemeLinksMetrics({
    required this.fontSize,
    required this.fontWeight,
    required this.gap,
    required this.underlineOffset,
    required this.underlineThickness,
    required this.dividerFontSize,
    required this.dividerGap,
  });

  /// The size of a screen's links under its form.
  final double fontSize;

  /// A link's weight.
  final int fontWeight;

  /// Space between one of those links and the next.
  final double gap;

  /// How far under the text a link's underline is drawn.
  final double underlineOffset;

  /// A link's underline thickness.
  final double underlineThickness;

  /// The size of the word in a divider such as "or".
  final double dividerFontSize;

  /// Space between that word and the lines at each side.
  final double dividerGap;

  @override
  bool operator ==(Object other) =>
      other is CanopyDirectAuthThemeLinksMetrics &&
      other.fontSize == fontSize &&
      other.fontWeight == fontWeight &&
      other.gap == gap &&
      other.underlineOffset == underlineOffset &&
      other.underlineThickness == underlineThickness &&
      other.dividerFontSize == dividerFontSize &&
      other.dividerGap == dividerGap;

  @override
  int get hashCode => Object.hashAll([
    fontSize,
    fontWeight,
    gap,
    underlineOffset,
    underlineThickness,
    dividerFontSize,
    dividerGap,
  ]);
}

/// The sizes of the form's messages.
@immutable
class CanopyDirectAuthThemeAlertsMetrics {
  /// A value with these fields.
  const CanopyDirectAuthThemeAlertsMetrics({
    required this.paddingBlock,
    required this.paddingInline,
    required this.fontSize,
    required this.lineHeight,
    required this.gap,
    required this.iconSize,
    required this.titleFontWeight,
  });

  /// Space above and below the message's text.
  final double paddingBlock;

  /// Space at each side of the message's text.
  final double paddingInline;

  /// The message's size.
  final double fontSize;

  /// The message's line height, as a multiple of the size.
  final double lineHeight;

  /// Space between the message's icon and its text.
  final double gap;

  /// The message's icon.
  final double iconSize;

  /// A titled message's title weight.
  final int titleFontWeight;

  @override
  bool operator ==(Object other) =>
      other is CanopyDirectAuthThemeAlertsMetrics &&
      other.paddingBlock == paddingBlock &&
      other.paddingInline == paddingInline &&
      other.fontSize == fontSize &&
      other.lineHeight == lineHeight &&
      other.gap == gap &&
      other.iconSize == iconSize &&
      other.titleFontWeight == titleFontWeight;

  @override
  int get hashCode => Object.hashAll([
    paddingBlock,
    paddingInline,
    fontSize,
    lineHeight,
    gap,
    iconSize,
    titleFontWeight,
  ]);
}

/// The sizes of the form's checkboxes.
@immutable
class CanopyDirectAuthThemeCheckboxMetrics {
  /// A value with these fields.
  const CanopyDirectAuthThemeCheckboxMetrics({
    required this.size,
    required this.gap,
    required this.fontSize,
  });

  /// The box's width and height, in the link color when checked.
  final double size;

  /// Space between the box and its label.
  final double gap;

  /// The label's size.
  final double fontSize;

  @override
  bool operator ==(Object other) =>
      other is CanopyDirectAuthThemeCheckboxMetrics &&
      other.size == size &&
      other.gap == gap &&
      other.fontSize == fontSize;

  @override
  int get hashCode => Object.hashAll([size, gap, fontSize]);
}

/// The sizes of the rows that offer a way in or a second factor.
@immutable
class CanopyDirectAuthThemeMethodRowsMetrics {
  /// A value with these fields.
  const CanopyDirectAuthThemeMethodRowsMetrics({
    required this.gap,
    required this.minHeight,
    required this.paddingBlock,
    required this.paddingInline,
    required this.contentGap,
    required this.iconSize,
    required this.iconGlyphSize,
    required this.titleFontSize,
    required this.titleFontWeight,
    required this.detailFontSize,
  });

  /// Space between one row and the next.
  final double gap;

  /// A row's least height.
  final double minHeight;

  /// Space above and below a row's content.
  final double paddingBlock;

  /// Space at each side of a row's content.
  final double paddingInline;

  /// Space between a row's icon tile and its text.
  final double contentGap;

  /// The icon tile's width and height.
  final double iconSize;

  /// The icon's size in that tile.
  final double iconGlyphSize;

  /// A row's title size.
  final double titleFontSize;

  /// A row's title weight.
  final int titleFontWeight;

  /// A row's detail size, in the muted text color.
  final double detailFontSize;

  @override
  bool operator ==(Object other) =>
      other is CanopyDirectAuthThemeMethodRowsMetrics &&
      other.gap == gap &&
      other.minHeight == minHeight &&
      other.paddingBlock == paddingBlock &&
      other.paddingInline == paddingInline &&
      other.contentGap == contentGap &&
      other.iconSize == iconSize &&
      other.iconGlyphSize == iconGlyphSize &&
      other.titleFontSize == titleFontSize &&
      other.titleFontWeight == titleFontWeight &&
      other.detailFontSize == detailFontSize;

  @override
  int get hashCode => Object.hashAll([
    gap,
    minHeight,
    paddingBlock,
    paddingInline,
    contentGap,
    iconSize,
    iconGlyphSize,
    titleFontSize,
    titleFontWeight,
    detailFontSize,
  ]);
}

/// The sizes of a list of recovery codes.
@immutable
class CanopyDirectAuthThemeCodesMetrics {
  /// A value with these fields.
  const CanopyDirectAuthThemeCodesMetrics({
    required this.columns,
    required this.fontSize,
    required this.rowGap,
    required this.columnGap,
    required this.paddingBlock,
    required this.paddingInline,
    required this.keyFontSize,
    required this.keyLetterSpacing,
    required this.keyPaddingBlock,
    required this.keyPaddingInline,
  });

  /// How many columns the recovery codes are listed in.
  final int columns;

  /// A recovery code's size, set in the system monospace font.
  final double fontSize;

  /// Space between rows of codes.
  final double rowGap;

  /// Space between columns of codes.
  final double columnGap;

  /// Space above and below the codes in their panel.
  final double paddingBlock;

  /// Space at each side of the codes in their panel.
  final double paddingInline;

  /// The setup key's size, set in the system monospace font.
  final double keyFontSize;

  /// The setup key's letter spacing, in em.
  final double keyLetterSpacing;

  /// Space above and below the setup key in its box.
  final double keyPaddingBlock;

  /// Space at each side of the setup key in its box.
  final double keyPaddingInline;

  @override
  bool operator ==(Object other) =>
      other is CanopyDirectAuthThemeCodesMetrics &&
      other.columns == columns &&
      other.fontSize == fontSize &&
      other.rowGap == rowGap &&
      other.columnGap == columnGap &&
      other.paddingBlock == paddingBlock &&
      other.paddingInline == paddingInline &&
      other.keyFontSize == keyFontSize &&
      other.keyLetterSpacing == keyLetterSpacing &&
      other.keyPaddingBlock == keyPaddingBlock &&
      other.keyPaddingInline == keyPaddingInline;

  @override
  int get hashCode => Object.hashAll([
    columns,
    fontSize,
    rowGap,
    columnGap,
    paddingBlock,
    paddingInline,
    keyFontSize,
    keyLetterSpacing,
    keyPaddingBlock,
    keyPaddingInline,
  ]);
}

/// The sizes of an authenticator app's QR code.
@immutable
class CanopyDirectAuthThemeQrMetrics {
  /// A value with these fields.
  const CanopyDirectAuthThemeQrMetrics({
    required this.background,
    required this.size,
    required this.gap,
  });

  /// The ground the code is drawn on, on any card, as six-digit hex: a scanner
  /// needs it light.
  final String background;

  /// The code's width and height, drawn on a white ground on any card, with a
  /// border in the line color.
  final double size;

  /// Space between the code and what follows it.
  final double gap;

  @override
  bool operator ==(Object other) =>
      other is CanopyDirectAuthThemeQrMetrics &&
      other.background == background &&
      other.size == size &&
      other.gap == gap;

  @override
  int get hashCode => Object.hashAll([background, size, gap]);
}

/// The sizes of the form's tab bar.
@immutable
class CanopyDirectAuthThemeTabsMetrics {
  /// A value with these fields.
  const CanopyDirectAuthThemeTabsMetrics({
    required this.marginTop,
    required this.padding,
    required this.gap,
    required this.minHeight,
    required this.fontSize,
    required this.fontWeight,
  });

  /// Space between the heading and the tabs.
  final double marginTop;

  /// Space inside the tab bar, around its tabs; the bar is filled with the
  /// panel color.
  final double padding;

  /// Space between one tab and the next.
  final double gap;

  /// A tab's height.
  final double minHeight;

  /// A tab's label size.
  final double fontSize;

  /// A tab's label weight.
  final int fontWeight;

  @override
  bool operator ==(Object other) =>
      other is CanopyDirectAuthThemeTabsMetrics &&
      other.marginTop == marginTop &&
      other.padding == padding &&
      other.gap == gap &&
      other.minHeight == minHeight &&
      other.fontSize == fontSize &&
      other.fontWeight == fontWeight;

  @override
  int get hashCode => Object.hashAll([
    marginTop,
    padding,
    gap,
    minHeight,
    fontSize,
    fontWeight,
  ]);
}

/// The sizes of the links under the card.
@immutable
class CanopyDirectAuthThemeFooterMetrics {
  /// A value with these fields.
  const CanopyDirectAuthThemeFooterMetrics({
    required this.fontSize,
    required this.rowGap,
    required this.columnGap,
    required this.attributionSize,
  });

  /// The links' size, in the footer color.
  final double fontSize;

  /// Space between rows of links.
  final double rowGap;

  /// Space between one link and the next.
  final double columnGap;

  /// The attribution mark's size.
  final double attributionSize;

  @override
  bool operator ==(Object other) =>
      other is CanopyDirectAuthThemeFooterMetrics &&
      other.fontSize == fontSize &&
      other.rowGap == rowGap &&
      other.columnGap == columnGap &&
      other.attributionSize == attributionSize;

  @override
  int get hashCode =>
      Object.hashAll([fontSize, rowGap, columnGap, attributionSize]);
}

/// The sizes that replace the others on a narrow screen.
@immutable
class CanopyDirectAuthThemeCompactMetrics {
  /// A value with these fields.
  const CanopyDirectAuthThemeCompactMetrics({
    required this.breakpoint,
    required this.cardShadow,
    required this.pagePaddingBottom,
    required this.columnGap,
    required this.cardRadius,
    required this.cardBorderWidth,
    required this.cardBorderBottomWidth,
    required this.cardPaddingTop,
    required this.cardPaddingInline,
    required this.cardPaddingBottom,
    required this.headingFontSize,
    required this.fieldPairColumns,
    required this.codesColumns,
    required this.codesFontSize,
    required this.codesLetterSpacing,
    required this.codesPadding,
  });

  /// The narrowest screen, in px, the card is drawn at its full size on. Below
  /// it, the values here replace the ones they name.
  final int breakpoint;

  /// The card's shadow: no layers.
  final List<CanopyDirectAuthThemeShadowLayer> cardShadow;

  /// Space under the column.
  final double pagePaddingBottom;

  /// Space between the card and what stands above and under it.
  final double columnGap;

  /// The card's corner radius.
  final double cardRadius;

  /// The card's border on its top and sides.
  final double cardBorderWidth;

  /// The card's border on its bottom edge, in the line color.
  final double cardBorderBottomWidth;

  /// Space inside the card above its content.
  final double cardPaddingTop;

  /// Space inside the card at each side.
  final double cardPaddingInline;

  /// Space inside the card below its content.
  final double cardPaddingBottom;

  /// Heading size.
  final double headingFontSize;

  /// How many columns fields drawn side by side take: one, so they stack.
  final int fieldPairColumns;

  /// How many columns the recovery codes are listed in.
  final int codesColumns;

  /// A recovery code's size.
  final double codesFontSize;

  /// A recovery code's letter spacing, in em.
  final double codesLetterSpacing;

  /// Space around the codes in their panel.
  final double codesPadding;

  @override
  bool operator ==(Object other) =>
      other is CanopyDirectAuthThemeCompactMetrics &&
      other.breakpoint == breakpoint &&
      listEquals(other.cardShadow, cardShadow) &&
      other.pagePaddingBottom == pagePaddingBottom &&
      other.columnGap == columnGap &&
      other.cardRadius == cardRadius &&
      other.cardBorderWidth == cardBorderWidth &&
      other.cardBorderBottomWidth == cardBorderBottomWidth &&
      other.cardPaddingTop == cardPaddingTop &&
      other.cardPaddingInline == cardPaddingInline &&
      other.cardPaddingBottom == cardPaddingBottom &&
      other.headingFontSize == headingFontSize &&
      other.fieldPairColumns == fieldPairColumns &&
      other.codesColumns == codesColumns &&
      other.codesFontSize == codesFontSize &&
      other.codesLetterSpacing == codesLetterSpacing &&
      other.codesPadding == codesPadding;

  @override
  int get hashCode => Object.hashAll([
    breakpoint,
    Object.hashAll(cardShadow),
    pagePaddingBottom,
    columnGap,
    cardRadius,
    cardBorderWidth,
    cardBorderBottomWidth,
    cardPaddingTop,
    cardPaddingInline,
    cardPaddingBottom,
    headingFontSize,
    fieldPairColumns,
    codesColumns,
    codesFontSize,
    codesLetterSpacing,
    codesPadding,
  ]);
}

/// What a verification link would do if it were followed now, as
/// `CanopyDirectClient.checkEmailVerificationLink` reads it.
@immutable
class CanopyEmailVerificationLink {
  /// A value with these fields.
  const CanopyEmailVerificationLink({required this.state});

  /// `valid`: the link verifies its address when spent. `verified`: the address
  /// is already verified, by this link or another way. `invalid`: no link was
  /// issued with this token. `expired`: the link is past its 24 hours; `POST
  /// verify-email/resend-link` mails a new one. `replaced`: a newer
  /// verification email replaced it; the newest link works, or `POST
  /// verify-email/resend-link` mails a new one.
  final CanopyEmailVerificationLinkState state;

  @override
  bool operator ==(Object other) =>
      other is CanopyEmailVerificationLink && other.state == state;

  @override
  int get hashCode => Object.hashAll([state]);
}

/// What a password reset link would do if it were followed now, as
/// `CanopyDirectClient.checkPasswordResetLink` reads it.
@immutable
class CanopyPasswordResetLink {
  /// A value with these fields.
  const CanopyPasswordResetLink({required this.state});

  /// `valid`: the link sets a new password when spent. `invalid`: no link was
  /// issued with this token. `expired`: the link is past its hour. `used`: a
  /// completed reset spent it. `replaced`: a newer reset email replaced it.
  /// Every state but `valid` means asking for a new reset email.
  final CanopyPasswordResetLinkState state;

  @override
  bool operator ==(Object other) =>
      other is CanopyPasswordResetLink && other.state == state;

  @override
  int get hashCode => Object.hashAll([state]);
}

/// An invitation, as `CanopyDirectClient.getInvitation` reads it: what it
/// grants, and how it may be accepted.
@immutable
class CanopyInvitationInfo {
  /// A value with these fields.
  const CanopyInvitationInfo({
    required this.email,
    required this.intent,
    this.organizationName,
    this.nodeName,
    this.roleName,
    this.effectiveFrom,
    this.effectiveTo,
    this.inviterName,
    required this.proofMethods,
    required this.firstName,
    required this.lastName,
    required this.appName,
    this.inviterEmail,
    this.ssoAvailable,
    this.existingLogin,
    required this.requiresSso,
    this.signupFields,
    this.signedInAsInvitee,
  });

  /// The `email` the API sends.
  final String email;

  /// What this invite does, and which form to render. `activate` creates a
  /// net-new identity: collect first name, last name, and a new password.
  /// `add_to_app` adds an existing identity to this Environment: collect the
  /// existing password (checked, never changed), or accept with the invitee's
  /// bearer token. `grant` asks someone already in this Environment to join
  /// another organization: accepting is their consent, proven by password or by
  /// the bearer token, as `proof_methods` allows. `password_reset` rotates the
  /// password on an existing identity: collect only the new password.
  final CanopyInvitationIntent intent;

  /// The organization the invitation joins, or null.
  final String? organizationName;

  /// The office or team beneath the organization the role is held at; null at
  /// the organization itself.
  final String? nodeName;

  /// The role the invitation grants; null for a membership with no role.
  final String? roleName;

  /// When the role starts to count.
  final String? effectiveFrom;

  /// When the role stops counting.
  final String? effectiveTo;

  /// The sender's name: the organization's administrator, or the platform user
  /// who sent it.
  final String? inviterName;

  /// How the invitee may prove they control the invited identity: `password`
  /// (the existing one, sent as `password`) and `session` (the invitee's
  /// identity access token, sent as `Authorization: Bearer`). Empty for
  /// `password_reset`. Password is left out when the identity has none, has a
  /// second factor enrolled, or joins an organization that does not allow
  /// password sign-in.
  final List<CanopyInvitationProofMethod> proofMethods;

  /// The `first_name` the API sends.
  final String firstName;

  /// The `last_name` the API sends.
  final String lastName;

  /// Display name of the App the recipient is being invited to. Used by the SPA
  /// to render welcome copy without a separate lookup.
  final String appName;

  /// Email of the admin who issued the invite. Optional in the response, null
  /// when the inviter has been deleted.
  final String? inviterEmail;

  /// Admin invites only: true when the invite's Account has an active admin SSO
  /// connection covering the invitee's email domain. The SPA then accepts the
  /// invite password-less and sends the admin to SSO sign-in.
  final bool? ssoAvailable;

  /// Admin invites only: true when the invited email already has a Canopy
  /// login. Accepting then adds the Account to that login and keeps its
  /// password; the SPA asks for no new one.
  final bool? existingLogin;

  /// True when `password` is left out of `proof_methods` because the
  /// organization the invitation joins requires single sign-on: the accept page
  /// then says the organization signs its members in with single sign-on,
  /// rather than only asking for a sign-in. False otherwise, and always false
  /// for `password_reset`.
  final bool requiresSso;

  /// What accepting asks of a new person (`intent: activate`), in order, as
  /// `GET /v1/identity/auth/config` lists a sign-up's fields: `first_name` and
  /// `last_name` where the invitation's Environment asks them, and each field
  /// of the customer's own the person may see, answered in `profile` on accept.
  /// An invitation into no Environment asks both names. Null for every other
  /// intent, which asks none.
  final List<CanopySignupField>? signupFields;

  /// Present only when the request carries a valid identity access token in
  /// `Authorization: Bearer`: true when that token is the invitee's own, so
  /// accepting needs no password, and false when it is someone else's. Compared
  /// by identity, as the hosted accept page compares its signed-in identity
  /// with the invitee, and never names either identity. Absent with no token or
  /// one that does not verify.
  final bool? signedInAsInvitee;

  @override
  bool operator ==(Object other) =>
      other is CanopyInvitationInfo &&
      other.email == email &&
      other.intent == intent &&
      other.organizationName == organizationName &&
      other.nodeName == nodeName &&
      other.roleName == roleName &&
      other.effectiveFrom == effectiveFrom &&
      other.effectiveTo == effectiveTo &&
      other.inviterName == inviterName &&
      listEquals(other.proofMethods, proofMethods) &&
      other.firstName == firstName &&
      other.lastName == lastName &&
      other.appName == appName &&
      other.inviterEmail == inviterEmail &&
      other.ssoAvailable == ssoAvailable &&
      other.existingLogin == existingLogin &&
      other.requiresSso == requiresSso &&
      listEquals(other.signupFields, signupFields) &&
      other.signedInAsInvitee == signedInAsInvitee;

  @override
  int get hashCode => Object.hashAll([
    email,
    intent,
    organizationName,
    nodeName,
    roleName,
    effectiveFrom,
    effectiveTo,
    inviterName,
    Object.hashAll(proofMethods),
    firstName,
    lastName,
    appName,
    inviterEmail,
    ssoAvailable,
    existingLogin,
    requiresSso,
    signupFields == null ? null : Object.hashAll(signupFields!),
    signedInAsInvitee,
  ]);
}

/// What accepting an invitation did, as `CanopyDirectClient.acceptInvitation`
/// answers.
@immutable
class CanopyAcceptedInvitation {
  /// A value with these fields.
  const CanopyAcceptedInvitation({
    required this.intent,
    this.appName,
    this.organizationName,
    this.nodeName,
    this.roleName,
    this.effectiveFrom,
    required this.alreadyMember,
  });

  /// The invitation's intent. `password_reset` answers with the new-password
  /// success; `grant` adds that the person's other organizations are unchanged.
  final CanopyInvitationIntent intent;

  /// The Application the invitation joined. Null for an Account invitation into
  /// no Environment: the identity now exists in the Account's directory with
  /// nowhere to sign in yet, which the success says instead of offering a
  /// sign-in.
  final String? appName;

  /// The organization the person joined; null for an invitation into no
  /// organization, which answers with the plain success.
  final String? organizationName;

  /// The office or team beneath the organization the role is held at; null at
  /// the organization itself.
  final String? nodeName;

  /// The role the person now holds; null for a membership with no role.
  final String? roleName;

  /// When the role starts to count. A time still ahead means the access starts
  /// later, and the success says from when; a time already past, or null, says
  /// nothing about a start.
  final String? effectiveFrom;

  /// True when the person was already a member of the organization: the success
  /// then says so rather than that they joined.
  final bool alreadyMember;

  @override
  bool operator ==(Object other) =>
      other is CanopyAcceptedInvitation &&
      other.intent == intent &&
      other.appName == appName &&
      other.organizationName == organizationName &&
      other.nodeName == nodeName &&
      other.roleName == roleName &&
      other.effectiveFrom == effectiveFrom &&
      other.alreadyMember == alreadyMember;

  @override
  int get hashCode => Object.hashAll([
    intent,
    appName,
    organizationName,
    nodeName,
    roleName,
    effectiveFrom,
    alreadyMember,
  ]);
}

/// Whether an address signs in through an organization's identity provider, as
/// `CanopyDirectClient.resolveSso` reads it.
@immutable
class CanopySsoRoute {
  /// A value with these fields.
  const CanopySsoRoute({
    required this.ssoAvailable,
    this.connectionId,
    this.type,
    this.allowedMethods,
  });

  /// Whether SSO is available for this email.
  final bool ssoAvailable;

  /// The SSO connection id, when available.
  final String? connectionId;

  /// Connection protocol: saml | oidc.
  final String? type;

  /// The sign-in methods this email may use, so a sign-in page shows only what
  /// will work: the Environment's methods, narrowed by the organization the
  /// email's domain routes to (`sso` alone while it requires SSO), and without
  /// `sso` when no connection routes the email. Absent only when the
  /// publishable key is unknown. Each is `password`, `email_otp`, `passkey`,
  /// `sso`, a social provider (`google`, `github`, `microsoft`, `apple`), or
  /// `oidc:<slug>` for a custom OpenID Connect provider.
  final List<String>? allowedMethods;

  @override
  bool operator ==(Object other) =>
      other is CanopySsoRoute &&
      other.ssoAvailable == ssoAvailable &&
      other.connectionId == connectionId &&
      other.type == type &&
      listEquals(other.allowedMethods, allowedMethods);

  @override
  int get hashCode => Object.hashAll([
    ssoAvailable,
    connectionId,
    type,
    allowedMethods == null ? null : Object.hashAll(allowedMethods!),
  ]);
}

/// A social account linked to the signed-in person.
@immutable
class CanopyLinkedAccount {
  /// A value with these fields.
  const CanopyLinkedAccount({
    required this.id,
    required this.label,
    this.slug,
    this.kind,
    this.email,
    required this.linkedAt,
    this.lastUsedAt,
  });

  /// The link's ID, which `DELETE social-links/:id` takes.
  final String id;

  /// The provider's name as the sign-in page shows it, or, when the provider
  /// has been removed, the host the account signed in at.
  final String label;

  /// The slug of the provider it signs in through, or null when the provider
  /// has been removed.
  final String? slug;

  /// The provider's kind, `oidc` for a custom OpenID Connect provider, or null
  /// when the provider has been removed.
  final CanopySocialProviderKind? kind;

  /// The email the provider reported when the account was linked. It need not
  /// match the identity's.
  final String? email;

  /// The `linked_at` the API sends.
  final String linkedAt;

  /// The last time the identity signed in with this account.
  final String? lastUsedAt;

  @override
  bool operator ==(Object other) =>
      other is CanopyLinkedAccount &&
      other.id == id &&
      other.label == label &&
      other.slug == slug &&
      other.kind == kind &&
      other.email == email &&
      other.linkedAt == linkedAt &&
      other.lastUsedAt == lastUsedAt;

  @override
  int get hashCode =>
      Object.hashAll([id, label, slug, kind, email, linkedAt, lastUsedAt]);
}

/// A person signing in, or signed in, through the Direct API.
@immutable
class CanopyDirectIdentity {
  /// A value with these fields.
  const CanopyDirectIdentity({
    required this.id,
    required this.email,
    required this.firstName,
    required this.lastName,
  });

  /// The `id` the API sends.
  final String id;

  /// The `email` the API sends.
  final String email;

  /// The `first_name` the API sends.
  final String firstName;

  /// The `last_name` the API sends.
  final String lastName;

  @override
  bool operator ==(Object other) =>
      other is CanopyDirectIdentity &&
      other.id == id &&
      other.email == email &&
      other.firstName == firstName &&
      other.lastName == lastName;

  @override
  int get hashCode => Object.hashAll([id, email, firstName, lastName]);
}

/// An authenticator app's secret, for enrolling one.
@immutable
class CanopyMfaEnrollmentTotp {
  /// A value with these fields.
  const CanopyMfaEnrollmentTotp({
    required this.otpauthUri,
    required this.manualEntryKey,
  });

  /// otpauth:// URI for the authenticator app (render as a QR code).
  final String otpauthUri;

  /// Base32 secret for manual authenticator entry.
  final String manualEntryKey;

  @override
  bool operator ==(Object other) =>
      other is CanopyMfaEnrollmentTotp &&
      other.otpauthUri == otpauthUri &&
      other.manualEntryKey == manualEntryKey;

  @override
  int get hashCode => Object.hashAll([otpauthUri, manualEntryKey]);
}

/// A sign-up field a refusal names, and why it was refused.
@immutable
class CanopySignupFieldProblem {
  /// A value with these fields.
  const CanopySignupFieldProblem({
    required this.key,
    required this.code,
    this.maxLength,
    this.min,
    this.max,
    required this.message,
  });

  /// The refused field: `first_name`, `last_name`, or the key of a field of the
  /// Environment's own.
  final String key;

  /// What is wrong: `required` (left out or empty), `not_asked` (a field the
  /// person is not asked), `not_editable` (a field the person may not change),
  /// `not_text`, `not_a_number`, `not_a_boolean`, `not_a_choice`, `too_long`
  /// (with `max_length`), `too_low` (with `min`), `too_high` (with `max`),
  /// `not_one_line` or `pattern`.
  final CanopySignupFieldProblemCode code;

  /// The longest answer the field takes, in characters. Present with `too_long`
  /// only.
  final int? maxLength;

  /// The lowest number the field takes. Present with `too_low` only.
  final double? min;

  /// The highest number the field takes. Present with `too_high` only.
  final double? max;

  /// Canopy's own English sentence for the problem, for a log rather than a
  /// person.
  final String message;

  @override
  bool operator ==(Object other) =>
      other is CanopySignupFieldProblem &&
      other.key == key &&
      other.code == code &&
      other.maxLength == maxLength &&
      other.min == min &&
      other.max == max &&
      other.message == message;

  @override
  int get hashCode => Object.hashAll([key, code, maxLength, min, max, message]);
}

// Conversions from the channel's messages, used by the client.

T? _mapNullable<S extends Object, T>(S? value, T Function(S) convert) =>
    value == null ? null : convert(value);

/// The `CanopyDirectAuthConfig` a message describes.
CanopyDirectAuthConfig directAuthConfigOf(DirectAuthConfigMessage message) =>
    CanopyDirectAuthConfig(
      environmentId: message.environmentId,
      passwordLoginEnabled: message.passwordLoginEnabled,
      emailOtpLoginEnabled: message.emailOtpLoginEnabled,
      passkeyLoginEnabled: message.passkeyLoginEnabled,
      nativePasskeysAvailable: message.nativePasskeysAvailable,
      ssoLoginEnabled: message.ssoLoginEnabled,
      socialProviders: [
        for (final item in message.socialProviders) socialProviderOf(item),
      ],
      allowSelfSignup: message.allowSelfSignup,
      organizationsCreateOnSignup: message.organizationsCreateOnSignup,
      organizationsMembershipRequired: message.organizationsMembershipRequired,
      requireCaptchaLogin: message.requireCaptchaLogin,
      requireCaptchaSignup: message.requireCaptchaSignup,
      authLinksBaseUrl: message.authLinksBaseUrl,
      mfaTrustedDeviceDays: message.mfaTrustedDeviceDays,
      passwordPolicy: passwordPolicyOf(message.passwordPolicy),
      branding: directAuthBrandingOf(message.branding),
      signupFields: [
        for (final item in message.signupFields) signupFieldOf(item),
      ],
      productDisplayName: message.productDisplayName,
      languages: message.languages,
      defaultLanguage: message.defaultLanguage,
    );

/// The `CanopySocialProvider` a message describes.
CanopySocialProvider socialProviderOf(SocialProviderMessage message) =>
    CanopySocialProvider(
      slug: message.slug,
      kind: CanopySocialProviderKind(message.kind),
      displayName: message.displayName,
    );

/// The `CanopyPasswordPolicy` a message describes.
CanopyPasswordPolicy passwordPolicyOf(PasswordPolicyMessage message) =>
    CanopyPasswordPolicy(
      minLength: message.minLength,
      maxLength: message.maxLength,
      requireUppercase: message.requireUppercase,
      requireLowercase: message.requireLowercase,
      requireNumbers: message.requireNumbers,
      requireSpecialChar: message.requireSpecialChar,
      breachCheck: message.breachCheck,
    );

/// The `CanopyDirectAuthBranding` a message describes.
CanopyDirectAuthBranding directAuthBrandingOf(
  DirectAuthBrandingMessage message,
) => CanopyDirectAuthBranding(
  productName: message.productName,
  logoUrl: message.logoUrl,
  logoKind: CanopyLogoKind(message.logoKind),
  hostedProductName: CanopyHostedProductName(message.hostedProductName),
  hostedLogo: CanopyHostedLogo(message.hostedLogo),
  logoDarkUrl: message.logoDarkUrl,
  faviconUrl: message.faviconUrl,
  colorScheme: CanopyColorScheme(message.colorScheme),
  primaryColor: message.primaryColor,
  backgroundColor: message.backgroundColor,
  textColor: message.textColor,
  surfaceColor: message.surfaceColor,
  primaryDarkColor: message.primaryDarkColor,
  backgroundDarkColor: message.backgroundDarkColor,
  textDarkColor: message.textDarkColor,
  surfaceDarkColor: message.surfaceDarkColor,
  layout: CanopyBrandingLayout(message.layout),
  backgroundStyle: CanopyBackgroundStyle(message.backgroundStyle),
  gradientStartColor: message.gradientStartColor,
  gradientEndColor: message.gradientEndColor,
  gradientStartDarkColor: message.gradientStartDarkColor,
  gradientEndDarkColor: message.gradientEndDarkColor,
  backgroundImageUrl: message.backgroundImageUrl,
  backgroundImageDarkUrl: message.backgroundImageDarkUrl,
  panelHeading: message.panelHeading,
  panelText: message.panelText,
  panelImageUrl: message.panelImageUrl,
  panelImageDarkUrl: message.panelImageDarkUrl,
  cornerRadius: CanopyCornerRadius(message.cornerRadius),
  cardStyle: CanopyCardStyle(message.cardStyle),
  cardShadow: CanopyCardShadow(message.cardShadow),
  headingFont: message.headingFont,
  bodyFont: message.bodyFont,
  supportUrl: message.supportUrl,
  termsUrl: message.termsUrl,
  privacyUrl: message.privacyUrl,
  noticeHtml: message.noticeHtml,
  footerHtml: message.footerHtml,
  attribution: message.attribution,
);

/// The `CanopySignupField` a message describes.
CanopySignupField signupFieldOf(SignupFieldMessage message) =>
    CanopySignupField(
      key: message.key,
      type: CanopySignupFieldType(message.type),
      required: message.required,
      label: message.label,
      helpText: message.helpText,
      personCanSee: message.personCanSee,
      personCanEdit: message.personCanEdit,
      choices: _mapNullable(
        message.choices,
        (items) => [for (final item in items) signupFieldChoiceOf(item)],
      ),
      maxLength: message.maxLength,
      min: message.min,
      max: message.max,
      pattern: message.pattern,
      patternMessage: message.patternMessage,
    );

/// The `CanopySignupFieldChoice` a message describes.
CanopySignupFieldChoice signupFieldChoiceOf(SignupFieldChoiceMessage message) =>
    CanopySignupFieldChoice(value: message.value, label: message.label);

/// The `CanopyDirectAuthText` a message describes.
CanopyDirectAuthText directAuthTextOf(DirectAuthTextMessage message) =>
    CanopyDirectAuthText(
      language: message.language,
      direction: CanopyTextDirection(message.direction),
      texts: message.texts,
      refusals: message.refusals,
    );

/// The `CanopyDirectAuthTheme` a message describes.
CanopyDirectAuthTheme directAuthThemeOf(DirectAuthThemeMessage message) =>
    CanopyDirectAuthTheme(
      colorScheme: CanopyColorScheme(message.colorScheme),
      light: directAuthThemeColorsOf(message.light),
      dark: directAuthThemeColorsOf(message.dark),
      radius: directAuthThemeRadiusOf(message.radius),
      card: directAuthThemeCardOf(message.card),
      fonts: directAuthThemeFontsOf(message.fonts),
      brand: _mapNullable(message.brand, directAuthThemeBrandOf),
      metrics: directAuthThemeMetricsOf(message.metrics),
    );

/// The `CanopyDirectAuthThemeColors` a message describes.
CanopyDirectAuthThemeColors directAuthThemeColorsOf(
  DirectAuthThemeColorsMessage message,
) => CanopyDirectAuthThemeColors(
  background: message.background,
  footer: message.footer,
  surface: message.surface,
  surface2: message.surface2,
  surface3: message.surface3,
  fieldBackground: message.fieldBackground,
  text: message.text,
  textSecondary: message.textSecondary,
  textMuted: message.textMuted,
  line: message.line,
  fieldBorder: message.fieldBorder,
  button: message.button,
  buttonText: message.buttonText,
  buttonHover: message.buttonHover,
  link: message.link,
  focus: message.focus,
  tint: message.tint,
  tintStrong: message.tintStrong,
  error: message.error,
  dangerButton: message.dangerButton,
  dangerButtonText: message.dangerButtonText,
  status: directAuthThemeStatusesOf(message.status),
);

/// The `CanopyDirectAuthThemeStatuses` a message describes.
CanopyDirectAuthThemeStatuses directAuthThemeStatusesOf(
  DirectAuthThemeStatusesMessage message,
) => CanopyDirectAuthThemeStatuses(
  red: directAuthThemeStatusOf(message.red),
  green: directAuthThemeStatusOf(message.green),
  amber: directAuthThemeStatusOf(message.amber),
);

/// The `CanopyDirectAuthThemeStatus` a message describes.
CanopyDirectAuthThemeStatus directAuthThemeStatusOf(
  DirectAuthThemeStatusMessage message,
) => CanopyDirectAuthThemeStatus(
  accent: message.accent,
  tint: message.tint,
  line: message.line,
  ink: message.ink,
);

/// The `CanopyDirectAuthThemeRadius` a message describes.
CanopyDirectAuthThemeRadius directAuthThemeRadiusOf(
  DirectAuthThemeRadiusMessage message,
) => CanopyDirectAuthThemeRadius(
  card: message.card,
  mark: message.mark,
  panel: message.panel,
  icon: message.icon,
  control: message.control,
);

/// The `CanopyDirectAuthThemeCard` a message describes.
CanopyDirectAuthThemeCard directAuthThemeCardOf(
  DirectAuthThemeCardMessage message,
) => CanopyDirectAuthThemeCard(
  bordered: message.bordered,
  borderWidth: message.borderWidth,
  shadow: [
    for (final item in message.shadow) directAuthThemeShadowLayerOf(item),
  ],
);

/// The `CanopyDirectAuthThemeShadowLayer` a message describes.
CanopyDirectAuthThemeShadowLayer directAuthThemeShadowLayerOf(
  DirectAuthThemeShadowLayerMessage message,
) => CanopyDirectAuthThemeShadowLayer(
  x: message.x,
  y: message.y,
  blur: message.blur,
  spread: message.spread,
  color: message.color,
  opacity: message.opacity,
);

/// The `CanopyDirectAuthThemeFonts` a message describes.
CanopyDirectAuthThemeFonts directAuthThemeFontsOf(
  DirectAuthThemeFontsMessage message,
) => CanopyDirectAuthThemeFonts(
  body: _mapNullable(message.body, directAuthThemeFontOf),
  heading: _mapNullable(message.heading, directAuthThemeFontOf),
);

/// The `CanopyDirectAuthThemeFont` a message describes.
CanopyDirectAuthThemeFont directAuthThemeFontOf(
  DirectAuthThemeFontMessage message,
) => CanopyDirectAuthThemeFont(
  family: message.family,
  kind: CanopyFontKind(message.kind),
);

/// The `CanopyDirectAuthThemeBrand` a message describes.
CanopyDirectAuthThemeBrand directAuthThemeBrandOf(
  DirectAuthThemeBrandMessage message,
) => CanopyDirectAuthThemeBrand(
  logo: _mapNullable(message.logo, directAuthThemeLogoOf),
  name: message.name,
);

/// The `CanopyDirectAuthThemeLogo` a message describes.
CanopyDirectAuthThemeLogo directAuthThemeLogoOf(
  DirectAuthThemeLogoMessage message,
) => CanopyDirectAuthThemeLogo(
  kind: CanopyLogoKind(message.kind),
  url: message.url,
  darkUrl: message.darkUrl,
  alt: message.alt,
);

/// The `CanopyDirectAuthThemeMetrics` a message describes.
CanopyDirectAuthThemeMetrics directAuthThemeMetricsOf(
  DirectAuthThemeMetricsMessage message,
) => CanopyDirectAuthThemeMetrics(
  text: directAuthThemeTextMetricsOf(message.text),
  card: directAuthThemeCardMetricsOf(message.card),
  brand: directAuthThemeBrandMetricsOf(message.brand),
  heading: directAuthThemeHeadingMetricsOf(message.heading),
  spacing: directAuthThemeSpacingMetricsOf(message.spacing),
  fields: directAuthThemeFieldsMetricsOf(message.fields),
  buttons: directAuthThemeButtonsMetricsOf(message.buttons),
  links: directAuthThemeLinksMetricsOf(message.links),
  alerts: directAuthThemeAlertsMetricsOf(message.alerts),
  checkbox: directAuthThemeCheckboxMetricsOf(message.checkbox),
  methodRows: directAuthThemeMethodRowsMetricsOf(message.methodRows),
  codes: directAuthThemeCodesMetricsOf(message.codes),
  qr: directAuthThemeQrMetricsOf(message.qr),
  tabs: directAuthThemeTabsMetricsOf(message.tabs),
  footer: directAuthThemeFooterMetricsOf(message.footer),
  compact: directAuthThemeCompactMetricsOf(message.compact),
);

/// The `CanopyDirectAuthThemeTextMetrics` a message describes.
CanopyDirectAuthThemeTextMetrics directAuthThemeTextMetricsOf(
  DirectAuthThemeTextMetricsMessage message,
) => CanopyDirectAuthThemeTextMetrics(
  fontSize: message.fontSize,
  lineHeight: message.lineHeight,
);

/// The `CanopyDirectAuthThemeCardMetrics` a message describes.
CanopyDirectAuthThemeCardMetrics directAuthThemeCardMetricsOf(
  DirectAuthThemeCardMetricsMessage message,
) => CanopyDirectAuthThemeCardMetrics(
  paddingTop: message.paddingTop,
  paddingInline: message.paddingInline,
  paddingBottom: message.paddingBottom,
  maxWidth: message.maxWidth,
  wideMaxWidth: message.wideMaxWidth,
  columnGap: message.columnGap,
  pagePaddingBlock: message.pagePaddingBlock,
  pagePaddingInline: message.pagePaddingInline,
);

/// The `CanopyDirectAuthThemeBrandMetrics` a message describes.
CanopyDirectAuthThemeBrandMetrics directAuthThemeBrandMetricsOf(
  DirectAuthThemeBrandMetricsMessage message,
) => CanopyDirectAuthThemeBrandMetrics(
  marginBottom: message.marginBottom,
  logoMaxHeight: message.logoMaxHeight,
  logoMaxWidth: message.logoMaxWidth,
  iconSize: message.iconSize,
  iconGap: message.iconGap,
  wordmarkFontSize: message.wordmarkFontSize,
  wordmarkFontWeight: message.wordmarkFontWeight,
  wordmarkLetterSpacing: message.wordmarkLetterSpacing,
);

/// The `CanopyDirectAuthThemeHeadingMetrics` a message describes.
CanopyDirectAuthThemeHeadingMetrics directAuthThemeHeadingMetricsOf(
  DirectAuthThemeHeadingMetricsMessage message,
) => CanopyDirectAuthThemeHeadingMetrics(
  fontSize: message.fontSize,
  fontWeight: message.fontWeight,
  lineHeight: message.lineHeight,
  letterSpacing: message.letterSpacing,
  subtitleGap: message.subtitleGap,
  markSize: message.markSize,
  markIconSize: message.markIconSize,
  markGap: message.markGap,
  contextFontSize: message.contextFontSize,
  contextGap: message.contextGap,
);

/// The `CanopyDirectAuthThemeSpacingMetrics` a message describes.
CanopyDirectAuthThemeSpacingMetrics directAuthThemeSpacingMetricsOf(
  DirectAuthThemeSpacingMetricsMessage message,
) => CanopyDirectAuthThemeSpacingMetrics(
  bodyGap: message.bodyGap,
  fieldGap: message.fieldGap,
  alertGap: message.alertGap,
  alertBodyGap: message.alertBodyGap,
);

/// The `CanopyDirectAuthThemeFieldsMetrics` a message describes.
CanopyDirectAuthThemeFieldsMetrics directAuthThemeFieldsMetricsOf(
  DirectAuthThemeFieldsMetricsMessage message,
) => CanopyDirectAuthThemeFieldsMetrics(
  labelFontSize: message.labelFontSize,
  labelFontWeight: message.labelFontWeight,
  labelGap: message.labelGap,
  height: message.height,
  borderWidth: message.borderWidth,
  paddingBlock: message.paddingBlock,
  paddingInline: message.paddingInline,
  fontSize: message.fontSize,
  codeLetterSpacing: message.codeLetterSpacing,
  focusRingWidth: message.focusRingWidth,
  focusHaloWidth: message.focusHaloWidth,
  hintFontSize: message.hintFontSize,
  hintGap: message.hintGap,
  errorFontSize: message.errorFontSize,
  errorFontWeight: message.errorFontWeight,
  errorGap: message.errorGap,
  errorIconSize: message.errorIconSize,
  pairGap: message.pairGap,
  pairColumns: message.pairColumns,
);

/// The `CanopyDirectAuthThemeButtonsMetrics` a message describes.
CanopyDirectAuthThemeButtonsMetrics directAuthThemeButtonsMetricsOf(
  DirectAuthThemeButtonsMetricsMessage message,
) => CanopyDirectAuthThemeButtonsMetrics(
  height: message.height,
  paddingBlock: message.paddingBlock,
  paddingInline: message.paddingInline,
  fontSize: message.fontSize,
  fontWeight: message.fontWeight,
  gap: message.gap,
  iconSize: message.iconSize,
  borderWidth: message.borderWidth,
  smallHeight: message.smallHeight,
  smallPaddingBlock: message.smallPaddingBlock,
  smallPaddingInline: message.smallPaddingInline,
  smallFontSize: message.smallFontSize,
  socialGap: message.socialGap,
  socialIconSize: message.socialIconSize,
  socialIconGap: message.socialIconGap,
  actionsGap: message.actionsGap,
);

/// The `CanopyDirectAuthThemeLinksMetrics` a message describes.
CanopyDirectAuthThemeLinksMetrics directAuthThemeLinksMetricsOf(
  DirectAuthThemeLinksMetricsMessage message,
) => CanopyDirectAuthThemeLinksMetrics(
  fontSize: message.fontSize,
  fontWeight: message.fontWeight,
  gap: message.gap,
  underlineOffset: message.underlineOffset,
  underlineThickness: message.underlineThickness,
  dividerFontSize: message.dividerFontSize,
  dividerGap: message.dividerGap,
);

/// The `CanopyDirectAuthThemeAlertsMetrics` a message describes.
CanopyDirectAuthThemeAlertsMetrics directAuthThemeAlertsMetricsOf(
  DirectAuthThemeAlertsMetricsMessage message,
) => CanopyDirectAuthThemeAlertsMetrics(
  paddingBlock: message.paddingBlock,
  paddingInline: message.paddingInline,
  fontSize: message.fontSize,
  lineHeight: message.lineHeight,
  gap: message.gap,
  iconSize: message.iconSize,
  titleFontWeight: message.titleFontWeight,
);

/// The `CanopyDirectAuthThemeCheckboxMetrics` a message describes.
CanopyDirectAuthThemeCheckboxMetrics directAuthThemeCheckboxMetricsOf(
  DirectAuthThemeCheckboxMetricsMessage message,
) => CanopyDirectAuthThemeCheckboxMetrics(
  size: message.size,
  gap: message.gap,
  fontSize: message.fontSize,
);

/// The `CanopyDirectAuthThemeMethodRowsMetrics` a message describes.
CanopyDirectAuthThemeMethodRowsMetrics directAuthThemeMethodRowsMetricsOf(
  DirectAuthThemeMethodRowsMetricsMessage message,
) => CanopyDirectAuthThemeMethodRowsMetrics(
  gap: message.gap,
  minHeight: message.minHeight,
  paddingBlock: message.paddingBlock,
  paddingInline: message.paddingInline,
  contentGap: message.contentGap,
  iconSize: message.iconSize,
  iconGlyphSize: message.iconGlyphSize,
  titleFontSize: message.titleFontSize,
  titleFontWeight: message.titleFontWeight,
  detailFontSize: message.detailFontSize,
);

/// The `CanopyDirectAuthThemeCodesMetrics` a message describes.
CanopyDirectAuthThemeCodesMetrics directAuthThemeCodesMetricsOf(
  DirectAuthThemeCodesMetricsMessage message,
) => CanopyDirectAuthThemeCodesMetrics(
  columns: message.columns,
  fontSize: message.fontSize,
  rowGap: message.rowGap,
  columnGap: message.columnGap,
  paddingBlock: message.paddingBlock,
  paddingInline: message.paddingInline,
  keyFontSize: message.keyFontSize,
  keyLetterSpacing: message.keyLetterSpacing,
  keyPaddingBlock: message.keyPaddingBlock,
  keyPaddingInline: message.keyPaddingInline,
);

/// The `CanopyDirectAuthThemeQrMetrics` a message describes.
CanopyDirectAuthThemeQrMetrics directAuthThemeQrMetricsOf(
  DirectAuthThemeQrMetricsMessage message,
) => CanopyDirectAuthThemeQrMetrics(
  background: message.background,
  size: message.size,
  gap: message.gap,
);

/// The `CanopyDirectAuthThemeTabsMetrics` a message describes.
CanopyDirectAuthThemeTabsMetrics directAuthThemeTabsMetricsOf(
  DirectAuthThemeTabsMetricsMessage message,
) => CanopyDirectAuthThemeTabsMetrics(
  marginTop: message.marginTop,
  padding: message.padding,
  gap: message.gap,
  minHeight: message.minHeight,
  fontSize: message.fontSize,
  fontWeight: message.fontWeight,
);

/// The `CanopyDirectAuthThemeFooterMetrics` a message describes.
CanopyDirectAuthThemeFooterMetrics directAuthThemeFooterMetricsOf(
  DirectAuthThemeFooterMetricsMessage message,
) => CanopyDirectAuthThemeFooterMetrics(
  fontSize: message.fontSize,
  rowGap: message.rowGap,
  columnGap: message.columnGap,
  attributionSize: message.attributionSize,
);

/// The `CanopyDirectAuthThemeCompactMetrics` a message describes.
CanopyDirectAuthThemeCompactMetrics directAuthThemeCompactMetricsOf(
  DirectAuthThemeCompactMetricsMessage message,
) => CanopyDirectAuthThemeCompactMetrics(
  breakpoint: message.breakpoint,
  cardShadow: [
    for (final item in message.cardShadow) directAuthThemeShadowLayerOf(item),
  ],
  pagePaddingBottom: message.pagePaddingBottom,
  columnGap: message.columnGap,
  cardRadius: message.cardRadius,
  cardBorderWidth: message.cardBorderWidth,
  cardBorderBottomWidth: message.cardBorderBottomWidth,
  cardPaddingTop: message.cardPaddingTop,
  cardPaddingInline: message.cardPaddingInline,
  cardPaddingBottom: message.cardPaddingBottom,
  headingFontSize: message.headingFontSize,
  fieldPairColumns: message.fieldPairColumns,
  codesColumns: message.codesColumns,
  codesFontSize: message.codesFontSize,
  codesLetterSpacing: message.codesLetterSpacing,
  codesPadding: message.codesPadding,
);

/// The `CanopyEmailVerificationLink` a message describes.
CanopyEmailVerificationLink emailVerificationLinkOf(
  EmailVerificationLinkMessage message,
) => CanopyEmailVerificationLink(
  state: CanopyEmailVerificationLinkState(message.state),
);

/// The `CanopyPasswordResetLink` a message describes.
CanopyPasswordResetLink passwordResetLinkOf(PasswordResetLinkMessage message) =>
    CanopyPasswordResetLink(state: CanopyPasswordResetLinkState(message.state));

/// The `CanopyInvitationInfo` a message describes.
CanopyInvitationInfo invitationInfoOf(InvitationInfoMessage message) =>
    CanopyInvitationInfo(
      email: message.email,
      intent: CanopyInvitationIntent(message.intent),
      organizationName: message.organizationName,
      nodeName: message.nodeName,
      roleName: message.roleName,
      effectiveFrom: message.effectiveFrom,
      effectiveTo: message.effectiveTo,
      inviterName: message.inviterName,
      proofMethods: [
        for (final item in message.proofMethods)
          CanopyInvitationProofMethod(item),
      ],
      firstName: message.firstName,
      lastName: message.lastName,
      appName: message.appName,
      inviterEmail: message.inviterEmail,
      ssoAvailable: message.ssoAvailable,
      existingLogin: message.existingLogin,
      requiresSso: message.requiresSso,
      signupFields: _mapNullable(
        message.signupFields,
        (items) => [for (final item in items) signupFieldOf(item)],
      ),
      signedInAsInvitee: message.signedInAsInvitee,
    );

/// The `CanopyAcceptedInvitation` a message describes.
CanopyAcceptedInvitation acceptedInvitationOf(
  AcceptedInvitationMessage message,
) => CanopyAcceptedInvitation(
  intent: CanopyInvitationIntent(message.intent),
  appName: message.appName,
  organizationName: message.organizationName,
  nodeName: message.nodeName,
  roleName: message.roleName,
  effectiveFrom: message.effectiveFrom,
  alreadyMember: message.alreadyMember,
);

/// The `CanopySsoRoute` a message describes.
CanopySsoRoute ssoRouteOf(SsoRouteMessage message) => CanopySsoRoute(
  ssoAvailable: message.ssoAvailable,
  connectionId: message.connectionId,
  type: message.type,
  allowedMethods: message.allowedMethods,
);

/// The `CanopyLinkedAccount` a message describes.
CanopyLinkedAccount linkedAccountOf(LinkedAccountMessage message) =>
    CanopyLinkedAccount(
      id: message.id,
      label: message.label,
      slug: message.slug,
      kind: _mapNullable(message.kind, CanopySocialProviderKind.new),
      email: message.email,
      linkedAt: message.linkedAt,
      lastUsedAt: message.lastUsedAt,
    );

/// The `CanopyDirectIdentity` a message describes.
CanopyDirectIdentity directIdentityOf(DirectIdentityMessage message) =>
    CanopyDirectIdentity(
      id: message.id,
      email: message.email,
      firstName: message.firstName,
      lastName: message.lastName,
    );

/// The `CanopyMfaEnrollmentTotp` a message describes.
CanopyMfaEnrollmentTotp mfaEnrollmentTotpOf(MfaEnrollmentTotpMessage message) =>
    CanopyMfaEnrollmentTotp(
      otpauthUri: message.otpauthUri,
      manualEntryKey: message.manualEntryKey,
    );

/// The `CanopySignupFieldProblem` a message describes.
CanopySignupFieldProblem signupFieldProblemOf(
  SignupFieldProblemMessage message,
) => CanopySignupFieldProblem(
  key: message.key,
  code: CanopySignupFieldProblemCode(message.code),
  maxLength: message.maxLength,
  min: message.min,
  max: message.max,
  message: message.message,
);
