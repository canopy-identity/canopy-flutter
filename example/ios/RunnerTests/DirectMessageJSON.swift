import Foundation

@testable import canopy_flutter

// Each Direct API message written as the API writes the value it carries, member for member
// under the API's names (`NSNull` for an absent one), so a conformance case's expected result
// can be compared with what crossed the channel.

extension DirectAuthConfigMessage {
  var caseJSON: [String: Any] {
    var json: [String: Any] = [:]

    json["environment_id"] = environmentId
    json["password_login_enabled"] = passwordLoginEnabled
    json["email_otp_login_enabled"] = emailOtpLoginEnabled
    json["passkey_login_enabled"] = passkeyLoginEnabled
    json["native_passkeys_available"] = nativePasskeysAvailable
    json["sso_login_enabled"] = ssoLoginEnabled
    json["social_providers"] = socialProviders.map(\.caseJSON)
    json["allow_self_signup"] = allowSelfSignup
    json["organizations_create_on_signup"] = organizationsCreateOnSignup
    json["organizations_membership_required"] = organizationsMembershipRequired
    json["require_captcha_login"] = requireCaptchaLogin
    json["require_captcha_signup"] = requireCaptchaSignup
    json["auth_links_base_url"] = authLinksBaseUrl as Any? ?? NSNull()
    json["mfa_trusted_device_days"] = mfaTrustedDeviceDays
    json["password_policy"] = passwordPolicy.caseJSON
    json["branding"] = branding.caseJSON
    json["signup_fields"] = signupFields.map(\.caseJSON)
    json["product_display_name"] = productDisplayName
    json["languages"] = languages
    json["default_language"] = defaultLanguage

    return json
  }
}

extension SocialProviderMessage {
  var caseJSON: [String: Any] {
    var json: [String: Any] = [:]

    json["slug"] = slug
    json["kind"] = kind
    json["display_name"] = displayName

    return json
  }
}

extension PasswordPolicyMessage {
  var caseJSON: [String: Any] {
    var json: [String: Any] = [:]

    json["min_length"] = minLength
    json["max_length"] = maxLength
    json["require_uppercase"] = requireUppercase
    json["require_lowercase"] = requireLowercase
    json["require_numbers"] = requireNumbers
    json["require_special_char"] = requireSpecialChar
    json["breach_check"] = breachCheck

    return json
  }
}

extension DirectAuthBrandingMessage {
  var caseJSON: [String: Any] {
    var json: [String: Any] = [:]

    json["product_name"] = productName as Any? ?? NSNull()
    json["logo_url"] = logoUrl as Any? ?? NSNull()
    json["logo_kind"] = logoKind
    json["hosted_product_name"] = hostedProductName
    json["hosted_logo"] = hostedLogo
    json["logo_dark_url"] = logoDarkUrl as Any? ?? NSNull()
    json["favicon_url"] = faviconUrl as Any? ?? NSNull()
    json["color_scheme"] = colorScheme
    json["primary_color"] = primaryColor
    json["background_color"] = backgroundColor as Any? ?? NSNull()
    json["text_color"] = textColor as Any? ?? NSNull()
    json["surface_color"] = surfaceColor as Any? ?? NSNull()
    json["primary_dark_color"] = primaryDarkColor as Any? ?? NSNull()
    json["background_dark_color"] = backgroundDarkColor as Any? ?? NSNull()
    json["text_dark_color"] = textDarkColor as Any? ?? NSNull()
    json["surface_dark_color"] = surfaceDarkColor as Any? ?? NSNull()
    json["layout"] = layout
    json["background_style"] = backgroundStyle
    json["gradient_start_color"] = gradientStartColor as Any? ?? NSNull()
    json["gradient_end_color"] = gradientEndColor as Any? ?? NSNull()
    json["gradient_start_dark_color"] = gradientStartDarkColor as Any? ?? NSNull()
    json["gradient_end_dark_color"] = gradientEndDarkColor as Any? ?? NSNull()
    json["background_image_url"] = backgroundImageUrl as Any? ?? NSNull()
    json["background_image_dark_url"] = backgroundImageDarkUrl as Any? ?? NSNull()
    json["panel_heading"] = panelHeading as Any? ?? NSNull()
    json["panel_text"] = panelText as Any? ?? NSNull()
    json["panel_image_url"] = panelImageUrl as Any? ?? NSNull()
    json["panel_image_dark_url"] = panelImageDarkUrl as Any? ?? NSNull()
    json["corner_radius"] = cornerRadius
    json["card_style"] = cardStyle
    json["card_shadow"] = cardShadow
    json["heading_font"] = headingFont as Any? ?? NSNull()
    json["body_font"] = bodyFont as Any? ?? NSNull()
    json["support_url"] = supportUrl as Any? ?? NSNull()
    json["terms_url"] = termsUrl as Any? ?? NSNull()
    json["privacy_url"] = privacyUrl as Any? ?? NSNull()
    json["notice_html"] = noticeHtml as Any? ?? NSNull()
    json["footer_html"] = footerHtml as Any? ?? NSNull()
    json["attribution"] = attribution

    return json
  }
}

extension SignupFieldMessage {
  var caseJSON: [String: Any] {
    var json: [String: Any] = [:]

    json["key"] = key
    json["type"] = type
    json["required"] = required
    json["label"] = label as Any? ?? NSNull()
    json["help_text"] = helpText as Any? ?? NSNull()
    json["person_can_see"] = personCanSee as Any? ?? NSNull()
    json["person_can_edit"] = personCanEdit as Any? ?? NSNull()
    json["choices"] = choices?.map(\.caseJSON) ?? NSNull()
    json["max_length"] = maxLength as Any? ?? NSNull()
    json["min"] = min as Any? ?? NSNull()
    json["max"] = max as Any? ?? NSNull()
    json["pattern"] = pattern as Any? ?? NSNull()
    json["pattern_message"] = patternMessage as Any? ?? NSNull()

    return json
  }
}

extension SignupFieldChoiceMessage {
  var caseJSON: [String: Any] {
    var json: [String: Any] = [:]

    json["value"] = value
    json["label"] = label

    return json
  }
}

extension DirectAuthTextMessage {
  var caseJSON: [String: Any] {
    var json: [String: Any] = [:]

    json["language"] = language
    json["direction"] = direction
    json["texts"] = texts
    json["refusals"] = refusals

    return json
  }
}

extension DirectAuthThemeMessage {
  var caseJSON: [String: Any] {
    var json: [String: Any] = [:]

    json["color_scheme"] = colorScheme
    json["light"] = light.caseJSON
    json["dark"] = dark.caseJSON
    json["radius"] = radius.caseJSON
    json["card"] = card.caseJSON
    json["fonts"] = fonts.caseJSON
    json["brand"] = brand?.caseJSON ?? NSNull()
    json["metrics"] = metrics.caseJSON

    return json
  }
}

extension DirectAuthThemeColorsMessage {
  var caseJSON: [String: Any] {
    var json: [String: Any] = [:]

    json["background"] = background
    json["footer"] = footer
    json["surface"] = surface
    json["surface_2"] = surface2
    json["surface_3"] = surface3
    json["field_background"] = fieldBackground
    json["text"] = text
    json["text_secondary"] = textSecondary
    json["text_muted"] = textMuted
    json["line"] = line
    json["field_border"] = fieldBorder
    json["button"] = button
    json["button_text"] = buttonText
    json["button_hover"] = buttonHover
    json["link"] = link
    json["focus"] = focus
    json["tint"] = tint
    json["tint_strong"] = tintStrong
    json["error"] = error
    json["danger_button"] = dangerButton
    json["danger_button_text"] = dangerButtonText
    json["status"] = status.caseJSON

    return json
  }
}

extension DirectAuthThemeStatusesMessage {
  var caseJSON: [String: Any] {
    var json: [String: Any] = [:]

    json["red"] = red.caseJSON
    json["green"] = green.caseJSON
    json["amber"] = amber.caseJSON

    return json
  }
}

extension DirectAuthThemeStatusMessage {
  var caseJSON: [String: Any] {
    var json: [String: Any] = [:]

    json["accent"] = accent
    json["tint"] = tint
    json["line"] = line
    json["ink"] = ink

    return json
  }
}

extension DirectAuthThemeRadiusMessage {
  var caseJSON: [String: Any] {
    var json: [String: Any] = [:]

    json["card"] = card
    json["mark"] = mark
    json["panel"] = panel
    json["icon"] = icon
    json["control"] = control

    return json
  }
}

extension DirectAuthThemeCardMessage {
  var caseJSON: [String: Any] {
    var json: [String: Any] = [:]

    json["bordered"] = bordered
    json["border_width"] = borderWidth
    json["shadow"] = shadow.map(\.caseJSON)

    return json
  }
}

extension DirectAuthThemeShadowLayerMessage {
  var caseJSON: [String: Any] {
    var json: [String: Any] = [:]

    json["x"] = x
    json["y"] = y
    json["blur"] = blur
    json["spread"] = spread
    json["color"] = color
    json["opacity"] = opacity

    return json
  }
}

extension DirectAuthThemeFontsMessage {
  var caseJSON: [String: Any] {
    var json: [String: Any] = [:]

    json["body"] = body?.caseJSON ?? NSNull()
    json["heading"] = heading?.caseJSON ?? NSNull()

    return json
  }
}

extension DirectAuthThemeFontMessage {
  var caseJSON: [String: Any] {
    var json: [String: Any] = [:]

    json["family"] = family
    json["kind"] = kind

    return json
  }
}

extension DirectAuthThemeBrandMessage {
  var caseJSON: [String: Any] {
    var json: [String: Any] = [:]

    json["logo"] = logo?.caseJSON ?? NSNull()
    json["name"] = name as Any? ?? NSNull()

    return json
  }
}

extension DirectAuthThemeLogoMessage {
  var caseJSON: [String: Any] {
    var json: [String: Any] = [:]

    json["kind"] = kind
    json["url"] = url
    json["dark_url"] = darkUrl
    json["alt"] = alt

    return json
  }
}

extension DirectAuthThemeMetricsMessage {
  var caseJSON: [String: Any] {
    var json: [String: Any] = [:]

    json["text"] = text.caseJSON
    json["card"] = card.caseJSON
    json["brand"] = brand.caseJSON
    json["heading"] = heading.caseJSON
    json["spacing"] = spacing.caseJSON
    json["fields"] = fields.caseJSON
    json["buttons"] = buttons.caseJSON
    json["links"] = links.caseJSON
    json["alerts"] = alerts.caseJSON
    json["checkbox"] = checkbox.caseJSON
    json["method_rows"] = methodRows.caseJSON
    json["codes"] = codes.caseJSON
    json["qr"] = qr.caseJSON
    json["tabs"] = tabs.caseJSON
    json["footer"] = footer.caseJSON
    json["compact"] = compact.caseJSON

    return json
  }
}

extension DirectAuthThemeTextMetricsMessage {
  var caseJSON: [String: Any] {
    var json: [String: Any] = [:]

    json["font_size"] = fontSize
    json["line_height"] = lineHeight

    return json
  }
}

extension DirectAuthThemeCardMetricsMessage {
  var caseJSON: [String: Any] {
    var json: [String: Any] = [:]

    json["padding_top"] = paddingTop
    json["padding_inline"] = paddingInline
    json["padding_bottom"] = paddingBottom
    json["max_width"] = maxWidth
    json["wide_max_width"] = wideMaxWidth
    json["column_gap"] = columnGap
    json["page_padding_block"] = pagePaddingBlock
    json["page_padding_inline"] = pagePaddingInline

    return json
  }
}

extension DirectAuthThemeBrandMetricsMessage {
  var caseJSON: [String: Any] {
    var json: [String: Any] = [:]

    json["margin_bottom"] = marginBottom
    json["logo_max_height"] = logoMaxHeight
    json["logo_max_width"] = logoMaxWidth
    json["icon_size"] = iconSize
    json["icon_gap"] = iconGap
    json["wordmark_font_size"] = wordmarkFontSize
    json["wordmark_font_weight"] = wordmarkFontWeight
    json["wordmark_letter_spacing"] = wordmarkLetterSpacing

    return json
  }
}

extension DirectAuthThemeHeadingMetricsMessage {
  var caseJSON: [String: Any] {
    var json: [String: Any] = [:]

    json["font_size"] = fontSize
    json["font_weight"] = fontWeight
    json["line_height"] = lineHeight
    json["letter_spacing"] = letterSpacing
    json["subtitle_gap"] = subtitleGap
    json["mark_size"] = markSize
    json["mark_icon_size"] = markIconSize
    json["mark_gap"] = markGap
    json["context_font_size"] = contextFontSize
    json["context_gap"] = contextGap

    return json
  }
}

extension DirectAuthThemeSpacingMetricsMessage {
  var caseJSON: [String: Any] {
    var json: [String: Any] = [:]

    json["body_gap"] = bodyGap
    json["field_gap"] = fieldGap
    json["alert_gap"] = alertGap
    json["alert_body_gap"] = alertBodyGap

    return json
  }
}

extension DirectAuthThemeFieldsMetricsMessage {
  var caseJSON: [String: Any] {
    var json: [String: Any] = [:]

    json["label_font_size"] = labelFontSize
    json["label_font_weight"] = labelFontWeight
    json["label_gap"] = labelGap
    json["height"] = height
    json["border_width"] = borderWidth
    json["padding_block"] = paddingBlock
    json["padding_inline"] = paddingInline
    json["font_size"] = fontSize
    json["code_letter_spacing"] = codeLetterSpacing
    json["focus_ring_width"] = focusRingWidth
    json["focus_halo_width"] = focusHaloWidth
    json["hint_font_size"] = hintFontSize
    json["hint_gap"] = hintGap
    json["error_font_size"] = errorFontSize
    json["error_font_weight"] = errorFontWeight
    json["error_gap"] = errorGap
    json["error_icon_size"] = errorIconSize
    json["pair_gap"] = pairGap
    json["pair_columns"] = pairColumns

    return json
  }
}

extension DirectAuthThemeButtonsMetricsMessage {
  var caseJSON: [String: Any] {
    var json: [String: Any] = [:]

    json["height"] = height
    json["padding_block"] = paddingBlock
    json["padding_inline"] = paddingInline
    json["font_size"] = fontSize
    json["font_weight"] = fontWeight
    json["gap"] = gap
    json["icon_size"] = iconSize
    json["border_width"] = borderWidth
    json["small_height"] = smallHeight
    json["small_padding_block"] = smallPaddingBlock
    json["small_padding_inline"] = smallPaddingInline
    json["small_font_size"] = smallFontSize
    json["social_gap"] = socialGap
    json["social_icon_size"] = socialIconSize
    json["social_icon_gap"] = socialIconGap
    json["actions_gap"] = actionsGap

    return json
  }
}

extension DirectAuthThemeLinksMetricsMessage {
  var caseJSON: [String: Any] {
    var json: [String: Any] = [:]

    json["font_size"] = fontSize
    json["font_weight"] = fontWeight
    json["gap"] = gap
    json["underline_offset"] = underlineOffset
    json["underline_thickness"] = underlineThickness
    json["divider_font_size"] = dividerFontSize
    json["divider_gap"] = dividerGap

    return json
  }
}

extension DirectAuthThemeAlertsMetricsMessage {
  var caseJSON: [String: Any] {
    var json: [String: Any] = [:]

    json["padding_block"] = paddingBlock
    json["padding_inline"] = paddingInline
    json["font_size"] = fontSize
    json["line_height"] = lineHeight
    json["gap"] = gap
    json["icon_size"] = iconSize
    json["title_font_weight"] = titleFontWeight

    return json
  }
}

extension DirectAuthThemeCheckboxMetricsMessage {
  var caseJSON: [String: Any] {
    var json: [String: Any] = [:]

    json["size"] = size
    json["gap"] = gap
    json["font_size"] = fontSize

    return json
  }
}

extension DirectAuthThemeMethodRowsMetricsMessage {
  var caseJSON: [String: Any] {
    var json: [String: Any] = [:]

    json["gap"] = gap
    json["min_height"] = minHeight
    json["padding_block"] = paddingBlock
    json["padding_inline"] = paddingInline
    json["content_gap"] = contentGap
    json["icon_size"] = iconSize
    json["icon_glyph_size"] = iconGlyphSize
    json["title_font_size"] = titleFontSize
    json["title_font_weight"] = titleFontWeight
    json["detail_font_size"] = detailFontSize

    return json
  }
}

extension DirectAuthThemeCodesMetricsMessage {
  var caseJSON: [String: Any] {
    var json: [String: Any] = [:]

    json["columns"] = columns
    json["font_size"] = fontSize
    json["row_gap"] = rowGap
    json["column_gap"] = columnGap
    json["padding_block"] = paddingBlock
    json["padding_inline"] = paddingInline
    json["key_font_size"] = keyFontSize
    json["key_letter_spacing"] = keyLetterSpacing
    json["key_padding_block"] = keyPaddingBlock
    json["key_padding_inline"] = keyPaddingInline

    return json
  }
}

extension DirectAuthThemeQrMetricsMessage {
  var caseJSON: [String: Any] {
    var json: [String: Any] = [:]

    json["background"] = background
    json["size"] = size
    json["gap"] = gap

    return json
  }
}

extension DirectAuthThemeTabsMetricsMessage {
  var caseJSON: [String: Any] {
    var json: [String: Any] = [:]

    json["margin_top"] = marginTop
    json["padding"] = padding
    json["gap"] = gap
    json["min_height"] = minHeight
    json["font_size"] = fontSize
    json["font_weight"] = fontWeight

    return json
  }
}

extension DirectAuthThemeFooterMetricsMessage {
  var caseJSON: [String: Any] {
    var json: [String: Any] = [:]

    json["font_size"] = fontSize
    json["row_gap"] = rowGap
    json["column_gap"] = columnGap
    json["attribution_size"] = attributionSize

    return json
  }
}

extension DirectAuthThemeCompactMetricsMessage {
  var caseJSON: [String: Any] {
    var json: [String: Any] = [:]

    json["breakpoint"] = breakpoint
    json["card_shadow"] = cardShadow.map(\.caseJSON)
    json["page_padding_bottom"] = pagePaddingBottom
    json["column_gap"] = columnGap
    json["card_radius"] = cardRadius
    json["card_border_width"] = cardBorderWidth
    json["card_border_bottom_width"] = cardBorderBottomWidth
    json["card_padding_top"] = cardPaddingTop
    json["card_padding_inline"] = cardPaddingInline
    json["card_padding_bottom"] = cardPaddingBottom
    json["heading_font_size"] = headingFontSize
    json["field_pair_columns"] = fieldPairColumns
    json["codes_columns"] = codesColumns
    json["codes_font_size"] = codesFontSize
    json["codes_letter_spacing"] = codesLetterSpacing
    json["codes_padding"] = codesPadding

    return json
  }
}

extension EmailVerificationLinkMessage {
  var caseJSON: [String: Any] {
    var json: [String: Any] = [:]

    json["state"] = state

    return json
  }
}

extension PasswordResetLinkMessage {
  var caseJSON: [String: Any] {
    var json: [String: Any] = [:]

    json["state"] = state

    return json
  }
}

extension InvitationInfoMessage {
  var caseJSON: [String: Any] {
    var json: [String: Any] = [:]

    json["email"] = email
    json["intent"] = intent
    json["organization_name"] = organizationName as Any? ?? NSNull()
    json["node_name"] = nodeName as Any? ?? NSNull()
    json["role_name"] = roleName as Any? ?? NSNull()
    json["effective_from"] = effectiveFrom as Any? ?? NSNull()
    json["effective_to"] = effectiveTo as Any? ?? NSNull()
    json["inviter_name"] = inviterName as Any? ?? NSNull()
    json["proof_methods"] = proofMethods
    json["first_name"] = firstName
    json["last_name"] = lastName
    json["app_name"] = appName
    json["inviter_email"] = inviterEmail as Any? ?? NSNull()
    json["sso_available"] = ssoAvailable as Any? ?? NSNull()
    json["existing_login"] = existingLogin as Any? ?? NSNull()
    json["requires_sso"] = requiresSso
    json["signup_fields"] = signupFields?.map(\.caseJSON) ?? NSNull()
    json["signed_in_as_invitee"] = signedInAsInvitee as Any? ?? NSNull()

    return json
  }
}

extension AcceptedInvitationMessage {
  var caseJSON: [String: Any] {
    var json: [String: Any] = [:]

    json["intent"] = intent
    json["app_name"] = appName as Any? ?? NSNull()
    json["organization_name"] = organizationName as Any? ?? NSNull()
    json["node_name"] = nodeName as Any? ?? NSNull()
    json["role_name"] = roleName as Any? ?? NSNull()
    json["effective_from"] = effectiveFrom as Any? ?? NSNull()
    json["already_member"] = alreadyMember

    return json
  }
}

extension SsoRouteMessage {
  var caseJSON: [String: Any] {
    var json: [String: Any] = [:]

    json["sso_available"] = ssoAvailable
    json["connection_id"] = connectionId as Any? ?? NSNull()
    json["type"] = type as Any? ?? NSNull()
    json["allowed_methods"] = allowedMethods as Any? ?? NSNull()

    return json
  }
}

extension LinkedAccountMessage {
  var caseJSON: [String: Any] {
    var json: [String: Any] = [:]

    json["id"] = id
    json["label"] = label
    json["slug"] = slug as Any? ?? NSNull()
    json["kind"] = kind as Any? ?? NSNull()
    json["email"] = email as Any? ?? NSNull()
    json["linked_at"] = linkedAt
    json["last_used_at"] = lastUsedAt as Any? ?? NSNull()

    return json
  }
}

extension DirectIdentityMessage {
  var caseJSON: [String: Any] {
    var json: [String: Any] = [:]

    json["id"] = id
    json["email"] = email
    json["first_name"] = firstName
    json["last_name"] = lastName

    return json
  }
}

extension MfaEnrollmentTotpMessage {
  var caseJSON: [String: Any] {
    var json: [String: Any] = [:]

    json["otpauth_uri"] = otpauthUri
    json["manual_entry_key"] = manualEntryKey

    return json
  }
}

extension SignupFieldProblemMessage {
  var caseJSON: [String: Any] {
    var json: [String: Any] = [:]

    json["key"] = key
    json["code"] = code
    json["max_length"] = maxLength as Any? ?? NSNull()
    json["min"] = min as Any? ?? NSNull()
    json["max"] = max as Any? ?? NSNull()
    json["message"] = message

    return json
  }
}
