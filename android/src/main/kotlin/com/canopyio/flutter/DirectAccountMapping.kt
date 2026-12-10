package com.canopyio.flutter

import com.canopyio.AccountFactor
import com.canopyio.AccountProfile
import com.canopyio.AccountSecurity
import com.canopyio.AccountSession
import com.canopyio.AccountSessionPage
import com.canopyio.EnrolledFactor
import com.canopyio.FactorEnrolled
import com.canopyio.KeyEnrolled
import com.canopyio.LinkableSocialProvider
import com.canopyio.PageInfo
import com.canopyio.RecoveryCodes
import com.canopyio.StepUpHeld
import com.canopyio.TotpEnrollmentStart
import com.canopyio.TrustedDevice

// The Canopy SDK for Android's account reads as the channel's messages, field for field. An open
// set of values crosses as its raw value. A step-up proof crosses as when it expires: the proof
// itself stays in the SDK.

internal fun AccountProfile.toMessage(): AccountProfileMessage =
    AccountProfileMessage(
        id = id,
        email = email,
        firstName = firstName,
        lastName = lastName,
        avatarUrl = avatarUrl,
        emailVerified = emailVerified,
        hasPassword = hasPassword,
        emailManagedBySso = emailManagedBySso,
        nameManaged = nameManaged,
        profile = profile.mapValues { (_, answer) -> answer.toMessage() },
        version = version.toLong(),
        createdAt = createdAt,
    )

internal fun AccountSecurity.toMessage(): AccountSecurityMessage =
    AccountSecurityMessage(
        twoStepEnabled = twoStepEnabled,
        recoveryCodesRemaining = recoveryCodesRemaining.toLong(),
        canAddSecondFactor = canAddSecondFactor,
        secondFactorKinds = secondFactorKinds.map { it.rawValue },
        canAddSignInPasskey = canAddSignInPasskey,
        canSetPassword = canSetPassword,
        canChangePassword = canChangePassword,
        canChangeEmail = canChangeEmail,
        stepUpProofs = stepUpProofs.map { it.rawValue },
        linkableSocialProviders = linkableSocialProviders.map { it.toMessage() },
    )

internal fun LinkableSocialProvider.toMessage(): LinkableSocialProviderMessage =
    LinkableSocialProviderMessage(slug = slug, kind = kind, label = label)

internal fun AccountSession.toMessage(): AccountSessionMessage =
    AccountSessionMessage(
        id = id,
        ipAddress = ipAddress,
        userAgent = userAgent,
        isCurrent = isCurrent,
        createdAt = createdAt,
        expiresAt = expiresAt,
    )

internal fun PageInfo.toMessage(): PageInfoMessage =
    PageInfoMessage(
        page = page.toLong(),
        take = take.toLong(),
        itemCount = itemCount.toLong(),
        pageCount = pageCount.toLong(),
        hasPreviousPage = hasPreviousPage,
        hasNextPage = hasNextPage,
    )

internal fun AccountSessionPage.toMessage(): AccountSessionPageMessage =
    AccountSessionPageMessage(
        sessions = sessions.map { it.toMessage() },
        pagination = pagination.toMessage(),
    )

internal fun AccountFactor.toMessage(): AccountFactorMessage =
    AccountFactorMessage(
        id = id,
        type = type.rawValue,
        label = label,
        enrolledAt = enrolledAt,
        lastUsedAt = lastUsedAt,
        webauthnRpId = webauthnRpId,
        secondFactor = secondFactor,
        allowed = allowed,
        countsAsSecondFactor = countsAsSecondFactor,
    )

internal fun EnrolledFactor.toMessage(): EnrolledFactorMessage =
    EnrolledFactorMessage(
        id = id,
        type = type.rawValue,
        label = label,
        enrolledAt = enrolledAt,
        lastUsedAt = lastUsedAt,
        webauthnRpId = webauthnRpId,
        secondFactor = secondFactor,
    )

internal fun TotpEnrollmentStart.toMessage(): TotpEnrollmentStartMessage =
    TotpEnrollmentStartMessage(
        enrollmentToken = enrollmentToken,
        otpauthUri = otpauthUri,
        manualEntryKey = manualEntryKey,
    )

internal fun FactorEnrolled.toMessage(): FactorEnrolledMessage =
    FactorEnrolledMessage(
        factor = factor.toMessage(),
        recoveryCodes = recoveryCodes,
        recoveryCodesGeneration = recoveryCodesGeneration.toLong(),
    )

internal fun KeyEnrolled.toMessage(): KeyEnrolledMessage =
    KeyEnrolledMessage(
        factor = factor.toMessage(),
        recoveryCodes = recoveryCodes,
        recoveryCodesGeneration = recoveryCodesGeneration?.toLong(),
    )

internal fun RecoveryCodes.toMessage(): RecoveryCodesMessage =
    RecoveryCodesMessage(
        recoveryCodes = recoveryCodes,
        recoveryCodesGeneration = recoveryCodesGeneration.toLong(),
    )

internal fun TrustedDevice.toMessage(): TrustedDeviceMessage =
    TrustedDeviceMessage(
        id = id,
        environmentId = environmentId,
        label = label,
        ipAddress = ipAddress,
        createdAt = createdAt,
        lastSeenAt = lastSeenAt,
        expiresAt = expiresAt,
    )

internal fun StepUpHeld.toMessage(): StepUpHeldMessage = StepUpHeldMessage(expiresAt = expiresAt)
