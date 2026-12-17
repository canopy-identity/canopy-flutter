package com.canopyio.flutter

import android.content.Context
import android.content.ContextWrapper
import com.canopyio.CanopyDirectClient
import com.canopyio.InMemoryTokenStore
import java.io.File
import java.io.IOException
import java.nio.file.Files
import java.util.Base64
import java.util.Collections
import kotlinx.coroutines.runBlocking
import org.json.JSONArray
import org.json.JSONObject
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test

/**
 * The plugin's side of the Direct API channel, against a real `CanopyDirectClient` made through its
 * public constructor, whose base URL is a server on the loopback address: what a call answers
 * crosses as the message Dart reads, and a failure as the channel error Dart reads.
 */
class DirectBridgeTest {
    private lateinit var server: ReplayServer
    private lateinit var files: File
    private val requests: MutableList<ServedRequest> = Collections.synchronizedList(ArrayList())

    @Before
    fun startServer() {
        files = Files.createTempDirectory("canopy-direct").toFile()
        server = ReplayServer { request ->
            requests += request

            when (request.method to request.target.substringBefore('?')) {
                "POST" to "/v1/identity/auth/login" -> ServedResponse(200, JSON, signedIn())
                "POST" to EVALUATE_PATH -> ServedResponse(200, JSON, evaluated(request.body))
                "POST" to "/v1/identity/auth/register" -> ServedResponse(400, JSON, REFUSED_FIELDS)
                "POST" to "/v1/identity/auth/accept-invite" ->
                    ServedResponse(400, JSON, WINDOW_ENDED)
                else -> ServedResponse(404, JSON, """{"error":{"code":"not_found"}}""")
            }
        }
    }

    @After
    fun stopServer() {
        server.close()
        files.deleteRecursively()
    }

    @Test
    fun aSignInCrossesAsAStepWithNoSessionToken() = runBlocking {
        val store = InMemoryTokenStore()
        val calls = DirectCalls(client(store))

        val step = calls.signInWithPassword("ada@example.com", "made-up-password", null, null)

        assertEquals(SignInStepKind.SIGNED_IN, step.kind)
        assertEquals("ada@example.com", step.identity?.email)
        assertNull(step.challengeToken)
        assertEquals(StatusMessage.SIGNED_IN, calls.getSnapshot().status)
        assertEquals("identity-1", calls.getSnapshot().identity?.id)
        assertEquals(accessToken(), calls.getAccessToken())
        assertEquals("identity-1", calls.getAccessTokenClaims()?.get("sub"))
        // The refresh token stays in the store the client was given.
        assertTrue(String(store.read()!!, Charsets.UTF_8).contains("made-up-refresh-token"))
    }

    @Test
    fun aFrameOfChecksLeavesInOneEvaluateRequest() = runBlocking {
        val calls = DirectCalls(client(InMemoryTokenStore()))

        calls.signInWithPassword("ada@example.com", "made-up-password", null, null)

        val checks = (0 until 6).map { CheckMessage(permission = "deals.edit", nodeId = "node-$it") }
        val results = calls.checkPermissions(checks)

        assertEquals(checks.map { allowed(it.nodeId.orEmpty()) }, results.map { it.allowed })
        assertEquals(1, requests.count { it.target == EVALUATE_PATH })
    }

    @Test
    fun aRefusedSignUpCrossesWithItsFieldProblems() = runBlocking {
        val calls = DirectCalls(client(InMemoryTokenStore()))
        val error =
            try {
                calls.signUp("ada@example.com", "made-up-password", null, "Byron", null, null, null)
                null
            } catch (thrown: Throwable) {
                channelErrorOf(thrown) as FlutterError
            }
        val message = error?.details as ErrorMessage

        assertEquals("canopy", error.code)
        assertEquals(ErrorKind.REFUSED, message.kind)
        assertEquals("auth.signup_fields_invalid", message.code)
        assertEquals(400L, message.status)
        assertEquals(
            listOf("first_name" to "required", "last_name" to "not_asked"),
            message.signupFieldProblems?.map { it.key to it.code },
        )
    }

    @Test
    fun anEndedInvitationCrossesWithWhenItsAccessEnded() = runBlocking {
        val calls = DirectCalls(client(InMemoryTokenStore()))
        val error =
            try {
                calls.acceptInvitation("made-up-invitation", null, null, null, null, null)
                null
            } catch (thrown: Throwable) {
                channelErrorOf(thrown) as FlutterError
            }
        val message = error?.details as ErrorMessage

        assertEquals("invite.window_ended", message.code)
        assertEquals("2026-11-30T00:00:00.000Z", message.effectiveTo)
    }

    @Test
    fun anUnexpectedErrorCrossesByItsTypeAlone() {
        val error = channelErrorOf(IOException("Could not read made-up-marker.")) as FlutterError
        val message = error.details as ErrorMessage

        assertEquals(ErrorKind.REFUSED, message.kind)
        assertEquals("server_error", message.code)
        assertEquals("Failed with java.io.IOException.", message.detail)
        assertFalse(error.message.orEmpty().contains("made-up-marker"))
    }

    @Test
    fun aDeviceRunsPasskeysFromAndroid9() {
        assertFalse(devicePasskeysSupported(27))
        assertTrue(devicePasskeysSupported(28))
        assertTrue(devicePasskeysSupported(35))
    }

    @Test
    fun anAnswerWithNoValueIsRefusedBeforeAnythingIsSent() = runBlocking {
        val calls = DirectCalls(client(InMemoryTokenStore()))
        val error =
            try {
                calls.signUp(
                    "ada@example.com",
                    "made-up-password",
                    null,
                    null,
                    mapOf("team" to SignupAnswerMessage()),
                    null,
                    null,
                )
                null
            } catch (thrown: Throwable) {
                channelErrorOf(thrown) as FlutterError
            }

        assertEquals(ErrorKind.REFUSED, (error?.details as ErrorMessage).kind)
        assertTrue(requests.isEmpty())
    }

    private fun client(store: InMemoryTokenStore): CanopyDirectClient =
        CanopyDirectClient(
            context = TestContext(files),
            publishableKey = "pk_test_native",
            baseUrl = server.origin,
            tokenStore = store,
        )

    private fun signedIn(): String =
        JSONObject()
            .put(
                "data",
                JSONObject()
                    .put("requires_mfa_challenge", false)
                    .put("expires_in", 900)
                    .put(
                        "identity",
                        JSONObject()
                            .put("id", "identity-1")
                            .put("email", "ada@example.com")
                            .put("first_name", "Ada")
                            .put("last_name", "Lovelace"),
                    )
                    .put("access_token", accessToken())
                    .put("token_type", "Bearer")
                    .put("refresh_token", "made-up-refresh-token"),
            )
            .toString()

    private fun evaluated(body: String): String {
        val checks = JSONObject(body).getJSONArray("checks")
        val items = JSONArray()

        for (index in 0 until checks.length()) {
            val nodeId = checks.getJSONObject(index).optString("node_id", "")

            items.put(JSONObject().put("allowed", allowed(nodeId)))
        }

        return JSONObject().put("items", items).toString()
    }

    /** An access token carrying no `permissions` claim, so every check goes to the API. */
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
        const val EVALUATE_PATH = "/v1/identity/auth/me/permissions/evaluate"
        val JSON = mapOf("Content-Type" to "application/json")
        const val REFUSED_FIELDS =
            """{"error":{"statusCode":400,"code":"auth.signup_fields_invalid",""" +
                """"message":"Some fields are refused","data":{"fields":[""" +
                """{"key":"first_name","code":"required","message":"first_name is required"},""" +
                """{"key":"last_name","code":"not_asked","message":"last_name is not asked"}""" +
                """]}}}"""
        const val WINDOW_ENDED =
            """{"error":{"statusCode":400,"code":"invite.window_ended",""" +
                """"message":"The invitation's access has ended",""" +
                """"data":{"effective_to":"2026-11-30T00:00:00.000Z"}}}"""

        /** The server's answer for a check at [nodeId]: allowed at the even-numbered nodes. */
        fun allowed(nodeId: String): Boolean {
            val number = nodeId.removePrefix("node-").toIntOrNull() ?: return false

            return number % 2 == 0
        }
    }
}
