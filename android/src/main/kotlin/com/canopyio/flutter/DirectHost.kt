package com.canopyio.flutter

import android.content.Context
import com.canopyio.CanopyDirectClient
import com.canopyio.CanopyError
import io.flutter.plugin.common.BinaryMessenger
import kotlin.coroutines.CoroutineContext
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.async
import kotlinx.coroutines.cancel
import kotlinx.coroutines.launch

/**
 * One Flutter engine's side of the Direct API channel: it answers the engine's calls from the
 * native clients in [DirectClientRegistry], and tells the engine when a client it opened changes,
 * as [CanopyHost] does for the hosted clients.
 *
 * Everything it holds is used on the main thread, where the channel delivers calls and expects
 * answers. The SDK's own work runs off it. When the engine detaches, the work under way for it is
 * cancelled and nothing more is sent to it.
 */
internal class DirectHost(
    private val context: Context,
    messenger: BinaryMessenger,
    mainContext: CoroutineContext = Dispatchers.Main.immediate,
) : CanopyDirectHostApi {
    private val scope = CoroutineScope(SupervisorJob() + mainContext)
    private val flutterApi = CanopyDirectFlutterApi(messenger)
    private val watching = HashMap<Long, Job>()

    override fun open(configuration: DirectConfigurationMessage): Long {
        val id = DirectClientRegistry.open(context, configuration, this)

        if (!watching.containsKey(id)) {
            val client = clientOf(id)

            watching[id] = scope.launch { watch(id, client) }
        }

        return id
    }

    override fun deviceSupportsPasskeys(): Boolean = devicePasskeysSupported()

    /**
     * Send the engine the session each time the client reports a change. Each send waits for the
     * engine's answer, and the client keeps only its latest change meanwhile, so a burst of
     * changes reaches Dart as the session after the burst.
     */
    private suspend fun watch(id: Long, client: CanopyDirectClient) {
        client.changes().collect {
            val snapshot = client.getSnapshot().toDirectMessage()

            try {
                flutterApi.onChange(id, snapshot)
            } catch (_: FlutterError) {
                // The engine could not take it (it is shutting down); the next change is sent.
            }
        }
    }

    /** Called by the registry, on a background thread, when client `id`'s session ended. */
    fun sessionEnded(id: Long, error: CanopyError) {
        scope.launch {
            try {
                flutterApi.onSessionEnd(id, error.toMessage())
            } catch (_: FlutterError) {
                // The engine could not take it (it is shutting down).
            }
        }
    }

    /** The engine detached: stop its work and its notifications, and release its clients. */
    fun detach() {
        scope.cancel()
        watching.clear()
        DirectClientRegistry.release(this)
    }

    override suspend fun start(client: Long, url: String?) = call(client) { start(url) }

    override suspend fun getConfig(client: Long) = call(client) { getConfig() }

    override suspend fun getText(client: Long, language: String?, form: String?) =
        call(client) { getText(language, form) }

    override suspend fun getTheme(client: Long) = call(client) { getTheme() }

    override suspend fun solveCaptcha(client: Long) = call(client) { solveCaptcha() }

    override suspend fun signInWithPassword(
        client: Long,
        email: String,
        password: String,
        captchaToken: String?,
        organization: String?,
    ) = call(client) { signInWithPassword(email, password, captchaToken, organization) }

    override suspend fun signInWithSsoRecoveryCode(client: Long, email: String, code: String) =
        call(client) { signInWithSsoRecoveryCode(email, code) }

    override suspend fun signUp(
        client: Long,
        email: String,
        password: String,
        firstName: String?,
        lastName: String?,
        profile: Map<String, SignupAnswerMessage>?,
        captchaToken: String?,
        language: String?,
    ) = call(client) {
        signUp(email, password, firstName, lastName, profile, captchaToken, language)
    }

    override suspend fun requestEmailCode(
        client: Long,
        email: String,
        captchaToken: String?,
        language: String?,
    ) = call(client) { requestEmailCode(email, captchaToken, language) }

    override suspend fun signInWithEmailCode(
        client: Long,
        email: String,
        code: String,
        organization: String?,
    ) = call(client) { signInWithEmailCode(email, code, organization) }

    override suspend fun verifyMfaCode(
        client: Long,
        challengeToken: String,
        factor: MfaCodeFactorMessage,
        code: String,
        rememberDevice: Boolean?,
    ) = call(client) { verifyMfaCode(challengeToken, factor, code, rememberDevice) }

    override suspend fun verifyMfaWebAuthn(
        client: Long,
        challengeToken: String,
        rememberDevice: Boolean?,
    ) = call(client) { verifyMfaWebAuthn(challengeToken, rememberDevice) }

    override suspend fun sendMfaEmailCode(
        client: Long,
        challengeToken: String,
        language: String?,
    ) = call(client) { sendMfaEmailCode(challengeToken, language) }

    override suspend fun enrollTotp(
        client: Long,
        enrollmentToken: String,
        code: String,
        label: String?,
    ) = call(client) { enrollTotp(enrollmentToken, code, label) }

    override suspend fun enrollWebAuthn(client: Long, enrollmentToken: String, label: String?) =
        call(client) { enrollWebAuthn(enrollmentToken, label) }

    override suspend fun signInWithPasskey(client: Long, organization: String?) =
        call(client) { signInWithPasskey(organization) }

    override suspend fun completeProfile(
        client: Long,
        completionToken: String,
        firstName: String?,
        lastName: String?,
        profile: Map<String, SignupAnswerMessage>?,
    ) = call(client) { completeProfile(completionToken, firstName, lastName, profile) }

    override suspend fun switchOrganization(client: Long, organizationId: String) =
        call(client) { switchOrganization(organizationId) }

    override suspend fun signOut(client: Long) = call(client) { signOut() }

    override suspend fun verifyEmail(client: Long, token: String) =
        call(client) { verifyEmail(token) }

    override suspend fun verifyEmailCode(client: Long, email: String, code: String) =
        call(client) { verifyEmailCode(email, code) }

    override suspend fun resendVerificationEmail(client: Long, email: String, language: String?) =
        call(client) { resendVerificationEmail(email, language) }

    override suspend fun checkEmailVerificationLink(client: Long, token: String) =
        call(client) { checkEmailVerificationLink(token) }

    override suspend fun resendVerificationLink(client: Long, token: String, language: String?) =
        call(client) { resendVerificationLink(token, language) }

    override suspend fun requestPasswordReset(client: Long, email: String, language: String?) =
        call(client) { requestPasswordReset(email, language) }

    override suspend fun requestPasswordResetCode(
        client: Long,
        email: String,
        language: String?,
    ) = call(client) { requestPasswordResetCode(email, language) }

    override suspend fun checkPasswordResetLink(client: Long, token: String) =
        call(client) { checkPasswordResetLink(token) }

    override suspend fun resetPassword(client: Long, token: String, password: String) =
        call(client) { resetPassword(token, password) }

    override suspend fun resetPasswordWithCode(
        client: Long,
        email: String,
        code: String,
        password: String,
    ) = call(client) { resetPasswordWithCode(email, code, password) }

    override suspend fun getAccessToken(client: Long) = call(client) { getAccessToken() }

    override suspend fun refresh(client: Long) = call(client) { refresh() }

    override suspend fun getSnapshot(client: Long) = call(client) { getSnapshot() }

    override suspend fun isSignedIn(client: Long) = call(client) { isSignedIn() }

    override suspend fun getIdentity(client: Long) = call(client) { getIdentity() }

    override suspend fun getAccessTokenClaims(client: Long) =
        call(client) { getAccessTokenClaims() }

    override suspend fun checkPermissions(client: Long, checks: List<CheckMessage>) =
        call(client) { checkPermissions(checks) }

    override suspend fun getPermissionState(client: Long, check: CheckMessage) =
        call(client) { getPermissionState(check) }

    override suspend fun listPermissions(client: Long) = call(client) { listPermissions() }

    override suspend fun listOrganizations(client: Long) = call(client) { listOrganizations() }

    override suspend fun getOrganizationsState(client: Long) =
        call(client) { getOrganizationsState() }

    override suspend fun getInvitation(client: Long, token: String) =
        call(client) { getInvitation(token) }

    override suspend fun acceptInvitation(
        client: Long,
        token: String,
        firstName: String?,
        lastName: String?,
        profile: Map<String, SignupAnswerMessage>?,
        password: String?,
        language: String?,
    ) = call(client) { acceptInvitation(token, firstName, lastName, profile, password, language) }

    override suspend fun resolveSso(client: Long, email: String) =
        call(client) { resolveSso(email) }

    override suspend fun ssoSignInUrl(
        client: Long,
        connectionId: String,
        type: SsoTypeMessage,
        returnUrl: String,
        organization: String?,
        language: String?,
    ) = call(client) { ssoSignInUrl(connectionId, type, returnUrl, organization, language) }

    override suspend fun socialSignInUrl(
        client: Long,
        provider: String,
        returnUrl: String,
        organization: String?,
        language: String?,
    ) = call(client) { socialSignInUrl(provider, returnUrl, organization, language) }

    override suspend fun signInWithSso(
        client: Long,
        connectionId: String,
        type: SsoTypeMessage,
        returnUrl: String,
        organization: String?,
        language: String?,
    ) = call(client) { signInWithSso(connectionId, type, returnUrl, organization, language) }

    override suspend fun signInWithSocial(
        client: Long,
        provider: String,
        returnUrl: String,
        organization: String?,
        language: String?,
    ) = call(client) { signInWithSocial(provider, returnUrl, organization, language) }

    override suspend fun getProfile(client: Long) = call(client) { getProfile() }

    override suspend fun updateProfile(
        client: Long,
        firstName: String?,
        lastName: String?,
        profile: Map<String, SignupAnswerMessage?>?,
        version: Long,
    ) = call(client) { updateProfile(firstName, lastName, profile, version) }

    override suspend fun getSecurity(client: Long) = call(client) { getSecurity() }

    override suspend fun changePassword(
        client: Long,
        currentPassword: String,
        newPassword: String,
    ) = call(client) { changePassword(currentPassword, newPassword) }

    override suspend fun setPassword(client: Long, newPassword: String) =
        call(client) { setPassword(newPassword) }

    override suspend fun requestEmailChange(
        client: Long,
        newEmail: String,
        currentPassword: String?,
        language: String?,
    ) = call(client) { requestEmailChange(newEmail, currentPassword, language) }

    override suspend fun confirmEmailChange(client: Long, code: String) =
        call(client) { confirmEmailChange(code) }

    override suspend fun listSessions(client: Long, page: Long?, take: Long?) =
        call(client) { listSessions(page, take) }

    override suspend fun revokeSession(client: Long, id: String) =
        call(client) { revokeSession(id) }

    override suspend fun revokeOtherSessions(client: Long) = call(client) { revokeOtherSessions() }

    override suspend fun revokeAllSessions(client: Long) = call(client) { revokeAllSessions() }

    override suspend fun listMfaFactors(client: Long) = call(client) { listMfaFactors() }

    override suspend fun startTotpEnrollment(client: Long) = call(client) { startTotpEnrollment() }

    override suspend fun verifyTotpEnrollment(
        client: Long,
        enrollmentToken: String,
        code: String,
        label: String,
        language: String?,
    ) = call(client) { verifyTotpEnrollment(enrollmentToken, code, label, language) }

    override suspend fun removeMfaFactor(client: Long, id: String, language: String?) =
        call(client) { removeMfaFactor(id, language) }

    override suspend fun addSecurityKey(client: Long, label: String, language: String?) =
        call(client) { addSecurityKey(label, language) }

    override suspend fun addSignInPasskey(client: Long, label: String, language: String?) =
        call(client) { addSignInPasskey(label, language) }

    override suspend fun regenerateRecoveryCodes(client: Long, language: String?) =
        call(client) { regenerateRecoveryCodes(language) }

    override suspend fun listTrustedDevices(client: Long) = call(client) { listTrustedDevices() }

    override suspend fun revokeTrustedDevice(client: Long, id: String) =
        call(client) { revokeTrustedDevice(id) }

    override suspend fun revokeAllTrustedDevices(client: Long) =
        call(client) { revokeAllTrustedDevices() }

    override suspend fun stepUpWithTotp(client: Long, code: String) =
        call(client) { stepUpWithTotp(code) }

    override suspend fun stepUpWithRecoveryCode(client: Long, code: String) =
        call(client) { stepUpWithRecoveryCode(code) }

    override suspend fun stepUpWithPassword(client: Long, password: String) =
        call(client) { stepUpWithPassword(password) }

    override suspend fun sendStepUpEmailCode(client: Long, language: String?) =
        call(client) { sendStepUpEmailCode(language) }

    override suspend fun stepUpWithEmailCode(client: Long, code: String) =
        call(client) { stepUpWithEmailCode(code) }

    override suspend fun stepUpWithPasskey(client: Long) = call(client) { stepUpWithPasskey() }

    override suspend fun hasStepUp(client: Long) = call(client) { hasStepUp() }

    override suspend fun clearStepUp(client: Long) = call(client) { clearStepUp() }

    override suspend fun listLinkedAccounts(client: Long) = call(client) { listLinkedAccounts() }

    override suspend fun unlinkSocialAccount(client: Long, id: String, currentPassword: String?) =
        call(client) { unlinkSocialAccount(id, currentPassword) }

    override suspend fun socialLinkUrl(
        client: Long,
        provider: String,
        returnUrl: String,
        currentPassword: String?,
    ) = call(client) { socialLinkUrl(provider, returnUrl, currentPassword) }

    override suspend fun linkSocialAccount(
        client: Long,
        provider: String,
        returnUrl: String,
        currentPassword: String?,
    ) = call(client) { linkSocialAccount(provider, returnUrl, currentPassword) }

    private fun clientOf(id: Long): CanopyDirectClient =
        DirectClientRegistry.client(id)
            ?: throw FlutterError(
                "no_client",
                "No Canopy Direct API client is open with the handle $id.",
            )

    /**
     * Run `block` on client `id` in this engine's scope, so detaching cancels it, and throw any
     * failure as the channel's error.
     */
    private suspend fun <T> call(id: Long, block: suspend DirectCalls.() -> T): T {
        val calls = DirectCalls(clientOf(id))
        val work =
            scope.async {
                try {
                    calls.block()
                } catch (error: Throwable) {
                    throw channelErrorOf(error)
                }
            }

        return work.await()
    }
}
