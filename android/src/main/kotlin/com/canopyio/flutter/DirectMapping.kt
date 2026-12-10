package com.canopyio.flutter

import com.canopyio.DirectSignInResult
import com.canopyio.EmbeddedForm
import com.canopyio.MfaCodeFactor
import com.canopyio.SessionSnapshot
import com.canopyio.SignInStep
import com.canopyio.SignupAnswer
import com.canopyio.SsoType

// Conversions between the Canopy SDK for Android's Direct API types and the channel's messages.
// A sign-in step carries the tokens the next call takes (a challenge, an enrollment or a completion
// token) and never a session token: the session stays in the SDK.

internal fun SessionSnapshot.toDirectMessage(): DirectSnapshotMessage =
    DirectSnapshotMessage(
        status =
            when (status) {
                SessionSnapshot.Status.LOADING -> StatusMessage.LOADING
                SessionSnapshot.Status.SIGNED_IN -> StatusMessage.SIGNED_IN
                SessionSnapshot.Status.SIGNED_OUT -> StatusMessage.SIGNED_OUT
            },
        identity = identity?.toMessage(),
        error = error?.toMessage(),
    )

internal fun SignInStep.toMessage(): SignInStepMessage =
    when (this) {
        is SignInStep.SignedIn ->
            SignInStepMessage(
                kind = SignInStepKind.SIGNED_IN,
                identity = identity.toMessage(),
                mfaEnrollmentPending = mfaEnrollmentPending,
                recoveryCodes = recoveryCodes,
                deviceRemembered = deviceRemembered,
            )
        is SignInStep.MfaRequired ->
            SignInStepMessage(
                kind = SignInStepKind.MFA_REQUIRED,
                identity = identity.toMessage(),
                challengeToken = challengeToken,
                factors = factors,
                expiresAt = expiresAt,
            )
        is SignInStep.MfaEnrollmentRequired ->
            SignInStepMessage(
                kind = SignInStepKind.MFA_ENROLLMENT_REQUIRED,
                identity = identity.toMessage(),
                enrollmentToken = enrollmentToken,
                factors = factors,
                totp = totp?.toMessage(),
            )
        is SignInStep.ProfileCompletionRequired ->
            SignInStepMessage(
                kind = SignInStepKind.PROFILE_COMPLETION_REQUIRED,
                identity = identity.toMessage(),
                completionToken = completionToken,
                fields = fields.map { it.toMessage() },
                expiresAt = expiresAt,
                recoveryCodes = recoveryCodes,
            )
        is SignInStep.VerifyEmail ->
            SignInStepMessage(kind = SignInStepKind.VERIFY_EMAIL, email = email)
    }

internal fun DirectSignInResult.toMessage(): DirectSignInResultMessage =
    when (this) {
        is DirectSignInResult.Step ->
            DirectSignInResultMessage(kind = DirectSignInResultKind.STEP, step = step.toMessage())
        DirectSignInResult.SignedOut ->
            DirectSignInResultMessage(kind = DirectSignInResultKind.SIGNED_OUT)
        is DirectSignInResult.Linked ->
            DirectSignInResultMessage(
                kind = DirectSignInResultKind.LINKED,
                account = account.toMessage(),
            )
        is DirectSignInResult.Error ->
            DirectSignInResultMessage(
                kind = DirectSignInResultKind.ERROR,
                error = error.toMessage(),
            )
    }

/**
 * The answers a message carries, by key. An answer with none of its three values set is a
 * refusal of the message itself: Dart never sends one.
 */
internal fun Map<String, SignupAnswerMessage>.toAnswers(): Map<String, SignupAnswer> = mapValues {
    (key, answer) ->
    answer.toAnswer(key)
}

/** The answers of a profile change, by key: a `null` answer clears the field. */
internal fun Map<String, SignupAnswerMessage?>.toAnswerChanges(): Map<String, SignupAnswer?> =
    mapValues { (key, answer) -> answer?.toAnswer(key) }

private fun SignupAnswerMessage.toAnswer(key: String): SignupAnswer {
    val text = text
    val number = number
    val flag = flag

    return when {
        text != null -> SignupAnswer.Text(text)
        number != null -> SignupAnswer.Number(number)
        flag != null -> SignupAnswer.Flag(flag)
        else ->
            throw IllegalArgumentException("The answer to the sign-up field $key carries no value.")
    }
}

/** An answer as the channel carries it. */
internal fun SignupAnswer.toMessage(): SignupAnswerMessage =
    when (this) {
        is SignupAnswer.Text -> SignupAnswerMessage(text = value)
        is SignupAnswer.Number -> SignupAnswerMessage(number = value)
        is SignupAnswer.Flag -> SignupAnswerMessage(flag = value)
    }

internal fun MfaCodeFactorMessage.toFactor(): MfaCodeFactor =
    when (this) {
        MfaCodeFactorMessage.TOTP -> MfaCodeFactor.TOTP
        MfaCodeFactorMessage.RECOVERY_CODE -> MfaCodeFactor.RECOVERY_CODE
        MfaCodeFactorMessage.EMAIL_OTP -> MfaCodeFactor.EMAIL_OTP
    }

internal fun SsoTypeMessage.toType(): SsoType =
    when (this) {
        SsoTypeMessage.SAML -> SsoType.SAML
        SsoTypeMessage.OIDC -> SsoType.OIDC
    }

/** The form a message names by its raw value, or `null` for the Environment's default reading. */
internal fun embeddedFormOf(rawValue: String?): EmbeddedForm? = rawValue?.let { EmbeddedForm(it) }
