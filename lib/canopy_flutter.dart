/// The Canopy SDK for Flutter, on iOS and Android: sign a person in through
/// Canopy's hosted login, or through the Direct API from your own form, hold
/// their session, and check their permissions, over Canopy's native SDK for
/// each platform.
///
/// Start with [CanopyClient], hand it down the tree with [CanopyScope], and
/// gate what a screen shows with [CanopySignedIn], [CanopySignedOut] and
/// [CanopyCan]. An app that draws its own sign-in form uses
/// [CanopyDirectClient].
library;

import 'src/client.dart';
import 'src/direct_client.dart';
import 'src/widgets.dart';

export 'src/client.dart';
export 'src/direct_account_types.dart'
    show
        CanopyAccountFactor,
        CanopyAccountProfile,
        CanopyAccountSecurity,
        CanopyAccountSession,
        CanopyAccountSessionPage,
        CanopyEnrolledFactor,
        CanopyFactorEnrolled,
        CanopyFactorType,
        CanopyKeyEnrolled,
        CanopyLinkableSocialProvider,
        CanopyPageInfo,
        CanopyRecoveryCodes,
        CanopySecondFactorKind,
        CanopyStepUpHeld,
        CanopyStepUpProof,
        CanopyTotpEnrollmentStart,
        CanopyTrustedDevice;
export 'src/direct_api_types.dart'
    show
        CanopyAcceptedInvitation,
        CanopyBackgroundStyle,
        CanopyBrandingLayout,
        CanopyCardShadow,
        CanopyCardStyle,
        CanopyColorScheme,
        CanopyCornerRadius,
        CanopyDirectAuthBranding,
        CanopyDirectAuthConfig,
        CanopyDirectAuthText,
        CanopyDirectAuthTheme,
        CanopyDirectAuthThemeAlertsMetrics,
        CanopyDirectAuthThemeBrand,
        CanopyDirectAuthThemeBrandMetrics,
        CanopyDirectAuthThemeButtonsMetrics,
        CanopyDirectAuthThemeCard,
        CanopyDirectAuthThemeCardMetrics,
        CanopyDirectAuthThemeCheckboxMetrics,
        CanopyDirectAuthThemeCodesMetrics,
        CanopyDirectAuthThemeColors,
        CanopyDirectAuthThemeCompactMetrics,
        CanopyDirectAuthThemeFieldsMetrics,
        CanopyDirectAuthThemeFont,
        CanopyDirectAuthThemeFonts,
        CanopyDirectAuthThemeFooterMetrics,
        CanopyDirectAuthThemeHeadingMetrics,
        CanopyDirectAuthThemeLinksMetrics,
        CanopyDirectAuthThemeLogo,
        CanopyDirectAuthThemeMethodRowsMetrics,
        CanopyDirectAuthThemeMetrics,
        CanopyDirectAuthThemeQrMetrics,
        CanopyDirectAuthThemeRadius,
        CanopyDirectAuthThemeShadowLayer,
        CanopyDirectAuthThemeSpacingMetrics,
        CanopyDirectAuthThemeStatus,
        CanopyDirectAuthThemeStatuses,
        CanopyDirectAuthThemeTabsMetrics,
        CanopyDirectAuthThemeTextMetrics,
        CanopyDirectIdentity,
        CanopyEmailVerificationLink,
        CanopyEmailVerificationLinkState,
        CanopyFontKind,
        CanopyHostedLogo,
        CanopyHostedProductName,
        CanopyInvitationInfo,
        CanopyInvitationIntent,
        CanopyInvitationProofMethod,
        CanopyLinkedAccount,
        CanopyLogoKind,
        CanopyMfaEnrollmentTotp,
        CanopyPasswordPolicy,
        CanopyPasswordResetLink,
        CanopyPasswordResetLinkState,
        CanopySignupField,
        CanopySignupFieldChoice,
        CanopySignupFieldProblem,
        CanopySignupFieldProblemCode,
        CanopySignupFieldType,
        CanopySocialProvider,
        CanopySocialProviderKind,
        CanopySsoRoute,
        CanopyTextDirection;
export 'src/direct_client.dart';
export 'src/direct_types.dart'
    show
        CanopyDirectLinked,
        CanopyDirectSessionSnapshot,
        CanopyDirectSignInFailed,
        CanopyDirectSignInResult,
        CanopyDirectSignInStep,
        CanopyDirectSignedOut,
        CanopyEmbeddedForm,
        CanopyMfaCodeFactor,
        CanopyMfaEnrollmentRequiredStep,
        CanopyMfaRequiredStep,
        CanopyProfileCompletionRequiredStep,
        CanopySignInStep,
        CanopySignedInStep,
        CanopySignupAnswer,
        CanopySignupFlag,
        CanopySignupNumber,
        CanopySignupText,
        CanopySsoType,
        CanopyVerifyEmailStep;
export 'src/errors.dart' hide exceptionOf, longestRetryAfter, retryAfterOf;
export 'src/form/appearance.dart'
    show CanopyColorPair, CanopyFormAppearance, CanopyFormAppearanceScope;
export 'src/form/canopy_account.dart' show CanopyAccount;
export 'src/form/canopy_account_types.dart'
    show
        CanopyAccountOptions,
        CanopyAccountOutcome,
        CanopyAccountScreen,
        CanopyAccountStart;
export 'src/form/canopy_sign_in.dart' show CanopySignIn;
export 'src/form/resolved_theme.dart' show CanopyFormLayout;
export 'src/form/sign_in_types.dart'
    show
        CanopySignInOptions,
        CanopySignInOutcome,
        CanopySignInOutcomeCancelled,
        CanopySignInOutcomeFailed,
        CanopySignInOutcomeSignedIn,
        CanopySignInScreen,
        CanopySignInStart,
        CanopySignInStartLink,
        CanopySignInStartSignIn,
        CanopySignInStartSignUp;
export 'src/types.dart'
    show
        CanopyAccessTokenClaims,
        CanopyIdTokenClaims,
        CanopyOrganization,
        CanopyOrganizationRole,
        CanopyOrganizationsFailed,
        CanopyOrganizationsLoaded,
        CanopyOrganizationsLoading,
        CanopyOrganizationsState,
        CanopyPermissionAllowed,
        CanopyPermissionCheck,
        CanopyPermissionDenied,
        CanopyPermissionFailed,
        CanopyPermissionLoading,
        CanopyPermissionState,
        CanopyPrompt,
        CanopySessionSnapshot,
        CanopySessionStatus;
export 'src/version.dart';
export 'src/widgets.dart';
