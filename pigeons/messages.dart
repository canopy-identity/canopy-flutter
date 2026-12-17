// The channel between the Dart API and each platform's Canopy SDK. Pigeon
// generates the Dart, Kotlin and Swift sides from this file; regenerate them
// with `dart run tool/generate_messages.dart` after any change here, and
// commit the generated files with it (CONTRIBUTING.md, "Generated files").
//
// Nothing here is public API: lib/src/platform.dart turns these messages into
// the package's own types.
import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartPackageName: 'canopy_flutter',
    dartOut: 'lib/src/messages.g.dart',
    kotlinOut: 'android/src/main/kotlin/com/canopyio/flutter/Messages.g.kt',
    kotlinOptions: KotlinOptions(package: 'com.canopyio.flutter'),
    swiftOut: 'ios/canopy_flutter/Sources/canopy_flutter/Messages.g.swift',
  ),
)
/// What a client is made from. Two clients with equal configurations share
/// one native client.
class ConfigurationMessage {
  ConfigurationMessage({
    required this.issuer,
    required this.clientId,
    required this.redirectUri,
    required this.scopes,
    this.postLogoutRedirectUri,
  });

  String issuer;
  String clientId;
  String redirectUri;
  List<String> scopes;
  String? postLogoutRedirectUri;
}

/// Which native error case a failure is.
enum ErrorKind { refused, unreachable, cancelled, unsupportedRedirectUri }

/// A native error, with every field its case carries.
class ErrorMessage {
  ErrorMessage({required this.kind});

  ErrorKind kind;

  /// Refused: the code, its description (`detail`), status and wait.
  String? code;
  String? detail;
  int? status;
  double? retryAfterSeconds;

  /// Unreachable: the address and why; unsupported redirect: the address.
  String? url;
  String? reason;

  /// Refused: the sign-up fields the refusal names, from the Direct API.
  List<SignupFieldProblemMessage>? signupFieldProblems;

  /// Refused: when the access an invitation offered ended, as an ISO 8601
  /// time, for an invitation refused with `invite.window_ended`.
  String? effectiveTo;
}

enum StatusMessage { loading, signedIn, signedOut }

class SnapshotMessage {
  SnapshotMessage({required this.status});

  StatusMessage status;

  /// The ID token's claims while signed in.
  Map<String, Object?>? claims;
  ErrorMessage? error;
}

enum PromptMessage { login, none }

class SignInMessage {
  PromptMessage? prompt;
  String? organization;
  String? loginHint;
  String? uiLocales;
}

class CheckMessage {
  CheckMessage({required this.permission});

  String permission;
  String? nodeId;
}

/// One check's outcome: `allowed`, or the error it failed with.
class CheckResultMessage {
  bool? allowed;
  ErrorMessage? error;
}

enum PermissionStateKind { loading, allowed, denied, error }

class PermissionStateMessage {
  PermissionStateMessage({required this.kind});

  PermissionStateKind kind;
  String? reason;
  ErrorMessage? error;
}

class RoleMessage {
  RoleMessage({required this.id, required this.name});

  String id;
  String name;
}

class OrganizationMessage {
  OrganizationMessage({
    required this.id,
    required this.name,
    required this.slug,
    required this.roles,
    required this.administers,
    required this.portalAccess,
  });

  String id;
  String name;
  String slug;
  List<RoleMessage> roles;
  bool administers;
  bool portalAccess;
}

enum OrganizationsStateKind { loading, loaded, error }

class OrganizationsStateMessage {
  OrganizationsStateMessage({required this.kind});

  OrganizationsStateKind kind;
  List<OrganizationMessage>? organizations;
  ErrorMessage? error;
}

/// Calls from Dart to the native SDK. Every call names its client by the
/// handle `open` returned. A failure is thrown as an error whose code is
/// `canopy` and whose details are an `ErrorMessage`.
@HostApi()
abstract class CanopyHostApi {
  /// The handle of the native client for `configuration`, made the first time
  /// it is asked for. The calling engine receives its changes from then on.
  int open(ConfigurationMessage configuration);

  @async
  void restoreSession(int client);

  @async
  void signIn(int client, SignInMessage options);

  @async
  void signOut(int client);

  @async
  String? getAccessToken(int client);

  @async
  void refresh(int client);

  @async
  SnapshotMessage getSnapshot(int client);

  @async
  bool isSignedIn(int client);

  @async
  Map<String, Object?>? getClaims(int client);

  @async
  Map<String, Object?>? getAccessTokenClaims(int client);

  /// Every check of one Dart frame. The native side asks them all of its SDK
  /// at once, so they land in one gathering window, and answers each in order.
  @async
  List<CheckResultMessage> checkPermissions(
    int client,
    List<CheckMessage> checks,
  );

  @async
  PermissionStateMessage getPermissionState(int client, CheckMessage check);

  @async
  List<String> listPermissions(int client);

  @async
  List<OrganizationMessage> listOrganizations(int client);

  @async
  OrganizationsStateMessage getOrganizationsState(int client);
}

/// Calls from the native SDK to Dart.
@FlutterApi()
abstract class CanopyFlutterApi {
  /// The session, a permission answer or the organizations changed;
  /// `snapshot` is the session now.
  void onChange(int client, SnapshotMessage snapshot);

  /// The session ended on its own: Canopy refused a refresh.
  void onSessionEnd(int client, ErrorMessage error);
}

// The Direct API client: a form the app draws itself, signing the person in
// with no browser. Its own handles, calls and notifications, beside the hosted
// client's above.

/// What a Direct API client is made from. Two clients with equal
/// configurations share one native client.
class DirectConfigurationMessage {
  DirectConfigurationMessage({
    required this.publishableKey,
    required this.baseUrl,
  });

  String publishableKey;
  String baseUrl;
}

/// The session of a Direct API client: the signed-in person, never a token.
class DirectSnapshotMessage {
  DirectSnapshotMessage({required this.status});

  StatusMessage status;
  DirectIdentityMessage? identity;
  ErrorMessage? error;
}

/// Which case of the native `SignInStep` a step is.
enum SignInStepKind {
  signedIn,
  mfaRequired,
  mfaEnrollmentRequired,
  profileCompletionRequired,
  verifyEmail,
}

/// A sign-in step, with every field its case carries. The step tokens
/// (`challengeToken`, `enrollmentToken`, `completionToken`) answer the next
/// call; no session token is here.
class SignInStepMessage {
  SignInStepMessage({required this.kind});

  SignInStepKind kind;

  /// Every case but `verifyEmail`.
  DirectIdentityMessage? identity;

  /// `signedIn`.
  String? mfaEnrollmentPending;
  bool? deviceRemembered;

  /// `signedIn` and `profileCompletionRequired`.
  List<String>? recoveryCodes;

  /// `mfaRequired` and `mfaEnrollmentRequired`.
  List<String>? factors;

  /// `mfaRequired`.
  String? challengeToken;

  /// `mfaRequired` and `profileCompletionRequired`.
  String? expiresAt;

  /// `mfaEnrollmentRequired`.
  String? enrollmentToken;
  MfaEnrollmentTotpMessage? totp;

  /// `profileCompletionRequired`.
  String? completionToken;
  List<SignupFieldMessage>? fields;

  /// `verifyEmail`.
  String? email;
}

/// Which case of the native `DirectSignInResult` a result is.
enum DirectSignInResultKind { step, signedOut, linked, error }

class DirectSignInResultMessage {
  DirectSignInResultMessage({required this.kind});

  DirectSignInResultKind kind;
  SignInStepMessage? step;
  LinkedAccountMessage? account;
  ErrorMessage? error;
}

/// An answer to a sign-up field: exactly one of the three is set.
class SignupAnswerMessage {
  String? text;
  double? number;
  bool? flag;
}

enum MfaCodeFactorMessage { totp, recoveryCode, emailOtp }

enum SsoTypeMessage { saml, oidc }

/// `DirectAuthConfig`, field for field; an open set of values as its raw value.
class DirectAuthConfigMessage {
  DirectAuthConfigMessage({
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

  String environmentId;
  bool passwordLoginEnabled;
  bool emailOtpLoginEnabled;
  bool passkeyLoginEnabled;
  bool nativePasskeysAvailable;
  bool ssoLoginEnabled;
  List<SocialProviderMessage> socialProviders;
  bool allowSelfSignup;
  bool organizationsCreateOnSignup;
  bool organizationsMembershipRequired;
  bool requireCaptchaLogin;
  bool requireCaptchaSignup;
  String? authLinksBaseUrl;
  int mfaTrustedDeviceDays;
  PasswordPolicyMessage passwordPolicy;
  DirectAuthBrandingMessage branding;
  List<SignupFieldMessage> signupFields;
  String productDisplayName;
  List<String> languages;
  String defaultLanguage;
}

/// `SocialProvider`, field for field; an open set of values as its raw value.
class SocialProviderMessage {
  SocialProviderMessage({
    required this.slug,
    required this.kind,
    required this.displayName,
  });

  String slug;
  String kind;
  String displayName;
}

/// `PasswordPolicy`, field for field; an open set of values as its raw value.
class PasswordPolicyMessage {
  PasswordPolicyMessage({
    required this.minLength,
    required this.maxLength,
    required this.requireUppercase,
    required this.requireLowercase,
    required this.requireNumbers,
    required this.requireSpecialChar,
    required this.breachCheck,
  });

  int minLength;
  int maxLength;
  bool requireUppercase;
  bool requireLowercase;
  bool requireNumbers;
  bool requireSpecialChar;
  bool breachCheck;
}

/// `DirectAuthBranding`, field for field; an open set of values as its raw value.
class DirectAuthBrandingMessage {
  DirectAuthBrandingMessage({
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

  String? productName;
  String? logoUrl;
  String logoKind;
  String hostedProductName;
  String hostedLogo;
  String? logoDarkUrl;
  String? faviconUrl;
  String colorScheme;
  String primaryColor;
  String? backgroundColor;
  String? textColor;
  String? surfaceColor;
  String? primaryDarkColor;
  String? backgroundDarkColor;
  String? textDarkColor;
  String? surfaceDarkColor;
  String layout;
  String backgroundStyle;
  String? gradientStartColor;
  String? gradientEndColor;
  String? gradientStartDarkColor;
  String? gradientEndDarkColor;
  String? backgroundImageUrl;
  String? backgroundImageDarkUrl;
  String? panelHeading;
  String? panelText;
  String? panelImageUrl;
  String? panelImageDarkUrl;
  String cornerRadius;
  String cardStyle;
  String cardShadow;
  String? headingFont;
  String? bodyFont;
  String? supportUrl;
  String? termsUrl;
  String? privacyUrl;
  String? noticeHtml;
  String? footerHtml;
  bool attribution;
}

/// `SignupField`, field for field; an open set of values as its raw value.
class SignupFieldMessage {
  SignupFieldMessage({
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

  String key;
  String type;
  bool required;
  String? label;
  String? helpText;
  bool? personCanSee;
  bool? personCanEdit;
  List<SignupFieldChoiceMessage>? choices;
  int? maxLength;
  double? min;
  double? max;
  String? pattern;
  String? patternMessage;
}

/// `SignupFieldChoice`, field for field; an open set of values as its raw value.
class SignupFieldChoiceMessage {
  SignupFieldChoiceMessage({required this.value, required this.label});

  String value;
  String label;
}

/// `DirectAuthText`, field for field; an open set of values as its raw value.
class DirectAuthTextMessage {
  DirectAuthTextMessage({
    required this.language,
    required this.direction,
    required this.texts,
    required this.refusals,
  });

  String language;
  String direction;
  Map<String, String> texts;
  Map<String, String> refusals;
}

/// `DirectAuthTheme`, field for field; an open set of values as its raw value.
class DirectAuthThemeMessage {
  DirectAuthThemeMessage({
    required this.colorScheme,
    required this.light,
    required this.dark,
    required this.radius,
    required this.card,
    required this.fonts,
    this.brand,
    required this.metrics,
  });

  String colorScheme;
  DirectAuthThemeColorsMessage light;
  DirectAuthThemeColorsMessage dark;
  DirectAuthThemeRadiusMessage radius;
  DirectAuthThemeCardMessage card;
  DirectAuthThemeFontsMessage fonts;
  DirectAuthThemeBrandMessage? brand;
  DirectAuthThemeMetricsMessage metrics;
}

/// `DirectAuthThemeColors`, field for field; an open set of values as its raw value.
class DirectAuthThemeColorsMessage {
  DirectAuthThemeColorsMessage({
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

  String background;
  String footer;
  String surface;
  String surface2;
  String surface3;
  String fieldBackground;
  String text;
  String textSecondary;
  String textMuted;
  String line;
  String fieldBorder;
  String button;
  String buttonText;
  String buttonHover;
  String link;
  String focus;
  String tint;
  String tintStrong;
  String error;
  String dangerButton;
  String dangerButtonText;
  DirectAuthThemeStatusesMessage status;
}

/// `DirectAuthThemeStatuses`, field for field; an open set of values as its raw value.
class DirectAuthThemeStatusesMessage {
  DirectAuthThemeStatusesMessage({
    required this.red,
    required this.green,
    required this.amber,
  });

  DirectAuthThemeStatusMessage red;
  DirectAuthThemeStatusMessage green;
  DirectAuthThemeStatusMessage amber;
}

/// `DirectAuthThemeStatus`, field for field; an open set of values as its raw value.
class DirectAuthThemeStatusMessage {
  DirectAuthThemeStatusMessage({
    required this.accent,
    required this.tint,
    required this.line,
    required this.ink,
  });

  String accent;
  String tint;
  String line;
  String ink;
}

/// `DirectAuthThemeRadius`, field for field; an open set of values as its raw value.
class DirectAuthThemeRadiusMessage {
  DirectAuthThemeRadiusMessage({
    required this.card,
    required this.mark,
    required this.panel,
    required this.icon,
    required this.control,
  });

  double card;
  double mark;
  double panel;
  double icon;
  double control;
}

/// `DirectAuthThemeCard`, field for field; an open set of values as its raw value.
class DirectAuthThemeCardMessage {
  DirectAuthThemeCardMessage({
    required this.bordered,
    required this.borderWidth,
    required this.shadow,
  });

  bool bordered;
  double borderWidth;
  List<DirectAuthThemeShadowLayerMessage> shadow;
}

/// `DirectAuthThemeShadowLayer`, field for field; an open set of values as its raw value.
class DirectAuthThemeShadowLayerMessage {
  DirectAuthThemeShadowLayerMessage({
    required this.x,
    required this.y,
    required this.blur,
    required this.spread,
    required this.color,
    required this.opacity,
  });

  double x;
  double y;
  double blur;
  double spread;
  String color;
  double opacity;
}

/// `DirectAuthThemeFonts`, field for field; an open set of values as its raw value.
class DirectAuthThemeFontsMessage {
  DirectAuthThemeFontMessage? body;
  DirectAuthThemeFontMessage? heading;
}

/// `DirectAuthThemeFont`, field for field; an open set of values as its raw value.
class DirectAuthThemeFontMessage {
  DirectAuthThemeFontMessage({required this.family, required this.kind});

  String family;
  String kind;
}

/// `DirectAuthThemeBrand`, field for field; an open set of values as its raw value.
class DirectAuthThemeBrandMessage {
  DirectAuthThemeLogoMessage? logo;
  String? name;
}

/// `DirectAuthThemeLogo`, field for field; an open set of values as its raw value.
class DirectAuthThemeLogoMessage {
  DirectAuthThemeLogoMessage({
    required this.kind,
    required this.url,
    required this.darkUrl,
    required this.alt,
  });

  String kind;
  String url;
  String darkUrl;
  String alt;
}

/// `DirectAuthThemeMetrics`, field for field; an open set of values as its raw value.
class DirectAuthThemeMetricsMessage {
  DirectAuthThemeMetricsMessage({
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

  DirectAuthThemeTextMetricsMessage text;
  DirectAuthThemeCardMetricsMessage card;
  DirectAuthThemeBrandMetricsMessage brand;
  DirectAuthThemeHeadingMetricsMessage heading;
  DirectAuthThemeSpacingMetricsMessage spacing;
  DirectAuthThemeFieldsMetricsMessage fields;
  DirectAuthThemeButtonsMetricsMessage buttons;
  DirectAuthThemeLinksMetricsMessage links;
  DirectAuthThemeAlertsMetricsMessage alerts;
  DirectAuthThemeCheckboxMetricsMessage checkbox;
  DirectAuthThemeMethodRowsMetricsMessage methodRows;
  DirectAuthThemeCodesMetricsMessage codes;
  DirectAuthThemeQrMetricsMessage qr;
  DirectAuthThemeTabsMetricsMessage tabs;
  DirectAuthThemeFooterMetricsMessage footer;
  DirectAuthThemeCompactMetricsMessage compact;
}

/// `DirectAuthThemeTextMetrics`, field for field; an open set of values as its raw value.
class DirectAuthThemeTextMetricsMessage {
  DirectAuthThemeTextMetricsMessage({
    required this.fontSize,
    required this.lineHeight,
  });

  double fontSize;
  double lineHeight;
}

/// `DirectAuthThemeCardMetrics`, field for field; an open set of values as its raw value.
class DirectAuthThemeCardMetricsMessage {
  DirectAuthThemeCardMetricsMessage({
    required this.paddingTop,
    required this.paddingInline,
    required this.paddingBottom,
    required this.maxWidth,
    required this.wideMaxWidth,
    required this.columnGap,
    required this.pagePaddingBlock,
    required this.pagePaddingInline,
  });

  double paddingTop;
  double paddingInline;
  double paddingBottom;
  double maxWidth;
  double wideMaxWidth;
  double columnGap;
  double pagePaddingBlock;
  double pagePaddingInline;
}

/// `DirectAuthThemeBrandMetrics`, field for field; an open set of values as its raw value.
class DirectAuthThemeBrandMetricsMessage {
  DirectAuthThemeBrandMetricsMessage({
    required this.marginBottom,
    required this.logoMaxHeight,
    required this.logoMaxWidth,
    required this.iconSize,
    required this.iconGap,
    required this.wordmarkFontSize,
    required this.wordmarkFontWeight,
    required this.wordmarkLetterSpacing,
  });

  double marginBottom;
  double logoMaxHeight;
  double logoMaxWidth;
  double iconSize;
  double iconGap;
  double wordmarkFontSize;
  int wordmarkFontWeight;
  double wordmarkLetterSpacing;
}

/// `DirectAuthThemeHeadingMetrics`, field for field; an open set of values as its raw value.
class DirectAuthThemeHeadingMetricsMessage {
  DirectAuthThemeHeadingMetricsMessage({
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

  double fontSize;
  int fontWeight;
  double lineHeight;
  double letterSpacing;
  double subtitleGap;
  double markSize;
  double markIconSize;
  double markGap;
  double contextFontSize;
  double contextGap;
}

/// `DirectAuthThemeSpacingMetrics`, field for field; an open set of values as its raw value.
class DirectAuthThemeSpacingMetricsMessage {
  DirectAuthThemeSpacingMetricsMessage({
    required this.bodyGap,
    required this.fieldGap,
    required this.alertGap,
    required this.alertBodyGap,
  });

  double bodyGap;
  double fieldGap;
  double alertGap;
  double alertBodyGap;
}

/// `DirectAuthThemeFieldsMetrics`, field for field; an open set of values as its raw value.
class DirectAuthThemeFieldsMetricsMessage {
  DirectAuthThemeFieldsMetricsMessage({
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

  double labelFontSize;
  int labelFontWeight;
  double labelGap;
  double height;
  double borderWidth;
  double paddingBlock;
  double paddingInline;
  double fontSize;
  double codeLetterSpacing;
  double focusRingWidth;
  double focusHaloWidth;
  double hintFontSize;
  double hintGap;
  double errorFontSize;
  int errorFontWeight;
  double errorGap;
  double errorIconSize;
  double pairGap;
  int pairColumns;
}

/// `DirectAuthThemeButtonsMetrics`, field for field; an open set of values as its raw value.
class DirectAuthThemeButtonsMetricsMessage {
  DirectAuthThemeButtonsMetricsMessage({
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

  double height;
  double paddingBlock;
  double paddingInline;
  double fontSize;
  int fontWeight;
  double gap;
  double iconSize;
  double borderWidth;
  double smallHeight;
  double smallPaddingBlock;
  double smallPaddingInline;
  double smallFontSize;
  double socialGap;
  double socialIconSize;
  double socialIconGap;
  double actionsGap;
}

/// `DirectAuthThemeLinksMetrics`, field for field; an open set of values as its raw value.
class DirectAuthThemeLinksMetricsMessage {
  DirectAuthThemeLinksMetricsMessage({
    required this.fontSize,
    required this.fontWeight,
    required this.gap,
    required this.underlineOffset,
    required this.underlineThickness,
    required this.dividerFontSize,
    required this.dividerGap,
  });

  double fontSize;
  int fontWeight;
  double gap;
  double underlineOffset;
  double underlineThickness;
  double dividerFontSize;
  double dividerGap;
}

/// `DirectAuthThemeAlertsMetrics`, field for field; an open set of values as its raw value.
class DirectAuthThemeAlertsMetricsMessage {
  DirectAuthThemeAlertsMetricsMessage({
    required this.paddingBlock,
    required this.paddingInline,
    required this.fontSize,
    required this.lineHeight,
    required this.gap,
    required this.iconSize,
    required this.titleFontWeight,
  });

  double paddingBlock;
  double paddingInline;
  double fontSize;
  double lineHeight;
  double gap;
  double iconSize;
  int titleFontWeight;
}

/// `DirectAuthThemeCheckboxMetrics`, field for field; an open set of values as its raw value.
class DirectAuthThemeCheckboxMetricsMessage {
  DirectAuthThemeCheckboxMetricsMessage({
    required this.size,
    required this.gap,
    required this.fontSize,
  });

  double size;
  double gap;
  double fontSize;
}

/// `DirectAuthThemeMethodRowsMetrics`, field for field; an open set of values as its raw value.
class DirectAuthThemeMethodRowsMetricsMessage {
  DirectAuthThemeMethodRowsMetricsMessage({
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

  double gap;
  double minHeight;
  double paddingBlock;
  double paddingInline;
  double contentGap;
  double iconSize;
  double iconGlyphSize;
  double titleFontSize;
  int titleFontWeight;
  double detailFontSize;
}

/// `DirectAuthThemeCodesMetrics`, field for field; an open set of values as its raw value.
class DirectAuthThemeCodesMetricsMessage {
  DirectAuthThemeCodesMetricsMessage({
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

  int columns;
  double fontSize;
  double rowGap;
  double columnGap;
  double paddingBlock;
  double paddingInline;
  double keyFontSize;
  double keyLetterSpacing;
  double keyPaddingBlock;
  double keyPaddingInline;
}

/// `DirectAuthThemeQrMetrics`, field for field; an open set of values as its raw value.
class DirectAuthThemeQrMetricsMessage {
  DirectAuthThemeQrMetricsMessage({
    required this.background,
    required this.size,
    required this.gap,
  });

  String background;
  double size;
  double gap;
}

/// `DirectAuthThemeTabsMetrics`, field for field; an open set of values as its raw value.
class DirectAuthThemeTabsMetricsMessage {
  DirectAuthThemeTabsMetricsMessage({
    required this.marginTop,
    required this.padding,
    required this.gap,
    required this.minHeight,
    required this.fontSize,
    required this.fontWeight,
  });

  double marginTop;
  double padding;
  double gap;
  double minHeight;
  double fontSize;
  int fontWeight;
}

/// `DirectAuthThemeFooterMetrics`, field for field; an open set of values as its raw value.
class DirectAuthThemeFooterMetricsMessage {
  DirectAuthThemeFooterMetricsMessage({
    required this.fontSize,
    required this.rowGap,
    required this.columnGap,
    required this.attributionSize,
  });

  double fontSize;
  double rowGap;
  double columnGap;
  double attributionSize;
}

/// `DirectAuthThemeCompactMetrics`, field for field; an open set of values as its raw value.
class DirectAuthThemeCompactMetricsMessage {
  DirectAuthThemeCompactMetricsMessage({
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

  int breakpoint;
  List<DirectAuthThemeShadowLayerMessage> cardShadow;
  double pagePaddingBottom;
  double columnGap;
  double cardRadius;
  double cardBorderWidth;
  double cardBorderBottomWidth;
  double cardPaddingTop;
  double cardPaddingInline;
  double cardPaddingBottom;
  double headingFontSize;
  int fieldPairColumns;
  int codesColumns;
  double codesFontSize;
  double codesLetterSpacing;
  double codesPadding;
}

/// `EmailVerificationLink`, field for field; an open set of values as its raw value.
class EmailVerificationLinkMessage {
  EmailVerificationLinkMessage({required this.state});

  String state;
}

/// `PasswordResetLink`, field for field; an open set of values as its raw value.
class PasswordResetLinkMessage {
  PasswordResetLinkMessage({required this.state});

  String state;
}

/// `InvitationInfo`, field for field; an open set of values as its raw value.
class InvitationInfoMessage {
  InvitationInfoMessage({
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

  String email;
  String intent;
  String? organizationName;
  String? nodeName;
  String? roleName;
  String? effectiveFrom;
  String? effectiveTo;
  String? inviterName;
  List<String> proofMethods;
  String firstName;
  String lastName;
  String appName;
  String? inviterEmail;
  bool? ssoAvailable;
  bool? existingLogin;
  bool requiresSso;
  List<SignupFieldMessage>? signupFields;
  bool? signedInAsInvitee;
}

/// `AcceptedInvitation`, field for field; an open set of values as its raw value.
class AcceptedInvitationMessage {
  AcceptedInvitationMessage({
    required this.intent,
    this.appName,
    this.organizationName,
    this.nodeName,
    this.roleName,
    this.effectiveFrom,
    required this.alreadyMember,
  });

  String intent;
  String? appName;
  String? organizationName;
  String? nodeName;
  String? roleName;
  String? effectiveFrom;
  bool alreadyMember;
}

/// `SsoRoute`, field for field; an open set of values as its raw value.
class SsoRouteMessage {
  SsoRouteMessage({
    required this.ssoAvailable,
    this.connectionId,
    this.type,
    this.allowedMethods,
  });

  bool ssoAvailable;
  String? connectionId;
  String? type;
  List<String>? allowedMethods;
}

/// `LinkedAccount`, field for field; an open set of values as its raw value.
class LinkedAccountMessage {
  LinkedAccountMessage({
    required this.id,
    required this.label,
    this.slug,
    this.kind,
    this.email,
    required this.linkedAt,
    this.lastUsedAt,
  });

  String id;
  String label;
  String? slug;
  String? kind;
  String? email;
  String linkedAt;
  String? lastUsedAt;
}

/// `DirectIdentity`, field for field; an open set of values as its raw value.
class DirectIdentityMessage {
  DirectIdentityMessage({
    required this.id,
    required this.email,
    required this.firstName,
    required this.lastName,
  });

  String id;
  String email;
  String firstName;
  String lastName;
}

/// `MfaEnrollmentTotp`, field for field; an open set of values as its raw value.
class MfaEnrollmentTotpMessage {
  MfaEnrollmentTotpMessage({
    required this.otpauthUri,
    required this.manualEntryKey,
  });

  String otpauthUri;
  String manualEntryKey;
}

/// `SignupFieldProblem`, field for field; an open set of values as its raw value.
class SignupFieldProblemMessage {
  SignupFieldProblemMessage({
    required this.key,
    required this.code,
    this.maxLength,
    this.min,
    this.max,
    required this.message,
  });

  String key;
  String code;
  int? maxLength;
  double? min;
  double? max;
  String message;
}

/// `AccountProfile`, field for field; an open set of values as its raw value.
class AccountProfileMessage {
  AccountProfileMessage({
    required this.id,
    required this.email,
    required this.firstName,
    required this.lastName,
    this.avatarUrl,
    required this.emailVerified,
    required this.hasPassword,
    required this.emailManagedBySso,
    required this.nameManaged,
    required this.profile,
    required this.version,
    required this.createdAt,
  });

  String id;
  String email;
  String firstName;
  String lastName;
  String? avatarUrl;
  bool emailVerified;
  bool hasPassword;
  bool emailManagedBySso;
  bool nameManaged;
  Map<String, SignupAnswerMessage> profile;
  int version;
  String createdAt;
}

/// `AccountSecurity`, field for field; an open set of values as its raw value.
class AccountSecurityMessage {
  AccountSecurityMessage({
    required this.twoStepEnabled,
    required this.recoveryCodesRemaining,
    required this.canAddSecondFactor,
    required this.secondFactorKinds,
    required this.canAddSignInPasskey,
    required this.canSetPassword,
    required this.canChangePassword,
    required this.canChangeEmail,
    required this.stepUpProofs,
    required this.linkableSocialProviders,
  });

  bool twoStepEnabled;
  int recoveryCodesRemaining;
  bool canAddSecondFactor;
  List<String> secondFactorKinds;
  bool canAddSignInPasskey;
  bool canSetPassword;
  bool canChangePassword;
  bool canChangeEmail;
  List<String> stepUpProofs;
  List<LinkableSocialProviderMessage> linkableSocialProviders;
}

/// `LinkableSocialProvider`, field for field.
class LinkableSocialProviderMessage {
  LinkableSocialProviderMessage({
    required this.slug,
    required this.kind,
    required this.label,
  });

  String slug;
  String kind;
  String label;
}

/// `AccountSession`, field for field.
class AccountSessionMessage {
  AccountSessionMessage({
    required this.id,
    this.ipAddress,
    this.userAgent,
    required this.isCurrent,
    required this.createdAt,
    required this.expiresAt,
  });

  String id;
  String? ipAddress;
  String? userAgent;
  bool isCurrent;
  String createdAt;
  String expiresAt;
}

/// `PageInfo`, field for field.
class PageInfoMessage {
  PageInfoMessage({
    required this.page,
    required this.take,
    required this.itemCount,
    required this.pageCount,
    required this.hasPreviousPage,
    required this.hasNextPage,
  });

  int page;
  int take;
  int itemCount;
  int pageCount;
  bool hasPreviousPage;
  bool hasNextPage;
}

/// `AccountSessionPage`, field for field.
class AccountSessionPageMessage {
  AccountSessionPageMessage({required this.sessions, required this.pagination});

  List<AccountSessionMessage> sessions;
  PageInfoMessage pagination;
}

/// `AccountFactor`, field for field; an open set of values as its raw value.
class AccountFactorMessage {
  AccountFactorMessage({
    required this.id,
    required this.type,
    required this.label,
    required this.enrolledAt,
    this.lastUsedAt,
    this.webauthnRpId,
    required this.secondFactor,
    required this.allowed,
    required this.countsAsSecondFactor,
  });

  String id;
  String type;
  String label;
  String enrolledAt;
  String? lastUsedAt;
  String? webauthnRpId;
  bool secondFactor;
  bool allowed;
  bool countsAsSecondFactor;
}

/// `EnrolledFactor`, field for field; an open set of values as its raw value.
class EnrolledFactorMessage {
  EnrolledFactorMessage({
    required this.id,
    required this.type,
    required this.label,
    required this.enrolledAt,
    this.lastUsedAt,
    this.webauthnRpId,
    required this.secondFactor,
  });

  String id;
  String type;
  String label;
  String enrolledAt;
  String? lastUsedAt;
  String? webauthnRpId;
  bool secondFactor;
}

/// `TotpEnrollmentStart`, field for field.
class TotpEnrollmentStartMessage {
  TotpEnrollmentStartMessage({
    required this.enrollmentToken,
    required this.otpauthUri,
    required this.manualEntryKey,
  });

  String enrollmentToken;
  String otpauthUri;
  String manualEntryKey;
}

/// `FactorEnrolled`, field for field.
class FactorEnrolledMessage {
  FactorEnrolledMessage({
    required this.factor,
    required this.recoveryCodes,
    required this.recoveryCodesGeneration,
  });

  EnrolledFactorMessage factor;
  List<String> recoveryCodes;
  int recoveryCodesGeneration;
}

/// `KeyEnrolled`, field for field.
class KeyEnrolledMessage {
  KeyEnrolledMessage({
    required this.factor,
    this.recoveryCodes,
    this.recoveryCodesGeneration,
  });

  EnrolledFactorMessage factor;
  List<String>? recoveryCodes;
  int? recoveryCodesGeneration;
}

/// `RecoveryCodes`, field for field.
class RecoveryCodesMessage {
  RecoveryCodesMessage({
    required this.recoveryCodes,
    required this.recoveryCodesGeneration,
  });

  List<String> recoveryCodes;
  int recoveryCodesGeneration;
}

/// `TrustedDevice`, field for field.
class TrustedDeviceMessage {
  TrustedDeviceMessage({
    required this.id,
    required this.environmentId,
    this.label,
    this.ipAddress,
    required this.createdAt,
    required this.lastSeenAt,
    required this.expiresAt,
  });

  String id;
  String environmentId;
  String? label;
  String? ipAddress;
  String createdAt;
  String lastSeenAt;
  String expiresAt;
}

/// `StepUpHeld`, field for field. The proof itself stays in the native
/// client.
class StepUpHeldMessage {
  StepUpHeldMessage({required this.expiresAt});

  String expiresAt;
}

/// Calls from Dart to the native Direct API client. Every call names its
/// client by the handle `open` returned, and fails as `CanopyHostApi`'s do.
/// Nothing here sends a request of its own: each call is the native client's
/// call of the same name.
@HostApi()
abstract class CanopyDirectHostApi {
  /// The handle of the native Direct API client for `configuration`, made the
  /// first time it is asked for. The calling engine receives its changes from
  /// then on.
  int open(DirectConfigurationMessage configuration);

  /// Whether this device can run a passkey: Android 9 and later through
  /// Credential Manager, iOS 16 and later through iCloud Keychain. Read from
  /// the device; it sends nothing and needs no client.
  bool deviceSupportsPasskeys();

  @async
  DirectSignInResultMessage start(int client, String? url);

  @async
  DirectAuthConfigMessage getConfig(int client);

  @async
  DirectAuthTextMessage getText(int client, String? language, String? form);

  @async
  DirectAuthThemeMessage getTheme(int client);

  @async
  String solveCaptcha(int client);

  @async
  SignInStepMessage signInWithPassword(
    int client,
    String email,
    String password,
    String? captchaToken,
    String? organization,
  );

  @async
  SignInStepMessage signInWithSsoRecoveryCode(
    int client,
    String email,
    String code,
  );

  @async
  SignInStepMessage signUp(
    int client,
    String email,
    String password,
    String? firstName,
    String? lastName,
    Map<String, SignupAnswerMessage>? profile,
    String? captchaToken,
    String? language,
  );

  @async
  void requestEmailCode(
    int client,
    String email,
    String? captchaToken,
    String? language,
  );

  @async
  SignInStepMessage signInWithEmailCode(
    int client,
    String email,
    String code,
    String? organization,
  );

  @async
  SignInStepMessage verifyMfaCode(
    int client,
    String challengeToken,
    MfaCodeFactorMessage factor,
    String code,
    bool? rememberDevice,
  );

  @async
  SignInStepMessage verifyMfaWebAuthn(
    int client,
    String challengeToken,
    bool? rememberDevice,
  );

  @async
  void sendMfaEmailCode(int client, String challengeToken, String? language);

  @async
  SignInStepMessage enrollTotp(
    int client,
    String enrollmentToken,
    String code,
    String? label,
  );

  @async
  SignInStepMessage enrollWebAuthn(
    int client,
    String enrollmentToken,
    String? label,
  );

  @async
  SignInStepMessage signInWithPasskey(int client, String? organization);

  @async
  SignInStepMessage completeProfile(
    int client,
    String completionToken,
    String? firstName,
    String? lastName,
    Map<String, SignupAnswerMessage>? profile,
  );

  @async
  SignInStepMessage switchOrganization(int client, String organizationId);

  @async
  void signOut(int client);

  @async
  void verifyEmail(int client, String token);

  @async
  void verifyEmailCode(int client, String email, String code);

  @async
  void resendVerificationEmail(int client, String email, String? language);

  @async
  EmailVerificationLinkMessage checkEmailVerificationLink(
    int client,
    String token,
  );

  @async
  void resendVerificationLink(int client, String token, String? language);

  @async
  void requestPasswordReset(int client, String email, String? language);

  @async
  void requestPasswordResetCode(int client, String email, String? language);

  @async
  PasswordResetLinkMessage checkPasswordResetLink(int client, String token);

  @async
  void resetPassword(int client, String token, String password);

  @async
  void resetPasswordWithCode(
    int client,
    String email,
    String code,
    String password,
  );

  @async
  String? getAccessToken(int client);

  @async
  void refresh(int client);

  @async
  DirectSnapshotMessage getSnapshot(int client);

  @async
  bool isSignedIn(int client);

  @async
  DirectIdentityMessage? getIdentity(int client);

  @async
  Map<String, Object?>? getAccessTokenClaims(int client);

  /// Every check of one Dart frame, asked of the native client at once and
  /// answered in order, as `CanopyHostApi.checkPermissions` is.
  @async
  List<CheckResultMessage> checkPermissions(
    int client,
    List<CheckMessage> checks,
  );

  @async
  PermissionStateMessage getPermissionState(int client, CheckMessage check);

  @async
  List<String> listPermissions(int client);

  @async
  List<OrganizationMessage> listOrganizations(int client);

  @async
  OrganizationsStateMessage getOrganizationsState(int client);

  @async
  InvitationInfoMessage getInvitation(int client, String token);

  @async
  AcceptedInvitationMessage acceptInvitation(
    int client,
    String token,
    String? firstName,
    String? lastName,
    Map<String, SignupAnswerMessage>? profile,
    String? password,
    String? language,
  );

  @async
  SsoRouteMessage resolveSso(int client, String email);

  @async
  String ssoSignInUrl(
    int client,
    String connectionId,
    SsoTypeMessage type,
    String returnUrl,
    String? organization,
    String? language,
  );

  @async
  String socialSignInUrl(
    int client,
    String provider,
    String returnUrl,
    String? organization,
    String? language,
  );

  @async
  DirectSignInResultMessage signInWithSso(
    int client,
    String connectionId,
    SsoTypeMessage type,
    String returnUrl,
    String? organization,
    String? language,
  );

  @async
  DirectSignInResultMessage signInWithSocial(
    int client,
    String provider,
    String returnUrl,
    String? organization,
    String? language,
  );

  // The signed-in person's own account.

  @async
  AccountProfileMessage getProfile(int client);

  /// `null` as an answer in `profile` clears it.
  @async
  AccountProfileMessage updateProfile(
    int client,
    String? firstName,
    String? lastName,
    Map<String, SignupAnswerMessage?>? profile,
    int version,
  );

  @async
  AccountSecurityMessage getSecurity(int client);

  @async
  void changePassword(int client, String currentPassword, String newPassword);

  @async
  void setPassword(int client, String newPassword);

  @async
  void requestEmailChange(
    int client,
    String newEmail,
    String? currentPassword,
    String? language,
  );

  @async
  void confirmEmailChange(int client, String code);

  @async
  AccountSessionPageMessage listSessions(int client, int? page, int? take);

  @async
  void revokeSession(int client, String id);

  @async
  int revokeOtherSessions(int client);

  @async
  void revokeAllSessions(int client);

  @async
  List<AccountFactorMessage> listMfaFactors(int client);

  @async
  TotpEnrollmentStartMessage startTotpEnrollment(int client);

  @async
  FactorEnrolledMessage verifyTotpEnrollment(
    int client,
    String enrollmentToken,
    String code,
    String label,
    String? language,
  );

  @async
  void removeMfaFactor(int client, String id, String? language);

  @async
  KeyEnrolledMessage addSecurityKey(int client, String label, String? language);

  @async
  KeyEnrolledMessage addSignInPasskey(
    int client,
    String label,
    String? language,
  );

  @async
  RecoveryCodesMessage regenerateRecoveryCodes(int client, String? language);

  @async
  List<TrustedDeviceMessage> listTrustedDevices(int client);

  @async
  void revokeTrustedDevice(int client, String id);

  @async
  void revokeAllTrustedDevices(int client);

  @async
  StepUpHeldMessage stepUpWithTotp(int client, String code);

  @async
  StepUpHeldMessage stepUpWithRecoveryCode(int client, String code);

  @async
  StepUpHeldMessage stepUpWithPassword(int client, String password);

  @async
  void sendStepUpEmailCode(int client, String? language);

  @async
  StepUpHeldMessage stepUpWithEmailCode(int client, String code);

  @async
  StepUpHeldMessage stepUpWithPasskey(int client);

  @async
  bool hasStepUp(int client);

  @async
  void clearStepUp(int client);

  @async
  List<LinkedAccountMessage> listLinkedAccounts(int client);

  @async
  void unlinkSocialAccount(int client, String id, String? currentPassword);

  @async
  String socialLinkUrl(
    int client,
    String provider,
    String returnUrl,
    String? currentPassword,
  );

  @async
  DirectSignInResultMessage linkSocialAccount(
    int client,
    String provider,
    String returnUrl,
    String? currentPassword,
  );
}

/// Calls from the native Direct API client to Dart.
@FlutterApi()
abstract class CanopyDirectFlutterApi {
  /// The session, a permission answer or the organizations changed;
  /// `snapshot` is the session now.
  void onChange(int client, DirectSnapshotMessage snapshot);

  /// The session ended on its own: Canopy refused a refresh, the person ended
  /// every session in the Environment, or Canopy refused a call because the
  /// session is over.
  void onSessionEnd(int client, ErrorMessage error);
}

/// Names to write as one "or" list.
class FormListMessage {
  FormListMessage({required this.names});

  List<String> names;
}

/// The values the sign-in form asks the device to write in one language,
/// each kind in its own list.
class FormFormatsMessage {
  FormFormatsMessage({
    required this.language,
    required this.orLists,
    required this.numbers,
    required this.days,
    required this.times,
  });

  /// The form's language, as the text read names it.
  String language;

  List<FormListMessage> orLists;

  List<double> numbers;

  /// Days, each as the milliseconds since 1970 to its midnight in UTC.
  List<int> days;

  /// Times, each as the milliseconds since 1970, written as medium dates in
  /// the device's time zone.
  List<int> times;
}

/// What the device wrote, in the order asked; `null` where it has no format
/// for the language.
class FormFormattedMessage {
  FormFormattedMessage({
    required this.orLists,
    required this.numbers,
    required this.days,
    required this.times,
  });

  List<String?> orLists;

  List<String?> numbers;

  List<String?> days;

  List<String?> times;
}

/// What the sign-in form hands to the system, and the device's own formats
/// for the form's language. None of these sends a request.
@HostApi()
abstract class CanopyFormHostApi {
  /// Opens `url` in the app that handles it; `false` when none does.
  @async
  bool openUrl(String url);

  /// Puts `text` on the clipboard as the Canopy SDK's own form does: on
  /// Android marked sensitive, so the system keeps it out of its preview,
  /// and on iOS on this device only, for ten minutes.
  void copy(String text);

  /// Offers `text` to the system's share sheet.
  @async
  void share(String text);

  /// Whether a secret (recovery codes, an authenticator app's key) is on the
  /// screen. While one is, the picture the system keeps of the app for its
  /// app switcher or Recents holds none: on iOS the app is covered from
  /// when it enters the background until it returns, and on Android 13 and
  /// later Recents takes no picture of it.
  void showingSecret(bool shown);

  /// Lists, numbers and days as the device writes them in a language:
  /// Android's ICU formats and iOS's Foundation formatters.
  FormFormattedMessage format(FormFormatsMessage request);
}
