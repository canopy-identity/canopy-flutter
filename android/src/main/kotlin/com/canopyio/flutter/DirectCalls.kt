package com.canopyio.flutter

import com.canopyio.CanopyDirectClient

/**
 * Each call of the Dart `CanopyDirectClient`, made on one native [CanopyDirectClient] and answered
 * as the channel's message. Every call is the native client's call of the same name: nothing here
 * sends a request, holds a value or reads a token of its own. [DirectHost] finds the client by its
 * handle and runs these in its engine's scope.
 */
internal class DirectCalls(private val client: CanopyDirectClient) {
    // Starting

    suspend fun start(url: String?): DirectSignInResultMessage = client.start(url).toMessage()

    // The Environment's configuration

    suspend fun getConfig(): DirectAuthConfigMessage = client.getConfig().toMessage()

    suspend fun getText(language: String?, form: String?): DirectAuthTextMessage =
        client.getText(language, embeddedFormOf(form)).toMessage()

    suspend fun getTheme(): DirectAuthThemeMessage = client.getTheme().toMessage()

    suspend fun solveCaptcha(): String = client.solveCaptcha()

    // Signing in

    suspend fun signInWithPassword(
        email: String,
        password: String,
        captchaToken: String?,
        organization: String?,
    ): SignInStepMessage =
        client.signInWithPassword(email, password, captchaToken, organization).toMessage()

    suspend fun signInWithSsoRecoveryCode(email: String, code: String): SignInStepMessage =
        client.signInWithSsoRecoveryCode(email, code).toMessage()

    suspend fun signUp(
        email: String,
        password: String,
        firstName: String?,
        lastName: String?,
        profile: Map<String, SignupAnswerMessage>?,
        captchaToken: String?,
        language: String?,
    ): SignInStepMessage =
        client
            .signUp(
                email,
                password,
                firstName,
                lastName,
                profile?.toAnswers(),
                captchaToken,
                language,
            )
            .toMessage()

    suspend fun requestEmailCode(email: String, captchaToken: String?, language: String?) {
        client.requestEmailCode(email, captchaToken, language)
    }

    suspend fun signInWithEmailCode(
        email: String,
        code: String,
        organization: String?,
    ): SignInStepMessage = client.signInWithEmailCode(email, code, organization).toMessage()

    suspend fun verifyMfaCode(
        challengeToken: String,
        factor: MfaCodeFactorMessage,
        code: String,
        rememberDevice: Boolean?,
    ): SignInStepMessage =
        client.verifyMfaCode(challengeToken, factor.toFactor(), code, rememberDevice).toMessage()

    suspend fun verifyMfaWebAuthn(
        challengeToken: String,
        rememberDevice: Boolean?,
    ): SignInStepMessage = client.verifyMfaWebAuthn(challengeToken, rememberDevice).toMessage()

    suspend fun sendMfaEmailCode(challengeToken: String, language: String?) {
        client.sendMfaEmailCode(challengeToken, language)
    }

    suspend fun enrollTotp(
        enrollmentToken: String,
        code: String,
        label: String?,
    ): SignInStepMessage = client.enrollTotp(enrollmentToken, code, label).toMessage()

    suspend fun enrollWebAuthn(enrollmentToken: String, label: String?): SignInStepMessage =
        client.enrollWebAuthn(enrollmentToken, label).toMessage()

    suspend fun signInWithPasskey(organization: String?): SignInStepMessage =
        client.signInWithPasskey(organization).toMessage()

    suspend fun completeProfile(
        completionToken: String,
        firstName: String?,
        lastName: String?,
        profile: Map<String, SignupAnswerMessage>?,
    ): SignInStepMessage =
        client
            .completeProfile(completionToken, firstName, lastName, profile?.toAnswers())
            .toMessage()

    suspend fun switchOrganization(organizationId: String): SignInStepMessage =
        client.switchOrganization(organizationId).toMessage()

    suspend fun signOut() {
        client.signOut()
    }

    // Email verification and password reset

    suspend fun verifyEmail(token: String) {
        client.verifyEmail(token)
    }

    suspend fun verifyEmailCode(email: String, code: String) {
        client.verifyEmailCode(email, code)
    }

    suspend fun resendVerificationEmail(email: String, language: String?) {
        client.resendVerificationEmail(email, language)
    }

    suspend fun checkEmailVerificationLink(token: String): EmailVerificationLinkMessage =
        client.checkEmailVerificationLink(token).toMessage()

    suspend fun resendVerificationLink(token: String, language: String?) {
        client.resendVerificationLink(token, language)
    }

    suspend fun requestPasswordReset(email: String, language: String?) {
        client.requestPasswordReset(email, language)
    }

    suspend fun requestPasswordResetCode(email: String, language: String?) {
        client.requestPasswordResetCode(email, language)
    }

    suspend fun checkPasswordResetLink(token: String): PasswordResetLinkMessage =
        client.checkPasswordResetLink(token).toMessage()

    suspend fun resetPassword(token: String, password: String) {
        client.resetPassword(token, password)
    }

    suspend fun resetPasswordWithCode(email: String, code: String, password: String) {
        client.resetPasswordWithCode(email, code, password)
    }

    // The session

    suspend fun getAccessToken(): String? = client.getAccessToken()

    suspend fun refresh() {
        client.refresh()
    }

    suspend fun getSnapshot(): DirectSnapshotMessage = client.getSnapshot().toDirectMessage()

    suspend fun isSignedIn(): Boolean = client.isSignedIn()

    suspend fun getIdentity(): DirectIdentityMessage? = client.getIdentity()?.toMessage()

    suspend fun getAccessTokenClaims(): Map<String, Any?>? = client.getAccessTokenClaims()?.toMap()

    // Permissions and organizations

    suspend fun checkPermissions(checks: List<CheckMessage>): List<CheckResultMessage> =
        CanopyHost.askAll(checks) { permission, nodeId ->
            client.checkPermission(permission, nodeId)
        }

    suspend fun getPermissionState(check: CheckMessage): PermissionStateMessage =
        client.getPermissionState(check.permission, check.nodeId).toMessage()

    suspend fun listPermissions(): List<String> = client.listPermissions()

    suspend fun listOrganizations(): List<OrganizationMessage> =
        client.listOrganizations().map { it.toMessage() }

    suspend fun getOrganizationsState(): OrganizationsStateMessage =
        client.getOrganizationsState().toMessage()

    // Invitations

    suspend fun getInvitation(token: String): InvitationInfoMessage =
        client.getInvitation(token).toMessage()

    suspend fun acceptInvitation(
        token: String,
        firstName: String?,
        lastName: String?,
        profile: Map<String, SignupAnswerMessage>?,
        password: String?,
        language: String?,
    ): AcceptedInvitationMessage =
        client
            .acceptInvitation(token, firstName, lastName, profile?.toAnswers(), password, language)
            .toMessage()

    // The account

    suspend fun getProfile(): AccountProfileMessage = client.getProfile().toMessage()

    suspend fun updateProfile(
        firstName: String?,
        lastName: String?,
        profile: Map<String, SignupAnswerMessage?>?,
        version: Long,
    ): AccountProfileMessage =
        client
            .updateProfile(firstName, lastName, profile?.toAnswerChanges(), version.toInt())
            .toMessage()

    suspend fun getSecurity(): AccountSecurityMessage = client.getSecurity().toMessage()

    suspend fun changePassword(currentPassword: String, newPassword: String) {
        client.changePassword(currentPassword, newPassword)
    }

    suspend fun setPassword(newPassword: String) {
        client.setPassword(newPassword)
    }

    suspend fun requestEmailChange(newEmail: String, currentPassword: String?, language: String?) {
        client.requestEmailChange(newEmail, currentPassword, language)
    }

    suspend fun confirmEmailChange(code: String) {
        client.confirmEmailChange(code)
    }

    suspend fun listSessions(page: Long?, take: Long?): AccountSessionPageMessage =
        client.listSessions(page?.toInt(), take?.toInt()).toMessage()

    suspend fun revokeSession(id: String) {
        client.revokeSession(id)
    }

    suspend fun revokeOtherSessions(): Long = client.revokeOtherSessions().toLong()

    suspend fun revokeAllSessions() {
        client.revokeAllSessions()
    }

    suspend fun listMfaFactors(): List<AccountFactorMessage> =
        client.listMfaFactors().map { it.toMessage() }

    suspend fun startTotpEnrollment(): TotpEnrollmentStartMessage =
        client.startTotpEnrollment().toMessage()

    suspend fun verifyTotpEnrollment(
        enrollmentToken: String,
        code: String,
        label: String,
        language: String?,
    ): FactorEnrolledMessage =
        client.verifyTotpEnrollment(enrollmentToken, code, label, language).toMessage()

    suspend fun removeMfaFactor(id: String, language: String?) {
        client.removeMfaFactor(id, language)
    }

    suspend fun addSecurityKey(label: String, language: String?): KeyEnrolledMessage =
        client.addSecurityKey(label, language).toMessage()

    suspend fun addSignInPasskey(label: String, language: String?): KeyEnrolledMessage =
        client.addSignInPasskey(label, language).toMessage()

    suspend fun regenerateRecoveryCodes(language: String?): RecoveryCodesMessage =
        client.regenerateRecoveryCodes(language).toMessage()

    suspend fun listTrustedDevices(): List<TrustedDeviceMessage> =
        client.listTrustedDevices().map { it.toMessage() }

    suspend fun revokeTrustedDevice(id: String) {
        client.revokeTrustedDevice(id)
    }

    suspend fun revokeAllTrustedDevices() {
        client.revokeAllTrustedDevices()
    }

    // Step-up

    suspend fun stepUpWithTotp(code: String): StepUpHeldMessage =
        client.stepUpWithTotp(code).toMessage()

    suspend fun stepUpWithRecoveryCode(code: String): StepUpHeldMessage =
        client.stepUpWithRecoveryCode(code).toMessage()

    suspend fun stepUpWithPassword(password: String): StepUpHeldMessage =
        client.stepUpWithPassword(password).toMessage()

    suspend fun sendStepUpEmailCode(language: String?) {
        client.sendStepUpEmailCode(language)
    }

    suspend fun stepUpWithEmailCode(code: String): StepUpHeldMessage =
        client.stepUpWithEmailCode(code).toMessage()

    suspend fun stepUpWithPasskey(): StepUpHeldMessage = client.stepUpWithPasskey().toMessage()

    suspend fun hasStepUp(): Boolean = client.hasStepUp()

    suspend fun clearStepUp() {
        client.clearStepUp()
    }

    // Single sign-on and social sign-in

    suspend fun resolveSso(email: String): SsoRouteMessage = client.resolveSso(email).toMessage()

    suspend fun ssoSignInUrl(
        connectionId: String,
        type: SsoTypeMessage,
        returnUrl: String,
        organization: String?,
        language: String?,
    ): String = client.ssoSignInUrl(connectionId, type.toType(), returnUrl, organization, language)

    suspend fun socialSignInUrl(
        provider: String,
        returnUrl: String,
        organization: String?,
        language: String?,
    ): String = client.socialSignInUrl(provider, returnUrl, organization, language)

    suspend fun signInWithSso(
        connectionId: String,
        type: SsoTypeMessage,
        returnUrl: String,
        organization: String?,
        language: String?,
    ): DirectSignInResultMessage =
        client
            .signInWithSso(connectionId, type.toType(), returnUrl, organization, language)
            .toMessage()

    suspend fun signInWithSocial(
        provider: String,
        returnUrl: String,
        organization: String?,
        language: String?,
    ): DirectSignInResultMessage =
        client.signInWithSocial(provider, returnUrl, organization, language).toMessage()

    // Linked social accounts

    suspend fun listLinkedAccounts(): List<LinkedAccountMessage> =
        client.listLinkedAccounts().map { it.toMessage() }

    suspend fun unlinkSocialAccount(id: String, currentPassword: String?) {
        client.unlinkSocialAccount(id, currentPassword)
    }

    suspend fun socialLinkUrl(
        provider: String,
        returnUrl: String,
        currentPassword: String?,
    ): String = client.socialLinkUrl(provider, returnUrl, currentPassword)

    suspend fun linkSocialAccount(
        provider: String,
        returnUrl: String,
        currentPassword: String?,
    ): DirectSignInResultMessage =
        client.linkSocialAccount(provider, returnUrl, currentPassword).toMessage()
}
