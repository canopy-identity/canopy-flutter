package com.canopyio.flutter

import com.canopyio.AcceptedInvitation
import com.canopyio.DirectAuthBranding
import com.canopyio.DirectAuthConfig
import com.canopyio.DirectAuthText
import com.canopyio.DirectAuthTheme
import com.canopyio.DirectAuthThemeAlertsMetrics
import com.canopyio.DirectAuthThemeBrand
import com.canopyio.DirectAuthThemeBrandMetrics
import com.canopyio.DirectAuthThemeButtonsMetrics
import com.canopyio.DirectAuthThemeCard
import com.canopyio.DirectAuthThemeCardMetrics
import com.canopyio.DirectAuthThemeCheckboxMetrics
import com.canopyio.DirectAuthThemeCodesMetrics
import com.canopyio.DirectAuthThemeColors
import com.canopyio.DirectAuthThemeCompactMetrics
import com.canopyio.DirectAuthThemeFieldsMetrics
import com.canopyio.DirectAuthThemeFont
import com.canopyio.DirectAuthThemeFonts
import com.canopyio.DirectAuthThemeFooterMetrics
import com.canopyio.DirectAuthThemeHeadingMetrics
import com.canopyio.DirectAuthThemeLinksMetrics
import com.canopyio.DirectAuthThemeLogo
import com.canopyio.DirectAuthThemeMethodRowsMetrics
import com.canopyio.DirectAuthThemeMetrics
import com.canopyio.DirectAuthThemeQrMetrics
import com.canopyio.DirectAuthThemeRadius
import com.canopyio.DirectAuthThemeShadowLayer
import com.canopyio.DirectAuthThemeSpacingMetrics
import com.canopyio.DirectAuthThemeStatus
import com.canopyio.DirectAuthThemeStatuses
import com.canopyio.DirectAuthThemeTabsMetrics
import com.canopyio.DirectAuthThemeTextMetrics
import com.canopyio.DirectIdentity
import com.canopyio.EmailVerificationLink
import com.canopyio.InvitationInfo
import com.canopyio.LinkedAccount
import com.canopyio.MfaEnrollmentTotp
import com.canopyio.PasswordPolicy
import com.canopyio.PasswordResetLink
import com.canopyio.SignupField
import com.canopyio.SignupFieldChoice
import com.canopyio.SignupFieldProblem
import com.canopyio.SocialProvider
import com.canopyio.SsoRoute

// The Canopy SDK for Android's Direct API reads as the channel's messages, field for field. An
// open set of values crosses as its raw value. None of these carries a session token.

internal fun DirectAuthConfig.toMessage(): DirectAuthConfigMessage =
    DirectAuthConfigMessage(
        environmentId = environmentId,
        passwordLoginEnabled = passwordLoginEnabled,
        emailOtpLoginEnabled = emailOtpLoginEnabled,
        passkeyLoginEnabled = passkeyLoginEnabled,
        nativePasskeysAvailable = nativePasskeysAvailable,
        ssoLoginEnabled = ssoLoginEnabled,
        socialProviders = socialProviders.map { it.toMessage() },
        allowSelfSignup = allowSelfSignup,
        organizationsCreateOnSignup = organizationsCreateOnSignup,
        organizationsMembershipRequired = organizationsMembershipRequired,
        requireCaptchaLogin = requireCaptchaLogin,
        requireCaptchaSignup = requireCaptchaSignup,
        authLinksBaseUrl = authLinksBaseUrl,
        mfaTrustedDeviceDays = mfaTrustedDeviceDays.toLong(),
        passwordPolicy = passwordPolicy.toMessage(),
        branding = branding.toMessage(),
        signupFields = signupFields.map { it.toMessage() },
        productDisplayName = productDisplayName,
        languages = languages,
        defaultLanguage = defaultLanguage,
    )

internal fun SocialProvider.toMessage(): SocialProviderMessage =
    SocialProviderMessage(
        slug = slug,
        kind = kind.rawValue,
        displayName = displayName,
    )

internal fun PasswordPolicy.toMessage(): PasswordPolicyMessage =
    PasswordPolicyMessage(
        minLength = minLength.toLong(),
        maxLength = maxLength.toLong(),
        requireUppercase = requireUppercase,
        requireLowercase = requireLowercase,
        requireNumbers = requireNumbers,
        requireSpecialChar = requireSpecialChar,
        breachCheck = breachCheck,
    )

internal fun DirectAuthBranding.toMessage(): DirectAuthBrandingMessage =
    DirectAuthBrandingMessage(
        productName = productName,
        logoUrl = logoUrl,
        logoKind = logoKind.rawValue,
        hostedProductName = hostedProductName.rawValue,
        hostedLogo = hostedLogo.rawValue,
        logoDarkUrl = logoDarkUrl,
        faviconUrl = faviconUrl,
        colorScheme = colorScheme.rawValue,
        primaryColor = primaryColor,
        backgroundColor = backgroundColor,
        textColor = textColor,
        surfaceColor = surfaceColor,
        primaryDarkColor = primaryDarkColor,
        backgroundDarkColor = backgroundDarkColor,
        textDarkColor = textDarkColor,
        surfaceDarkColor = surfaceDarkColor,
        layout = layout.rawValue,
        backgroundStyle = backgroundStyle.rawValue,
        gradientStartColor = gradientStartColor,
        gradientEndColor = gradientEndColor,
        gradientStartDarkColor = gradientStartDarkColor,
        gradientEndDarkColor = gradientEndDarkColor,
        backgroundImageUrl = backgroundImageUrl,
        backgroundImageDarkUrl = backgroundImageDarkUrl,
        panelHeading = panelHeading,
        panelText = panelText,
        panelImageUrl = panelImageUrl,
        panelImageDarkUrl = panelImageDarkUrl,
        cornerRadius = cornerRadius.rawValue,
        cardStyle = cardStyle.rawValue,
        cardShadow = cardShadow.rawValue,
        headingFont = headingFont,
        bodyFont = bodyFont,
        supportUrl = supportUrl,
        termsUrl = termsUrl,
        privacyUrl = privacyUrl,
        noticeHtml = noticeHtml,
        footerHtml = footerHtml,
        attribution = attribution,
    )

internal fun SignupField.toMessage(): SignupFieldMessage =
    SignupFieldMessage(
        key = key,
        type = type.rawValue,
        required = required,
        label = label,
        helpText = helpText,
        personCanSee = personCanSee,
        personCanEdit = personCanEdit,
        choices = choices?.map { it.toMessage() },
        maxLength = maxLength?.toLong(),
        min = min,
        max = max,
        pattern = pattern,
        patternMessage = patternMessage,
    )

internal fun SignupFieldChoice.toMessage(): SignupFieldChoiceMessage =
    SignupFieldChoiceMessage(
        value = value,
        label = label,
    )

internal fun DirectAuthText.toMessage(): DirectAuthTextMessage =
    DirectAuthTextMessage(
        language = language,
        direction = direction.rawValue,
        texts = texts,
        refusals = refusals,
    )

internal fun DirectAuthTheme.toMessage(): DirectAuthThemeMessage =
    DirectAuthThemeMessage(
        colorScheme = colorScheme.rawValue,
        light = light.toMessage(),
        dark = dark.toMessage(),
        radius = radius.toMessage(),
        card = card.toMessage(),
        fonts = fonts.toMessage(),
        brand = brand?.toMessage(),
        metrics = metrics.toMessage(),
    )

internal fun DirectAuthThemeColors.toMessage(): DirectAuthThemeColorsMessage =
    DirectAuthThemeColorsMessage(
        background = background,
        footer = footer,
        surface = surface,
        surface2 = surface2,
        surface3 = surface3,
        fieldBackground = fieldBackground,
        text = text,
        textSecondary = textSecondary,
        textMuted = textMuted,
        line = line,
        fieldBorder = fieldBorder,
        button = button,
        buttonText = buttonText,
        buttonHover = buttonHover,
        link = link,
        focus = focus,
        tint = tint,
        tintStrong = tintStrong,
        error = error,
        dangerButton = dangerButton,
        dangerButtonText = dangerButtonText,
        status = status.toMessage(),
    )

internal fun DirectAuthThemeStatuses.toMessage(): DirectAuthThemeStatusesMessage =
    DirectAuthThemeStatusesMessage(
        red = red.toMessage(),
        green = green.toMessage(),
        amber = amber.toMessage(),
    )

internal fun DirectAuthThemeStatus.toMessage(): DirectAuthThemeStatusMessage =
    DirectAuthThemeStatusMessage(
        accent = accent,
        tint = tint,
        line = line,
        ink = ink,
    )

internal fun DirectAuthThemeRadius.toMessage(): DirectAuthThemeRadiusMessage =
    DirectAuthThemeRadiusMessage(
        card = card,
        mark = mark,
        panel = panel,
        icon = icon,
        control = control,
    )

internal fun DirectAuthThemeCard.toMessage(): DirectAuthThemeCardMessage =
    DirectAuthThemeCardMessage(
        bordered = bordered,
        borderWidth = borderWidth,
        shadow = shadow.map { it.toMessage() },
    )

internal fun DirectAuthThemeShadowLayer.toMessage(): DirectAuthThemeShadowLayerMessage =
    DirectAuthThemeShadowLayerMessage(
        x = x,
        y = y,
        blur = blur,
        spread = spread,
        color = color,
        opacity = opacity,
    )

internal fun DirectAuthThemeFonts.toMessage(): DirectAuthThemeFontsMessage =
    DirectAuthThemeFontsMessage(
        body = body?.toMessage(),
        heading = heading?.toMessage(),
    )

internal fun DirectAuthThemeFont.toMessage(): DirectAuthThemeFontMessage =
    DirectAuthThemeFontMessage(
        family = family,
        kind = kind.rawValue,
    )

internal fun DirectAuthThemeBrand.toMessage(): DirectAuthThemeBrandMessage =
    DirectAuthThemeBrandMessage(
        logo = logo?.toMessage(),
        name = name,
    )

internal fun DirectAuthThemeLogo.toMessage(): DirectAuthThemeLogoMessage =
    DirectAuthThemeLogoMessage(
        kind = kind.rawValue,
        url = url,
        darkUrl = darkUrl,
        alt = alt,
    )

internal fun DirectAuthThemeMetrics.toMessage(): DirectAuthThemeMetricsMessage =
    DirectAuthThemeMetricsMessage(
        text = text.toMessage(),
        card = card.toMessage(),
        brand = brand.toMessage(),
        heading = heading.toMessage(),
        spacing = spacing.toMessage(),
        fields = fields.toMessage(),
        buttons = buttons.toMessage(),
        links = links.toMessage(),
        alerts = alerts.toMessage(),
        checkbox = checkbox.toMessage(),
        methodRows = methodRows.toMessage(),
        codes = codes.toMessage(),
        qr = qr.toMessage(),
        tabs = tabs.toMessage(),
        footer = footer.toMessage(),
        compact = compact.toMessage(),
    )

internal fun DirectAuthThemeTextMetrics.toMessage(): DirectAuthThemeTextMetricsMessage =
    DirectAuthThemeTextMetricsMessage(
        fontSize = fontSize,
        lineHeight = lineHeight,
    )

internal fun DirectAuthThemeCardMetrics.toMessage(): DirectAuthThemeCardMetricsMessage =
    DirectAuthThemeCardMetricsMessage(
        paddingTop = paddingTop,
        paddingInline = paddingInline,
        paddingBottom = paddingBottom,
        maxWidth = maxWidth,
        wideMaxWidth = wideMaxWidth,
        columnGap = columnGap,
        pagePaddingBlock = pagePaddingBlock,
        pagePaddingInline = pagePaddingInline,
    )

internal fun DirectAuthThemeBrandMetrics.toMessage(): DirectAuthThemeBrandMetricsMessage =
    DirectAuthThemeBrandMetricsMessage(
        marginBottom = marginBottom,
        logoMaxHeight = logoMaxHeight,
        logoMaxWidth = logoMaxWidth,
        iconSize = iconSize,
        iconGap = iconGap,
        wordmarkFontSize = wordmarkFontSize,
        wordmarkFontWeight = wordmarkFontWeight.toLong(),
        wordmarkLetterSpacing = wordmarkLetterSpacing,
    )

internal fun DirectAuthThemeHeadingMetrics.toMessage(): DirectAuthThemeHeadingMetricsMessage =
    DirectAuthThemeHeadingMetricsMessage(
        fontSize = fontSize,
        fontWeight = fontWeight.toLong(),
        lineHeight = lineHeight,
        letterSpacing = letterSpacing,
        subtitleGap = subtitleGap,
        markSize = markSize,
        markIconSize = markIconSize,
        markGap = markGap,
        contextFontSize = contextFontSize,
        contextGap = contextGap,
    )

internal fun DirectAuthThemeSpacingMetrics.toMessage(): DirectAuthThemeSpacingMetricsMessage =
    DirectAuthThemeSpacingMetricsMessage(
        bodyGap = bodyGap,
        fieldGap = fieldGap,
        alertGap = alertGap,
        alertBodyGap = alertBodyGap,
    )

internal fun DirectAuthThemeFieldsMetrics.toMessage(): DirectAuthThemeFieldsMetricsMessage =
    DirectAuthThemeFieldsMetricsMessage(
        labelFontSize = labelFontSize,
        labelFontWeight = labelFontWeight.toLong(),
        labelGap = labelGap,
        height = height,
        borderWidth = borderWidth,
        paddingBlock = paddingBlock,
        paddingInline = paddingInline,
        fontSize = fontSize,
        codeLetterSpacing = codeLetterSpacing,
        focusRingWidth = focusRingWidth,
        focusHaloWidth = focusHaloWidth,
        hintFontSize = hintFontSize,
        hintGap = hintGap,
        errorFontSize = errorFontSize,
        errorFontWeight = errorFontWeight.toLong(),
        errorGap = errorGap,
        errorIconSize = errorIconSize,
        pairGap = pairGap,
        pairColumns = pairColumns.toLong(),
    )

internal fun DirectAuthThemeButtonsMetrics.toMessage(): DirectAuthThemeButtonsMetricsMessage =
    DirectAuthThemeButtonsMetricsMessage(
        height = height,
        paddingBlock = paddingBlock,
        paddingInline = paddingInline,
        fontSize = fontSize,
        fontWeight = fontWeight.toLong(),
        gap = gap,
        iconSize = iconSize,
        borderWidth = borderWidth,
        smallHeight = smallHeight,
        smallPaddingBlock = smallPaddingBlock,
        smallPaddingInline = smallPaddingInline,
        smallFontSize = smallFontSize,
        socialGap = socialGap,
        socialIconSize = socialIconSize,
        socialIconGap = socialIconGap,
        actionsGap = actionsGap,
    )

internal fun DirectAuthThemeLinksMetrics.toMessage(): DirectAuthThemeLinksMetricsMessage =
    DirectAuthThemeLinksMetricsMessage(
        fontSize = fontSize,
        fontWeight = fontWeight.toLong(),
        gap = gap,
        underlineOffset = underlineOffset,
        underlineThickness = underlineThickness,
        dividerFontSize = dividerFontSize,
        dividerGap = dividerGap,
    )

internal fun DirectAuthThemeAlertsMetrics.toMessage(): DirectAuthThemeAlertsMetricsMessage =
    DirectAuthThemeAlertsMetricsMessage(
        paddingBlock = paddingBlock,
        paddingInline = paddingInline,
        fontSize = fontSize,
        lineHeight = lineHeight,
        gap = gap,
        iconSize = iconSize,
        titleFontWeight = titleFontWeight.toLong(),
    )

internal fun DirectAuthThemeCheckboxMetrics.toMessage(): DirectAuthThemeCheckboxMetricsMessage =
    DirectAuthThemeCheckboxMetricsMessage(
        size = size,
        gap = gap,
        fontSize = fontSize,
    )

internal fun DirectAuthThemeMethodRowsMetrics.toMessage(): DirectAuthThemeMethodRowsMetricsMessage =
    DirectAuthThemeMethodRowsMetricsMessage(
        gap = gap,
        minHeight = minHeight,
        paddingBlock = paddingBlock,
        paddingInline = paddingInline,
        contentGap = contentGap,
        iconSize = iconSize,
        iconGlyphSize = iconGlyphSize,
        titleFontSize = titleFontSize,
        titleFontWeight = titleFontWeight.toLong(),
        detailFontSize = detailFontSize,
    )

internal fun DirectAuthThemeCodesMetrics.toMessage(): DirectAuthThemeCodesMetricsMessage =
    DirectAuthThemeCodesMetricsMessage(
        columns = columns.toLong(),
        fontSize = fontSize,
        rowGap = rowGap,
        columnGap = columnGap,
        paddingBlock = paddingBlock,
        paddingInline = paddingInline,
        keyFontSize = keyFontSize,
        keyLetterSpacing = keyLetterSpacing,
        keyPaddingBlock = keyPaddingBlock,
        keyPaddingInline = keyPaddingInline,
    )

internal fun DirectAuthThemeQrMetrics.toMessage(): DirectAuthThemeQrMetricsMessage =
    DirectAuthThemeQrMetricsMessage(
        background = background,
        size = size,
        gap = gap,
    )

internal fun DirectAuthThemeTabsMetrics.toMessage(): DirectAuthThemeTabsMetricsMessage =
    DirectAuthThemeTabsMetricsMessage(
        marginTop = marginTop,
        padding = padding,
        gap = gap,
        minHeight = minHeight,
        fontSize = fontSize,
        fontWeight = fontWeight.toLong(),
    )

internal fun DirectAuthThemeFooterMetrics.toMessage(): DirectAuthThemeFooterMetricsMessage =
    DirectAuthThemeFooterMetricsMessage(
        fontSize = fontSize,
        rowGap = rowGap,
        columnGap = columnGap,
        attributionSize = attributionSize,
    )

internal fun DirectAuthThemeCompactMetrics.toMessage(): DirectAuthThemeCompactMetricsMessage =
    DirectAuthThemeCompactMetricsMessage(
        breakpoint = breakpoint.toLong(),
        cardShadow = cardShadow.map { it.toMessage() },
        pagePaddingBottom = pagePaddingBottom,
        columnGap = columnGap,
        cardRadius = cardRadius,
        cardBorderWidth = cardBorderWidth,
        cardBorderBottomWidth = cardBorderBottomWidth,
        cardPaddingTop = cardPaddingTop,
        cardPaddingInline = cardPaddingInline,
        cardPaddingBottom = cardPaddingBottom,
        headingFontSize = headingFontSize,
        fieldPairColumns = fieldPairColumns.toLong(),
        codesColumns = codesColumns.toLong(),
        codesFontSize = codesFontSize,
        codesLetterSpacing = codesLetterSpacing,
        codesPadding = codesPadding,
    )

internal fun EmailVerificationLink.toMessage(): EmailVerificationLinkMessage =
    EmailVerificationLinkMessage(
        state = state.rawValue,
    )

internal fun PasswordResetLink.toMessage(): PasswordResetLinkMessage =
    PasswordResetLinkMessage(
        state = state.rawValue,
    )

internal fun InvitationInfo.toMessage(): InvitationInfoMessage =
    InvitationInfoMessage(
        email = email,
        intent = intent.rawValue,
        organizationName = organizationName,
        nodeName = nodeName,
        roleName = roleName,
        effectiveFrom = effectiveFrom,
        effectiveTo = effectiveTo,
        inviterName = inviterName,
        proofMethods = proofMethods.map { it.rawValue },
        firstName = firstName,
        lastName = lastName,
        appName = appName,
        inviterEmail = inviterEmail,
        ssoAvailable = ssoAvailable,
        existingLogin = existingLogin,
        requiresSso = requiresSso,
        signupFields = signupFields?.map { it.toMessage() },
        signedInAsInvitee = signedInAsInvitee,
    )

internal fun AcceptedInvitation.toMessage(): AcceptedInvitationMessage =
    AcceptedInvitationMessage(
        intent = intent.rawValue,
        appName = appName,
        organizationName = organizationName,
        nodeName = nodeName,
        roleName = roleName,
        effectiveFrom = effectiveFrom,
        alreadyMember = alreadyMember,
    )

internal fun SsoRoute.toMessage(): SsoRouteMessage =
    SsoRouteMessage(
        ssoAvailable = ssoAvailable,
        connectionId = connectionId,
        type = type,
        allowedMethods = allowedMethods,
    )

internal fun LinkedAccount.toMessage(): LinkedAccountMessage =
    LinkedAccountMessage(
        id = id,
        label = label,
        slug = slug,
        kind = kind?.rawValue,
        email = email,
        linkedAt = linkedAt,
        lastUsedAt = lastUsedAt,
    )

internal fun DirectIdentity.toMessage(): DirectIdentityMessage =
    DirectIdentityMessage(
        id = id,
        email = email,
        firstName = firstName,
        lastName = lastName,
    )

internal fun MfaEnrollmentTotp.toMessage(): MfaEnrollmentTotpMessage =
    MfaEnrollmentTotpMessage(
        otpauthUri = otpauthUri,
        manualEntryKey = manualEntryKey,
    )

internal fun SignupFieldProblem.toMessage(): SignupFieldProblemMessage =
    SignupFieldProblemMessage(
        key = key,
        code = code.rawValue,
        maxLength = maxLength?.toLong(),
        min = min,
        max = max,
        message = message,
    )
