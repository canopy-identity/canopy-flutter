package com.canopyio.flutter

// Each Direct API message written as the API writes the value it carries, member for member
// under the API's names, so a conformance case's expected result can be compared with what
// crossed the channel.

internal fun DirectAuthConfigMessage.caseJson(): Map<String, Any?> =
    linkedMapOf(
        "environment_id" to environmentId,
        "password_login_enabled" to passwordLoginEnabled,
        "email_otp_login_enabled" to emailOtpLoginEnabled,
        "passkey_login_enabled" to passkeyLoginEnabled,
        "native_passkeys_available" to nativePasskeysAvailable,
        "sso_login_enabled" to ssoLoginEnabled,
        "social_providers" to socialProviders.map { it.caseJson() },
        "allow_self_signup" to allowSelfSignup,
        "organizations_create_on_signup" to organizationsCreateOnSignup,
        "organizations_membership_required" to organizationsMembershipRequired,
        "require_captcha_login" to requireCaptchaLogin,
        "require_captcha_signup" to requireCaptchaSignup,
        "auth_links_base_url" to authLinksBaseUrl,
        "mfa_trusted_device_days" to mfaTrustedDeviceDays,
        "password_policy" to passwordPolicy.caseJson(),
        "branding" to branding.caseJson(),
        "signup_fields" to signupFields.map { it.caseJson() },
        "product_display_name" to productDisplayName,
        "languages" to languages,
        "default_language" to defaultLanguage,
    )

internal fun SocialProviderMessage.caseJson(): Map<String, Any?> =
    linkedMapOf(
        "slug" to slug,
        "kind" to kind,
        "display_name" to displayName,
    )

internal fun PasswordPolicyMessage.caseJson(): Map<String, Any?> =
    linkedMapOf(
        "min_length" to minLength,
        "max_length" to maxLength,
        "require_uppercase" to requireUppercase,
        "require_lowercase" to requireLowercase,
        "require_numbers" to requireNumbers,
        "require_special_char" to requireSpecialChar,
        "breach_check" to breachCheck,
    )

internal fun DirectAuthBrandingMessage.caseJson(): Map<String, Any?> =
    linkedMapOf(
        "product_name" to productName,
        "logo_url" to logoUrl,
        "logo_kind" to logoKind,
        "hosted_product_name" to hostedProductName,
        "hosted_logo" to hostedLogo,
        "logo_dark_url" to logoDarkUrl,
        "favicon_url" to faviconUrl,
        "color_scheme" to colorScheme,
        "primary_color" to primaryColor,
        "background_color" to backgroundColor,
        "text_color" to textColor,
        "surface_color" to surfaceColor,
        "primary_dark_color" to primaryDarkColor,
        "background_dark_color" to backgroundDarkColor,
        "text_dark_color" to textDarkColor,
        "surface_dark_color" to surfaceDarkColor,
        "layout" to layout,
        "background_style" to backgroundStyle,
        "gradient_start_color" to gradientStartColor,
        "gradient_end_color" to gradientEndColor,
        "gradient_start_dark_color" to gradientStartDarkColor,
        "gradient_end_dark_color" to gradientEndDarkColor,
        "background_image_url" to backgroundImageUrl,
        "background_image_dark_url" to backgroundImageDarkUrl,
        "panel_heading" to panelHeading,
        "panel_text" to panelText,
        "panel_image_url" to panelImageUrl,
        "panel_image_dark_url" to panelImageDarkUrl,
        "corner_radius" to cornerRadius,
        "card_style" to cardStyle,
        "card_shadow" to cardShadow,
        "heading_font" to headingFont,
        "body_font" to bodyFont,
        "support_url" to supportUrl,
        "terms_url" to termsUrl,
        "privacy_url" to privacyUrl,
        "notice_html" to noticeHtml,
        "footer_html" to footerHtml,
        "attribution" to attribution,
    )

internal fun SignupFieldMessage.caseJson(): Map<String, Any?> =
    linkedMapOf(
        "key" to key,
        "type" to type,
        "required" to required,
        "label" to label,
        "help_text" to helpText,
        "person_can_see" to personCanSee,
        "person_can_edit" to personCanEdit,
        "choices" to choices?.map { it.caseJson() },
        "max_length" to maxLength,
        "min" to min,
        "max" to max,
        "pattern" to pattern,
        "pattern_message" to patternMessage,
    )

internal fun SignupFieldChoiceMessage.caseJson(): Map<String, Any?> =
    linkedMapOf(
        "value" to value,
        "label" to label,
    )

internal fun DirectAuthTextMessage.caseJson(): Map<String, Any?> =
    linkedMapOf(
        "language" to language,
        "direction" to direction,
        "texts" to texts,
        "refusals" to refusals,
    )

internal fun DirectAuthThemeMessage.caseJson(): Map<String, Any?> =
    linkedMapOf(
        "color_scheme" to colorScheme,
        "light" to light.caseJson(),
        "dark" to dark.caseJson(),
        "radius" to radius.caseJson(),
        "card" to card.caseJson(),
        "fonts" to fonts.caseJson(),
        "brand" to brand?.caseJson(),
        "metrics" to metrics.caseJson(),
    )

internal fun DirectAuthThemeColorsMessage.caseJson(): Map<String, Any?> =
    linkedMapOf(
        "background" to background,
        "footer" to footer,
        "surface" to surface,
        "surface_2" to surface2,
        "surface_3" to surface3,
        "field_background" to fieldBackground,
        "text" to text,
        "text_secondary" to textSecondary,
        "text_muted" to textMuted,
        "line" to line,
        "field_border" to fieldBorder,
        "button" to button,
        "button_text" to buttonText,
        "button_hover" to buttonHover,
        "link" to link,
        "focus" to focus,
        "tint" to tint,
        "tint_strong" to tintStrong,
        "error" to error,
        "danger_button" to dangerButton,
        "danger_button_text" to dangerButtonText,
        "status" to status.caseJson(),
    )

internal fun DirectAuthThemeStatusesMessage.caseJson(): Map<String, Any?> =
    linkedMapOf(
        "red" to red.caseJson(),
        "green" to green.caseJson(),
        "amber" to amber.caseJson(),
    )

internal fun DirectAuthThemeStatusMessage.caseJson(): Map<String, Any?> =
    linkedMapOf(
        "accent" to accent,
        "tint" to tint,
        "line" to line,
        "ink" to ink,
    )

internal fun DirectAuthThemeRadiusMessage.caseJson(): Map<String, Any?> =
    linkedMapOf(
        "card" to card,
        "mark" to mark,
        "panel" to panel,
        "icon" to icon,
        "control" to control,
    )

internal fun DirectAuthThemeCardMessage.caseJson(): Map<String, Any?> =
    linkedMapOf(
        "bordered" to bordered,
        "border_width" to borderWidth,
        "shadow" to shadow.map { it.caseJson() },
    )

internal fun DirectAuthThemeShadowLayerMessage.caseJson(): Map<String, Any?> =
    linkedMapOf(
        "x" to x,
        "y" to y,
        "blur" to blur,
        "spread" to spread,
        "color" to color,
        "opacity" to opacity,
    )

internal fun DirectAuthThemeFontsMessage.caseJson(): Map<String, Any?> =
    linkedMapOf(
        "body" to body?.caseJson(),
        "heading" to heading?.caseJson(),
    )

internal fun DirectAuthThemeFontMessage.caseJson(): Map<String, Any?> =
    linkedMapOf(
        "family" to family,
        "kind" to kind,
    )

internal fun DirectAuthThemeBrandMessage.caseJson(): Map<String, Any?> =
    linkedMapOf(
        "logo" to logo?.caseJson(),
        "name" to name,
    )

internal fun DirectAuthThemeLogoMessage.caseJson(): Map<String, Any?> =
    linkedMapOf(
        "kind" to kind,
        "url" to url,
        "dark_url" to darkUrl,
        "alt" to alt,
    )

internal fun DirectAuthThemeMetricsMessage.caseJson(): Map<String, Any?> =
    linkedMapOf(
        "text" to text.caseJson(),
        "card" to card.caseJson(),
        "brand" to brand.caseJson(),
        "heading" to heading.caseJson(),
        "spacing" to spacing.caseJson(),
        "fields" to fields.caseJson(),
        "buttons" to buttons.caseJson(),
        "links" to links.caseJson(),
        "alerts" to alerts.caseJson(),
        "checkbox" to checkbox.caseJson(),
        "method_rows" to methodRows.caseJson(),
        "codes" to codes.caseJson(),
        "qr" to qr.caseJson(),
        "tabs" to tabs.caseJson(),
        "footer" to footer.caseJson(),
        "compact" to compact.caseJson(),
    )

internal fun DirectAuthThemeTextMetricsMessage.caseJson(): Map<String, Any?> =
    linkedMapOf(
        "font_size" to fontSize,
        "line_height" to lineHeight,
    )

internal fun DirectAuthThemeCardMetricsMessage.caseJson(): Map<String, Any?> =
    linkedMapOf(
        "padding_top" to paddingTop,
        "padding_inline" to paddingInline,
        "padding_bottom" to paddingBottom,
        "max_width" to maxWidth,
        "wide_max_width" to wideMaxWidth,
        "column_gap" to columnGap,
        "page_padding_block" to pagePaddingBlock,
        "page_padding_inline" to pagePaddingInline,
    )

internal fun DirectAuthThemeBrandMetricsMessage.caseJson(): Map<String, Any?> =
    linkedMapOf(
        "margin_bottom" to marginBottom,
        "logo_max_height" to logoMaxHeight,
        "logo_max_width" to logoMaxWidth,
        "icon_size" to iconSize,
        "icon_gap" to iconGap,
        "wordmark_font_size" to wordmarkFontSize,
        "wordmark_font_weight" to wordmarkFontWeight,
        "wordmark_letter_spacing" to wordmarkLetterSpacing,
    )

internal fun DirectAuthThemeHeadingMetricsMessage.caseJson(): Map<String, Any?> =
    linkedMapOf(
        "font_size" to fontSize,
        "font_weight" to fontWeight,
        "line_height" to lineHeight,
        "letter_spacing" to letterSpacing,
        "subtitle_gap" to subtitleGap,
        "mark_size" to markSize,
        "mark_icon_size" to markIconSize,
        "mark_gap" to markGap,
        "context_font_size" to contextFontSize,
        "context_gap" to contextGap,
    )

internal fun DirectAuthThemeSpacingMetricsMessage.caseJson(): Map<String, Any?> =
    linkedMapOf(
        "body_gap" to bodyGap,
        "field_gap" to fieldGap,
        "alert_gap" to alertGap,
        "alert_body_gap" to alertBodyGap,
    )

internal fun DirectAuthThemeFieldsMetricsMessage.caseJson(): Map<String, Any?> =
    linkedMapOf(
        "label_font_size" to labelFontSize,
        "label_font_weight" to labelFontWeight,
        "label_gap" to labelGap,
        "height" to height,
        "border_width" to borderWidth,
        "padding_block" to paddingBlock,
        "padding_inline" to paddingInline,
        "font_size" to fontSize,
        "code_letter_spacing" to codeLetterSpacing,
        "focus_ring_width" to focusRingWidth,
        "focus_halo_width" to focusHaloWidth,
        "hint_font_size" to hintFontSize,
        "hint_gap" to hintGap,
        "error_font_size" to errorFontSize,
        "error_font_weight" to errorFontWeight,
        "error_gap" to errorGap,
        "error_icon_size" to errorIconSize,
        "pair_gap" to pairGap,
        "pair_columns" to pairColumns,
    )

internal fun DirectAuthThemeButtonsMetricsMessage.caseJson(): Map<String, Any?> =
    linkedMapOf(
        "height" to height,
        "padding_block" to paddingBlock,
        "padding_inline" to paddingInline,
        "font_size" to fontSize,
        "font_weight" to fontWeight,
        "gap" to gap,
        "icon_size" to iconSize,
        "border_width" to borderWidth,
        "small_height" to smallHeight,
        "small_padding_block" to smallPaddingBlock,
        "small_padding_inline" to smallPaddingInline,
        "small_font_size" to smallFontSize,
        "social_gap" to socialGap,
        "social_icon_size" to socialIconSize,
        "social_icon_gap" to socialIconGap,
        "actions_gap" to actionsGap,
    )

internal fun DirectAuthThemeLinksMetricsMessage.caseJson(): Map<String, Any?> =
    linkedMapOf(
        "font_size" to fontSize,
        "font_weight" to fontWeight,
        "gap" to gap,
        "underline_offset" to underlineOffset,
        "underline_thickness" to underlineThickness,
        "divider_font_size" to dividerFontSize,
        "divider_gap" to dividerGap,
    )

internal fun DirectAuthThemeAlertsMetricsMessage.caseJson(): Map<String, Any?> =
    linkedMapOf(
        "padding_block" to paddingBlock,
        "padding_inline" to paddingInline,
        "font_size" to fontSize,
        "line_height" to lineHeight,
        "gap" to gap,
        "icon_size" to iconSize,
        "title_font_weight" to titleFontWeight,
    )

internal fun DirectAuthThemeCheckboxMetricsMessage.caseJson(): Map<String, Any?> =
    linkedMapOf(
        "size" to size,
        "gap" to gap,
        "font_size" to fontSize,
    )

internal fun DirectAuthThemeMethodRowsMetricsMessage.caseJson(): Map<String, Any?> =
    linkedMapOf(
        "gap" to gap,
        "min_height" to minHeight,
        "padding_block" to paddingBlock,
        "padding_inline" to paddingInline,
        "content_gap" to contentGap,
        "icon_size" to iconSize,
        "icon_glyph_size" to iconGlyphSize,
        "title_font_size" to titleFontSize,
        "title_font_weight" to titleFontWeight,
        "detail_font_size" to detailFontSize,
    )

internal fun DirectAuthThemeCodesMetricsMessage.caseJson(): Map<String, Any?> =
    linkedMapOf(
        "columns" to columns,
        "font_size" to fontSize,
        "row_gap" to rowGap,
        "column_gap" to columnGap,
        "padding_block" to paddingBlock,
        "padding_inline" to paddingInline,
        "key_font_size" to keyFontSize,
        "key_letter_spacing" to keyLetterSpacing,
        "key_padding_block" to keyPaddingBlock,
        "key_padding_inline" to keyPaddingInline,
    )

internal fun DirectAuthThemeQrMetricsMessage.caseJson(): Map<String, Any?> =
    linkedMapOf(
        "background" to background,
        "size" to size,
        "gap" to gap,
    )

internal fun DirectAuthThemeTabsMetricsMessage.caseJson(): Map<String, Any?> =
    linkedMapOf(
        "margin_top" to marginTop,
        "padding" to padding,
        "gap" to gap,
        "min_height" to minHeight,
        "font_size" to fontSize,
        "font_weight" to fontWeight,
    )

internal fun DirectAuthThemeFooterMetricsMessage.caseJson(): Map<String, Any?> =
    linkedMapOf(
        "font_size" to fontSize,
        "row_gap" to rowGap,
        "column_gap" to columnGap,
        "attribution_size" to attributionSize,
    )

internal fun DirectAuthThemeCompactMetricsMessage.caseJson(): Map<String, Any?> =
    linkedMapOf(
        "breakpoint" to breakpoint,
        "card_shadow" to cardShadow.map { it.caseJson() },
        "page_padding_bottom" to pagePaddingBottom,
        "column_gap" to columnGap,
        "card_radius" to cardRadius,
        "card_border_width" to cardBorderWidth,
        "card_border_bottom_width" to cardBorderBottomWidth,
        "card_padding_top" to cardPaddingTop,
        "card_padding_inline" to cardPaddingInline,
        "card_padding_bottom" to cardPaddingBottom,
        "heading_font_size" to headingFontSize,
        "field_pair_columns" to fieldPairColumns,
        "codes_columns" to codesColumns,
        "codes_font_size" to codesFontSize,
        "codes_letter_spacing" to codesLetterSpacing,
        "codes_padding" to codesPadding,
    )

internal fun EmailVerificationLinkMessage.caseJson(): Map<String, Any?> =
    linkedMapOf(
        "state" to state,
    )

internal fun PasswordResetLinkMessage.caseJson(): Map<String, Any?> =
    linkedMapOf(
        "state" to state,
    )

internal fun InvitationInfoMessage.caseJson(): Map<String, Any?> =
    linkedMapOf(
        "email" to email,
        "intent" to intent,
        "organization_name" to organizationName,
        "node_name" to nodeName,
        "role_name" to roleName,
        "effective_from" to effectiveFrom,
        "effective_to" to effectiveTo,
        "inviter_name" to inviterName,
        "proof_methods" to proofMethods,
        "first_name" to firstName,
        "last_name" to lastName,
        "app_name" to appName,
        "inviter_email" to inviterEmail,
        "sso_available" to ssoAvailable,
        "existing_login" to existingLogin,
        "requires_sso" to requiresSso,
        "signup_fields" to signupFields?.map { it.caseJson() },
        "signed_in_as_invitee" to signedInAsInvitee,
    )

internal fun AcceptedInvitationMessage.caseJson(): Map<String, Any?> =
    linkedMapOf(
        "intent" to intent,
        "app_name" to appName,
        "organization_name" to organizationName,
        "node_name" to nodeName,
        "role_name" to roleName,
        "effective_from" to effectiveFrom,
        "already_member" to alreadyMember,
    )

internal fun SsoRouteMessage.caseJson(): Map<String, Any?> =
    linkedMapOf(
        "sso_available" to ssoAvailable,
        "connection_id" to connectionId,
        "type" to type,
        "allowed_methods" to allowedMethods,
    )

internal fun LinkedAccountMessage.caseJson(): Map<String, Any?> =
    linkedMapOf(
        "id" to id,
        "label" to label,
        "slug" to slug,
        "kind" to kind,
        "email" to email,
        "linked_at" to linkedAt,
        "last_used_at" to lastUsedAt,
    )

internal fun DirectIdentityMessage.caseJson(): Map<String, Any?> =
    linkedMapOf(
        "id" to id,
        "email" to email,
        "first_name" to firstName,
        "last_name" to lastName,
    )

internal fun MfaEnrollmentTotpMessage.caseJson(): Map<String, Any?> =
    linkedMapOf(
        "otpauth_uri" to otpauthUri,
        "manual_entry_key" to manualEntryKey,
    )

internal fun SignupFieldProblemMessage.caseJson(): Map<String, Any?> =
    linkedMapOf(
        "key" to key,
        "code" to code,
        "max_length" to maxLength,
        "min" to min,
        "max" to max,
        "message" to message,
    )
