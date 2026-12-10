package com.canopyio.flutter

import android.content.Context
import android.content.ContextWrapper
import com.canopyio.CanopyDirectClient
import com.canopyio.InMemoryTokenStore
import java.io.File
import java.nio.file.Files
import java.time.Instant
import java.time.temporal.ChronoUnit
import java.util.Base64
import java.util.Collections
import kotlinx.coroutines.runBlocking
import org.json.JSONObject
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test

/**
 * The account calls of the plugin's side of the Direct API channel, against a real
 * `CanopyDirectClient` made through its public constructor, whose base URL is a server on the
 * loopback address: each read crosses as the message Dart reads, field for field, each change
 * sends what Dart gave it, and a refusal crosses as the channel error Dart reads.
 */
class DirectAccountBridgeTest {
    private lateinit var server: ReplayServer
    private lateinit var files: File
    private val requests: MutableList<ServedRequest> = Collections.synchronizedList(ArrayList())

    /** Answers a route the defaults below do not, by method and path. */
    private val answers = HashMap<Pair<String, String>, ServedResponse>()

    @Before
    fun startServer() {
        files = Files.createTempDirectory("canopy-direct").toFile()
        server = ReplayServer { request ->
            requests += request

            val route = request.method to request.target.substringBefore('?')

            answers[route]
                ?: when (route) {
                    "POST" to "$AUTH/login" -> ServedResponse(200, JSON, signedIn())
                    "GET" to "$AUTH/me" -> ServedResponse(200, JSON, data(PROFILE))
                    "GET" to "$AUTH/me/security" -> ServedResponse(200, JSON, data(SECURITY))
                    "GET" to "$AUTH/sessions" -> ServedResponse(200, JSON, SESSIONS)
                    "POST" to "$AUTH/sessions/revoke-others" ->
                        ServedResponse(200, JSON, data("""{"revoked_count":2}"""))
                    "GET" to "$AUTH/mfa/factors" -> ServedResponse(200, JSON, items(FACTOR))
                    "POST" to "$AUTH/mfa/totp/enroll/start" ->
                        ServedResponse(200, JSON, data(TOTP_START))
                    "POST" to "$AUTH/mfa/totp/enroll/verify" ->
                        ServedResponse(200, JSON, data(FACTOR_ENROLLED))
                    "POST" to "$AUTH/mfa/recovery-codes/regenerate" ->
                        ServedResponse(200, JSON, data(RECOVERY_CODES))
                    "GET" to "$AUTH/mfa/trusted-devices" ->
                        ServedResponse(200, JSON, items(TRUSTED_DEVICE))
                    "POST" to "$AUTH/mfa/step-up" -> ServedResponse(200, JSON, data(STEP_UP))
                    "GET" to "$AUTH/social-links" -> ServedResponse(200, JSON, items(LINKED))
                    else -> ServedResponse(204)
                }
        }
    }

    @After
    fun stopServer() {
        server.close()
        files.deleteRecursively()
    }

    // Saving the profile (`PATCH`) is proved on a device by the integration tests: the JVM's
    // HttpURLConnection, unlike Android's, refuses the method before sending anything.

    @Test
    fun theProfileCrossesFieldForField() = runBlocking {
        val profile = signedInCalls().getProfile()

        assertEquals("identity-1", profile.id)
        assertEquals("ada@example.com", profile.email)
        assertEquals("Ada", profile.firstName)
        assertEquals("Lovelace", profile.lastName)
        assertEquals("https://example.test/ada.png", profile.avatarUrl)
        assertTrue(profile.emailVerified)
        assertFalse(profile.hasPassword)
        assertTrue(profile.emailManagedBySso)
        assertFalse(profile.nameManaged)
        assertEquals("engines", profile.profile["team"]?.text)
        assertEquals(36.0, profile.profile["age"]?.number)
        assertEquals(true, profile.profile["newsletter"]?.flag)
        assertEquals(7L, profile.version)
        assertEquals("2026-01-02T03:04:05.000Z", profile.createdAt)
    }

    @Test
    fun theSecurityCrossesWithItsRawValues() = runBlocking {
        val security = signedInCalls().getSecurity()

        assertTrue(security.twoStepEnabled)
        assertEquals(3L, security.recoveryCodesRemaining)
        assertTrue(security.canAddSecondFactor)
        assertEquals(listOf("totp", "webauthn"), security.secondFactorKinds)
        assertFalse(security.canAddSignInPasskey)
        assertTrue(security.canSetPassword)
        assertFalse(security.canChangePassword)
        assertTrue(security.canChangeEmail)
        assertEquals(listOf("webauthn", "email_code"), security.stepUpProofs)
        assertEquals(
            listOf(Triple("google", "google", "Google")),
            security.linkableSocialProviders.map { Triple(it.slug, it.kind, it.label) },
        )
    }

    @Test
    fun sessionsCrossAsAPageAndEndOnRequest() = runBlocking {
        val calls = signedInCalls()
        val page = calls.listSessions(2L, 5L)

        assertEquals("/v1/identity/auth/sessions?page=2&take=5", requests.last().target)
        assertEquals(listOf("session-1", "session-2"), page.sessions.map { it.id })
        assertEquals(listOf(true, false), page.sessions.map { it.isCurrent })
        assertEquals("203.0.113.9", page.sessions.first().ipAddress)
        assertNull(page.sessions.last().userAgent)
        assertEquals(2L, page.pagination.page)
        assertEquals(5L, page.pagination.take)
        assertEquals(7L, page.pagination.itemCount)
        assertEquals(2L, page.pagination.pageCount)
        assertTrue(page.pagination.hasPreviousPage)
        assertFalse(page.pagination.hasNextPage)

        calls.revokeSession("session 2")

        assertEquals("/v1/identity/auth/sessions/session%202", requests.last().target)
        assertEquals(2L, calls.revokeOtherSessions())

        calls.revokeAllSessions()

        assertEquals("$AUTH/sessions/revoke-all", requests.last().target)
        assertEquals(StatusMessage.SIGNED_OUT, calls.getSnapshot().status)
        assertEquals("session_revoked", calls.getSnapshot().error?.code)
    }

    @Test
    fun factorsAndDevicesCrossFieldForField() = runBlocking {
        val calls = signedInCalls()
        val factor = calls.listMfaFactors().single()

        assertEquals("factor-1", factor.id)
        assertEquals("webauthn", factor.type)
        assertEquals("This phone", factor.label)
        assertEquals("2026-02-01T00:00:00.000Z", factor.enrolledAt)
        assertNull(factor.lastUsedAt)
        assertEquals("example.test", factor.webauthnRpId)
        assertFalse(factor.secondFactor)
        assertTrue(factor.allowed)
        assertTrue(factor.countsAsSecondFactor)

        val start = calls.startTotpEnrollment()

        assertEquals("enrollment-1", start.enrollmentToken)
        assertEquals("otpauth://totp/Canopy:ada", start.otpauthUri)
        assertEquals("JBSWY3DP", start.manualEntryKey)

        val enrolled = calls.verifyTotpEnrollment("enrollment-1", "123456", "Phone", "de")
        val verify = JSONObject(requests.last().body)

        assertEquals("totp-1", enrolled.factor.id)
        assertEquals("totp", enrolled.factor.type)
        assertEquals(listOf("code-1", "code-2"), enrolled.recoveryCodes)
        assertEquals(4L, enrolled.recoveryCodesGeneration)
        assertEquals("Phone", verify.getString("label"))
        assertEquals("de", verify.getString("language"))

        val codes = calls.regenerateRecoveryCodes(null)

        assertEquals(listOf("code-3"), codes.recoveryCodes)
        assertEquals(5L, codes.recoveryCodesGeneration)

        calls.removeMfaFactor("factor-1", null)

        assertEquals("DELETE", requests.last().method)
        assertEquals("$AUTH/mfa/factors/factor-1", requests.last().target)

        val device = calls.listTrustedDevices().single()

        assertEquals("device-1", device.id)
        assertEquals("environment-1", device.environmentId)
        assertEquals("Chrome on Android", device.label)
        assertNull(device.ipAddress)
        assertEquals("2026-03-01T00:00:00.000Z", device.createdAt)
        assertEquals("2026-03-02T00:00:00.000Z", device.lastSeenAt)
        assertEquals("2026-04-01T00:00:00.000Z", device.expiresAt)

        calls.revokeTrustedDevice("device-1")

        assertEquals("$AUTH/mfa/trusted-devices/device-1", requests.last().target)

        calls.revokeAllTrustedDevices()

        assertEquals("DELETE", requests.last().method)
        assertEquals("$AUTH/mfa/trusted-devices", requests.last().target)
    }

    @Test
    fun aStepUpCrossesAsWhenItExpiresAndGoesWithTheNextChange() = runBlocking {
        val calls = signedInCalls()

        assertFalse(calls.hasStepUp())

        val held = calls.stepUpWithPassword("made-up-password")
        val proof = JSONObject(requests.last().body)

        assertEquals(STEP_UP_EXPIRES, held.expiresAt)
        assertEquals("password", proof.getString("factor"))
        assertTrue(calls.hasStepUp())

        calls.setPassword("new-made-up-password")

        assertEquals("$AUTH/set-password", requests.last().target)
        assertEquals("made-up-step-up", header(requests.last(), STEP_UP_HEADER))

        calls.clearStepUp()

        assertFalse(calls.hasStepUp())

        calls.changePassword("made-up-password", "newer-made-up-password")

        assertNull(header(requests.last(), STEP_UP_HEADER))
    }

    @Test
    fun aChangeAskingForAProofCrossesAsItsRefusal() = runBlocking {
        answers["POST" to "$AUTH/change-email"] =
            ServedResponse(
                403,
                JSON,
                """{"error":{"statusCode":403,"code":"mfa.step_up_required",""" +
                    """"message":"Prove it is you first"}}""",
            )

        val message = refusal {
            signedInCalls().requestEmailChange("ada@example.org", null, "fr")
        }

        assertEquals("mfa.step_up_required", message.code)
        assertEquals(403L, message.status)
        assertEquals("fr", JSONObject(requests.last().body).getString("language"))
    }

    @Test
    fun linkedAccountsCrossAndUnlinkWithThePassword() = runBlocking {
        val calls = signedInCalls()
        val account = calls.listLinkedAccounts().single()

        assertEquals("link-1", account.id)
        assertEquals("Google", account.label)
        assertEquals("google", account.slug)
        assertEquals("google", account.kind)

        calls.unlinkSocialAccount("link-1", "made-up-password")

        assertEquals("DELETE", requests.last().method)
        assertEquals("$AUTH/social-links/link-1", requests.last().target)
        assertEquals(
            "made-up-password",
            JSONObject(requests.last().body).getString("current_password"),
        )
    }

    @Test
    fun anAccountCallWhileSignedOutSendsNothing() = runBlocking {
        val message = refusal { DirectCalls(client()).getProfile() }

        assertEquals("login_required", message.code)
        assertTrue(requests.isEmpty())
    }

    private suspend fun signedInCalls(): DirectCalls {
        val calls = DirectCalls(client())

        calls.signInWithPassword("ada@example.com", "made-up-password", null, null)

        return calls
    }

    /** What `body` fails with, as Dart reads it. */
    private suspend fun refusal(body: suspend () -> Unit): ErrorMessage {
        val error =
            try {
                body()
                null
            } catch (thrown: Throwable) {
                channelErrorOf(thrown) as FlutterError
            }

        assertEquals("canopy", error?.code)

        return error?.details as ErrorMessage
    }

    private fun header(request: ServedRequest, name: String): String? =
        request.headers.entries.firstOrNull { it.key.equals(name, ignoreCase = true) }?.value

    private fun client(): CanopyDirectClient =
        CanopyDirectClient(
            context = TestContext(files),
            publishableKey = "pk_test_native",
            baseUrl = server.origin,
            tokenStore = InMemoryTokenStore(),
        )

    private fun signedIn(): String =
        data(
            """{"requires_mfa_challenge":false,"expires_in":900,""" +
                """"identity":{"id":"identity-1","email":"ada@example.com",""" +
                """"first_name":"Ada","last_name":"Lovelace"},""" +
                """"access_token":"${accessToken()}","token_type":"Bearer",""" +
                """"refresh_token":"made-up-refresh-token"}"""
        )

    private fun accessToken(): String {
        val encoder = Base64.getUrlEncoder().withoutPadding()
        val header = encoder.encodeToString("""{"alg":"none","typ":"JWT"}""".toByteArray())
        val exp = System.currentTimeMillis() / 1000 + 3600
        val claims =
            encoder.encodeToString(
                """{"sub":"identity-1","type":"identity","exp":$exp}""".toByteArray()
            )

        return "$header.$claims.signature"
    }

    /** The only context the client reads: its application context, and private storage. */
    private class TestContext(private val files: File) : ContextWrapper(null) {
        override fun getApplicationContext(): Context = this

        override fun getNoBackupFilesDir(): File = files

        override fun getFilesDir(): File = files
    }

    private companion object {
        const val AUTH = "/v1/identity/auth"
        const val STEP_UP_HEADER = "x-mfa-step-up-token"
        val JSON = mapOf("Content-Type" to "application/json")

        /** An hour from now, far enough ahead for the proof to be held. */
        val STEP_UP_EXPIRES: String =
            Instant.now().plusSeconds(3600).truncatedTo(ChronoUnit.SECONDS).toString()

        fun data(json: String): String = """{"data":$json}"""

        fun items(json: String): String = """{"items":[$json]}"""

        const val PROFILE =
            """{"id":"identity-1","email":"ada@example.com","first_name":"Ada",""" +
                """"last_name":"Lovelace","avatar_url":"https://example.test/ada.png",""" +
                """"email_verified":true,"has_password":false,"email_managed_by_sso":true,""" +
                """"name_managed":false,"profile":{"team":"engines","age":36,""" +
                """"newsletter":true},"version":7,"created_at":"2026-01-02T03:04:05.000Z"}"""

        const val SECURITY =
            """{"two_step_enabled":true,"recovery_codes_remaining":3,""" +
                """"can_add_second_factor":true,"second_factor_kinds":["totp","webauthn"],""" +
                """"can_add_sign_in_passkey":false,"can_set_password":true,""" +
                """"can_change_password":false,"can_change_email":true,""" +
                """"step_up_proofs":["webauthn","email_code"],""" +
                """"linkable_social_providers":[""" +
                """{"slug":"google","kind":"google","label":"Google"}]}"""

        const val SESSIONS =
            """{"items":[{"id":"session-1","ip_address":"203.0.113.9",""" +
                """"user_agent":"Canopy test","is_current":true,""" +
                """"created_at":"2026-01-01T00:00:00.000Z",""" +
                """"expires_at":"2026-02-01T00:00:00.000Z"},""" +
                """{"id":"session-2","is_current":false,""" +
                """"created_at":"2026-01-03T00:00:00.000Z",""" +
                """"expires_at":"2026-02-03T00:00:00.000Z"}],""" +
                """"pagination":{"page":2,"take":5,"item_count":7,"page_count":2,""" +
                """"has_previous_page":true,"has_next_page":false}}"""

        const val FACTOR =
            """{"id":"factor-1","type":"webauthn","label":"This phone",""" +
                """"enrolled_at":"2026-02-01T00:00:00.000Z","webauthn_rp_id":"example.test",""" +
                """"second_factor":false,"allowed":true,"counts_as_second_factor":true}"""

        const val TOTP_START =
            """{"enrollment_token":"enrollment-1","otpauth_uri":"otpauth://totp/Canopy:ada",""" +
                """"manual_entry_key":"JBSWY3DP"}"""

        const val FACTOR_ENROLLED =
            """{"factor":{"id":"totp-1","type":"totp","label":"Phone",""" +
                """"enrolled_at":"2026-02-02T00:00:00.000Z","second_factor":true},""" +
                """"recovery_codes":["code-1","code-2"],"recovery_codes_generation":4}"""

        const val RECOVERY_CODES = """{"recovery_codes":["code-3"],"recovery_codes_generation":5}"""

        const val TRUSTED_DEVICE =
            """{"id":"device-1","environment_id":"environment-1",""" +
                """"label":"Chrome on Android","created_at":"2026-03-01T00:00:00.000Z",""" +
                """"last_seen_at":"2026-03-02T00:00:00.000Z",""" +
                """"expires_at":"2026-04-01T00:00:00.000Z"}"""

        val STEP_UP: String
            get() = """{"step_up_token":"made-up-step-up","expires_at":"$STEP_UP_EXPIRES"}"""

        const val LINKED =
            """{"id":"link-1","label":"Google","slug":"google","kind":"google",""" +
                """"email":"ada@gmail.example","linked_at":"2026-05-01T00:00:00.000Z"}"""
    }
}
