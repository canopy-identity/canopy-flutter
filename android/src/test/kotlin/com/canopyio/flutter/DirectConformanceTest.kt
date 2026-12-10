package com.canopyio.flutter

import android.content.Context
import android.content.ContextWrapper
import com.canopyio.CanopyDirectClient
import com.canopyio.InMemoryTokenStore
import java.io.File
import java.net.URLEncoder
import java.nio.file.Files
import kotlin.coroutines.cancellation.CancellationException
import kotlinx.coroutines.runBlocking
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertTrue
import org.junit.Assume.assumeTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.junit.runners.Parameterized

/**
 * The Direct API conformance cases Canopy publishes, replayed through the plugin's side of the
 * channel: each call is the one Dart makes, run by [DirectCalls] on a real `CanopyDirectClient`
 * made through its public constructor, and each answer is read from the message Dart would
 * receive, failures from the channel error [channelErrorOf] makes. The client's base URL is a
 * loopback server that checks each request against the case and answers with the recorded
 * response. Nothing in the SDK is replaced.
 *
 * `test/resources/direct-conformance.json` is a copy of the bundle the Canopy SDK for Android
 * replays, made as CONTRIBUTING.md says; it is never edited by hand.
 */
class DirectConformanceTest {
    /** A replayer refuses a version of the format it does not know. */
    @Test
    fun bundleIsVersionOne() {
        assertEquals(1L, DirectCases.bundle["version"])
    }

    /** Every case is replayed or skipped with a reason, never dropped. */
    @Test
    fun everyCaseIsReplayedOrSkipped() {
        val names = DirectCases.caseNames
        val replayed = DirectCases.cases.filter { DirectCases.skipReason(it) == null }

        assertFalse(names.isEmpty())
        assertEquals(names.size, names.toSet().size)
        assertTrue(replayed.isNotEmpty())
    }
}

/** Every case the plugin's bridge on Android can reach, replayed, the rest skipped by reason. */
@RunWith(Parameterized::class)
class DirectConformanceReplayTest(private val name: String) {
    @Test
    fun replay() {
        val testCase = DirectCases.cases.first { it["name"] == name }
        val reason = DirectCases.skipReason(testCase)

        assumeTrue("$name is not replayed through the bridge: $reason", reason == null)

        val problems = runBlocking { BridgeReplay(testCase).run() }

        assertEquals("$name:\n${problems.joinToString("\n")}", emptyList<String>(), problems)
    }

    companion object {
        @JvmStatic
        @Parameterized.Parameters(name = "{0}")
        fun names(): List<String> = DirectCases.caseNames
    }
}

/** The bundle, and which cases the bridge's replay runs. */
internal object DirectCases {
    /**
     * What a client on the bridge can do: an installed app with a native publishable key, keeping
     * the refresh token in its own storage and drawing its own form. The passkey ceremonies run
     * through the platform's authenticator, which the public constructor does not let a test
     * replace.
     */
    private val CAPABILITIES = setOf("body_refresh_token", "native_form")

    /** The calls of the Direct client the bridge does not carry: the web form's stylesheet. */
    private val NOT_BRIDGED = setOf("get_css")

    val bundle: Any? by lazy {
        val stream = javaClass.classLoader?.getResourceAsStream("direct-conformance.json")

        assertNotNull("direct-conformance.json is not on the test classpath", stream)

        CaseJson.parse(stream!!.bufferedReader().use { it.readText() })
    }

    val cases: List<Any?>
        get() = bundle["cases"] as? List<*> ?: emptyList<Any?>()

    val caseNames: List<String>
        get() = cases.mapNotNull { it["name"] as? String }

    /** Why `testCase` is not replayed through the bridge, or `null` when it is. */
    fun skipReason(testCase: Any?): String? {
        val requires = (testCase["requires"] as? List<*>).orEmpty().map { it.toString() }
        val lacking = requires.filter { it !in CAPABILITIES }
        val steps = (testCase["steps"] as? List<*>).orEmpty()
        val calls = steps.mapNotNull { it["call"]["name"] as? String }.toSet()

        return when {
            lacking.isNotEmpty() -> "the client lacks ${lacking.joinToString()}"
            calls.any { it in NOT_BRIDGED } ->
                "it calls ${calls.filter { it in NOT_BRIDGED }.joinToString()}, not bridged"
            steps.any { it.has("advance_clock_seconds") } ->
                "it moves the clock, and the public constructor takes the system's"
            // The public constructor keeps the remembered device and a sign-in's pending `state`
            // in a Keystore-sealed store, which the JVM the tests run on cannot write.
            "sign_in_with_sso" in calls -> "it keeps a pending state, in the Android Keystore"
            steps.any { it["call"]["args"]["remember_device"] == true } ->
                "it remembers the device, in the Android Keystore"
            steps.any { it["expect"]["session"].has("trusted_device_token") } ->
                "it reads the remembered device, kept in the Android Keystore"
            steps.any { it["call"]["name"] == "start" && it["call"]["args"].has("return_params") } ->
                "it returns to a pending state, kept in the Android Keystore"
            // The JVM's HttpURLConnection, unlike a device's, drops the body of a 401 answer to a
            // request that sends one, so the refusal's code never reaches the client.
            steps.any { step ->
                (step["exchanges"] as? List<*>).orEmpty().any {
                    it["response"]["status"] == 401L && it["request"].has("json")
                }
            } -> "the JVM drops the body of a 401 answer to a request with a body"
            else -> null
        }
    }
}

/** One case's replay: a loopback server, and the client, made again at each reload. */
private class BridgeReplay(private val testCase: Any?) {
    private val world = CaseWorld(testCase, System.currentTimeMillis() / 1000.0)
    private val server = ReplayServer(world::answer)
    private val store = InMemoryTokenStore()
    private val ended: MutableList<ErrorMessage> =
        java.util.Collections.synchronizedList(ArrayList())
    private val files: File = Files.createTempDirectory("canopy-direct").toFile()
    private val problems = ArrayList<String>()
    private var calls = makeCalls()

    /** The bridge's calls over a client as the application makes one at launch. */
    private fun makeCalls(): DirectCalls =
        DirectCalls(
            CanopyDirectClient(
                context = TestContext(files),
                publishableKey = testCase["client"]["publishable_key"] as? String ?: "",
                baseUrl = server.origin,
                tokenStore = store,
                onSessionEnd = { ended += it.toMessage() },
            )
        )

    suspend fun run(): List<String> {
        try {
            (testCase["steps"] as? List<*>).orEmpty().forEachIndexed { index, step ->
                runStep(step, "step $index")
            }
        } finally {
            server.close()
            files.deleteRecursively()
        }

        return problems
    }

    private suspend fun runStep(step: Any?, label: String) {
        if (step.has("reload")) {
            calls = makeCalls()

            return
        }

        val call = world.resolve(step["call"])
        val place = "$label ${call["name"]}"
        val endedFrom = ended.size
        val expect = step["expect"] ?: emptyMap<String, Any?>()

        world.expect(step["exchanges"] as? List<*> ?: emptyList<Any?>())

        val (settled, navigated) = run(call)

        check(settled, expect, place)
        checkNavigation(navigated, expect["navigate"], place)
        checkSession(expect["session"], place)

        val expectedEnded = expect["session_ended"] as? List<*> ?: emptyList<Any?>()
        val reported =
            ended.drop(endedFrom).mapIndexed { index, error ->
                asExpected(errorJson(error), expectedEnded.getOrNull(index))
            }

        expectEqual("$place session ended", reported, CaseJson.canonical(expectedEnded))
        problems += world.takeProblems().map { "$place: $it" }
    }

    // Calls

    /** What a call settled on: `Pair(true, result)`, or `Pair(false, error)`. */
    private suspend fun run(call: Any?): Pair<Pair<Boolean, Any?>, String?> {
        val calls = calls
        val args = call["args"] ?: emptyMap<String, Any?>()
        val text = { key: String -> args[key] as? String }
        val required = { key: String -> args[key] as? String ?: "" }
        val remember = args["remember_device"] as? Boolean
        val navigated: String? = null

        val settled = settle {
            when (call["name"]) {
                "sign_in_with_password" ->
                    stepJson(
                        calls.signInWithPassword(
                            required("email"),
                            required("password"),
                            text("captcha_token"),
                            text("organization"),
                        )
                    )
                "sign_in_with_sso_recovery_code" ->
                    stepJson(calls.signInWithSsoRecoveryCode(required("email"), required("code")))
                "sign_in_with_email_code" ->
                    stepJson(
                        calls.signInWithEmailCode(
                            required("email"),
                            required("code"),
                            text("organization"),
                        )
                    )
                "request_email_code" ->
                    calls
                        .requestEmailCode(required("email"), text("captcha_token"), text("language"))
                        .let { null }
                "sign_up" ->
                    stepJson(
                        calls.signUp(
                            required("email"),
                            required("password"),
                            text("first_name"),
                            text("last_name"),
                            answers(args["profile"]),
                            text("captcha_token"),
                            text("language"),
                        )
                    )
                "verify_mfa_code" ->
                    stepJson(
                        calls.verifyMfaCode(
                            required("challenge_token"),
                            factorOf(args["factor"]),
                            required("code"),
                            remember,
                        )
                    )
                "send_mfa_email_code" ->
                    calls.sendMfaEmailCode(required("challenge_token"), text("language")).let {
                        null
                    }
                "enroll_totp" ->
                    stepJson(
                        calls.enrollTotp(
                            required("enrollment_token"),
                            required("code"),
                            text("label"),
                        )
                    )
                "complete_profile" ->
                    stepJson(
                        calls.completeProfile(
                            required("completion_token"),
                            text("first_name"),
                            text("last_name"),
                            answers(args["profile"]),
                        )
                    )
                "verify_email" -> calls.verifyEmail(required("token")).let { null }
                "verify_email_code" ->
                    calls.verifyEmailCode(required("email"), required("code")).let { null }
                "resend_verification_email" ->
                    calls.resendVerificationEmail(required("email"), text("language")).let { null }
                "resend_verification_link" ->
                    calls.resendVerificationLink(required("token"), text("language")).let { null }
                "request_password_reset" ->
                    calls.requestPasswordReset(required("email"), text("language")).let { null }
                "request_password_reset_code" ->
                    calls.requestPasswordResetCode(required("email"), text("language")).let {
                        null
                    }
                "reset_password" ->
                    calls.resetPassword(required("token"), required("password")).let { null }
                "reset_password_with_code" ->
                    calls
                        .resetPasswordWithCode(
                            required("email"),
                            required("code"),
                            required("password"),
                        )
                        .let { null }
                "refresh" -> calls.refresh().let { null }
                "get_access_token" -> calls.getAccessToken()
                "start" -> resultJson(calls.start(returnAddress(args)))
                "sign_out" -> calls.signOut().let { null }
                "switch_organization" ->
                    stepJson(calls.switchOrganization(required("organization_id")))
                "get_invitation" -> calls.getInvitation(required("token")).caseJson()
                "accept_invitation" ->
                    calls
                        .acceptInvitation(
                            required("token"),
                            text("first_name"),
                            text("last_name"),
                            answers(args["profile"]),
                            text("password"),
                            text("language"),
                        )
                        .caseJson()
                "get_config" -> calls.getConfig().caseJson()
                "get_text" -> calls.getText(text("language"), text("form")).caseJson()
                "get_theme" -> calls.getTheme().caseJson()
                "resolve_sso" -> calls.resolveSso(required("email")).caseJson()
                "revoke_all_sessions" -> calls.revokeAllSessions().let { null }
                "revoke_all_trusted_devices" -> calls.revokeAllTrustedDevices().let { null }
                else -> {
                    world.problem("the replay does not know the call ${call["name"]}")
                    null
                }
            }
        }

        return settled to navigated
    }

    /** `start`'s address: `url` with `return_params` as its query, in the order given. */
    private fun returnAddress(args: Any?): String? {
        val url = args["url"] as? String ?: return null
        val pairs =
            (args["return_params"] as? Map<*, *>).orEmpty().map { (key, value) ->
                val text = value as? String ?: CaseJson.write(value)

                "${URLEncoder.encode(key.toString(), "UTF-8")}=${URLEncoder.encode(text, "UTF-8")}"
            }

        return if (pairs.isEmpty()) url else "$url?${pairs.joinToString("&")}"
    }

    /** Run `body`, and read a failure as Dart would: the channel error's message. */
    private suspend fun settle(body: suspend () -> Any?): Pair<Boolean, Any?> =
        try {
            true to body()
        } catch (cancelled: CancellationException) {
            throw cancelled
        } catch (error: Throwable) {
            val channel = channelErrorOf(error) as FlutterError

            false to errorJson(channel.details as ErrorMessage)
        }

    // Checking

    private fun check(settled: Pair<Boolean, Any?>, expect: Any?, place: String) {
        val (returned, value) = settled

        if (expect.has("error")) {
            val expectedError = CaseJson.canonical(expect["error"])

            if (returned) {
                expectEqual(place, mapOf("result" to CaseJson.canonical(value)), expectedError)
            } else {
                expectEqual(place, asExpected(value, expectedError), expectedError)
            }

            return
        }

        if (!returned) {
            expectEqual(
                place,
                mapOf("error" to value),
                mapOf("result" to CaseJson.canonical(expect["result"])),
            )

            return
        }

        if (!expect.has("result")) {
            return
        }

        val expected = withoutNulls(CaseJson.canonical(world.resolve(expect["result"])))

        expectEqual(place, narrow(withoutNulls(CaseJson.canonical(value)), expected), expected)
    }

    private fun checkNavigation(navigated: String?, expected: Any?, place: String) {
        if (expected == null) {
            if (navigated != null) {
                problems += "$place: sent the person to $navigated, but the case navigates nowhere"
            }

            return
        }

        if (navigated == null) {
            problems += "$place: sent the person nowhere, but the case navigates"

            return
        }

        val query = queryOf(navigated)

        expectEqual(
            "$place navigate",
            navigated.substringBefore('?'),
            server.origin + (expected["path"] as? String ?: ""),
        )
        world.matchQuery(query, expected["query"], "$place navigate query")
    }

    private suspend fun checkSession(expected: Any?, place: String) {
        val members = expected as? Map<*, *> ?: return
        val actual = LinkedHashMap<String, Any?>()
        val wanted = LinkedHashMap<String, Any?>()

        for ((key, value) in members) {
            val name = key.toString()

            actual[name] =
                when (name) {
                    "status" -> if (calls.isSignedIn()) "signed_in" else "signed_out"
                    "identity" -> calls.getIdentity()?.caseJson()
                    // The access token reaches Dart only through this call.
                    "access_token" -> calls.getAccessToken()
                    // The refresh token never crosses: it is read from the store the test gave.
                    "refresh_token" ->
                        store.read()?.let {
                            JSONObject(String(it, Charsets.UTF_8)).optString("refresh_token")
                        }
                    else -> "not reported"
                }
            wanted[name] = CaseJson.canonical(world.resolve(value))
        }

        expectEqual("$place session", CaseJson.canonical(actual), wanted)
    }

    private fun expectEqual(place: String, actual: Any?, expected: Any?) {
        if (actual != expected) {
            problems +=
                "$place: got ${CaseJson.write(actual)}, expected ${CaseJson.write(expected)}"
        }
    }

    /** The only context the client reads: its application context, and private storage. */
    private class TestContext(private val files: File) : ContextWrapper(null) {
        override fun getApplicationContext(): Context = this

        override fun getNoBackupFilesDir(): File = files

        override fun getFilesDir(): File = files
    }
}

// Messages as the cases write them

private fun stepJson(step: SignInStepMessage): Any? =
    when (step.kind) {
        SignInStepKind.SIGNED_IN ->
            mapOf(
                "status" to "signed_in",
                "identity" to step.identity?.caseJson(),
                "mfa_enrollment_pending" to
                    step.mfaEnrollmentPending?.let { mapOf("grace_expires_at" to it) },
                "recovery_codes" to step.recoveryCodes,
                "device_remembered" to step.deviceRemembered,
            )
        SignInStepKind.MFA_REQUIRED ->
            mapOf(
                "status" to "mfa_required",
                "challenge_token" to step.challengeToken,
                "factors" to step.factors,
                "expires_at" to step.expiresAt,
                "identity" to step.identity?.caseJson(),
            )
        SignInStepKind.MFA_ENROLLMENT_REQUIRED ->
            mapOf(
                "status" to "mfa_enrollment_required",
                "enrollment_token" to step.enrollmentToken,
                "factors" to step.factors,
                "totp" to step.totp?.caseJson(),
                "identity" to step.identity?.caseJson(),
            )
        SignInStepKind.PROFILE_COMPLETION_REQUIRED ->
            mapOf(
                "status" to "profile_completion_required",
                "completion_token" to step.completionToken,
                "fields" to step.fields?.map { it.caseJson() },
                "expires_at" to step.expiresAt,
                "identity" to step.identity?.caseJson(),
                "recovery_codes" to step.recoveryCodes,
            )
        SignInStepKind.VERIFY_EMAIL -> mapOf("status" to "verify_email", "email" to step.email)
    }

private fun resultJson(result: DirectSignInResultMessage): Any? =
    when (result.kind) {
        DirectSignInResultKind.STEP -> result.step?.let { stepJson(it) }
        DirectSignInResultKind.SIGNED_OUT -> mapOf("status" to "signed_out")
        DirectSignInResultKind.LINKED ->
            mapOf("status" to "linked", "account" to result.account?.caseJson())
        DirectSignInResultKind.ERROR ->
            mapOf("status" to "error", "error" to result.error?.let { errorJson(it) })
    }

private fun factorOf(raw: Any?): MfaCodeFactorMessage =
    when (raw) {
        "totp" -> MfaCodeFactorMessage.TOTP
        "recovery_code" -> MfaCodeFactorMessage.RECOVERY_CODE
        "email_otp" -> MfaCodeFactorMessage.EMAIL_OTP
        else -> throw IllegalArgumentException("the replay does not know the factor $raw")
    }

/** The answers a case gives to sign-up fields, as Dart sends them. */
private fun answers(value: Any?): Map<String, SignupAnswerMessage>? {
    val members = value as? Map<*, *> ?: return null

    return members.entries
        .mapNotNull { (key, answer) ->
            when (answer) {
                is String -> key.toString() to SignupAnswerMessage(text = answer)
                is Boolean -> key.toString() to SignupAnswerMessage(flag = answer)
                is Number -> key.toString() to SignupAnswerMessage(number = answer.toDouble())
                else -> null
            }
        }
        .toMap()
}

private val CLIENT_KINDS =
    setOf("session_revoked", "state_mismatch", "passkey_cancelled", "passkey_failed")

/** An error as the cases write it, from the message Dart receives. */
private fun errorJson(error: ErrorMessage): Any? =
    when (error.kind) {
        ErrorKind.REFUSED -> {
            val code = error.code

            if (error.status == null && code in CLIENT_KINDS) {
                mapOf("kind" to if (code == "session_revoked") "revoked" else code)
            } else {
                val members = linkedMapOf<String, Any?>("kind" to "refused", "code" to code)

                error.status?.let { members["status"] = it }
                error.retryAfterSeconds?.let { members["retry_after_seconds"] = it }
                CaseJson.canonical(members)
            }
        }
        ErrorKind.UNREACHABLE -> mapOf("kind" to "unreachable")
        else -> mapOf("kind" to "not a refusal: ${error.kind}")
    }

private fun withoutNulls(value: Any?): Any? =
    when (value) {
        is Map<*, *> ->
            value.entries
                .filter { it.value != null }
                .associate { it.key.toString() to withoutNulls(it.value) }
        is List<*> -> value.map { withoutNulls(it) }
        else -> value
    }

/** Only the fields an expected error names are compared. */
private fun asExpected(actual: Any?, expected: Any?): Any? {
    val keys = (expected as? Map<*, *>)?.keys ?: return actual

    if (actual !is Map<*, *>) {
        return actual
    }

    return keys.associate { it.toString() to actual[it.toString()] }
}

/** A result, with every `error` inside it narrowed to what the case names. */
private fun narrow(actual: Any?, expected: Any?): Any? {
    if (actual !is Map<*, *> || expected !is Map<*, *>) {
        return actual
    }

    return actual.entries.associate { (key, value) ->
        if (key == "error" && expected.has("error")) {
            key.toString() to asExpected(value, expected["error"])
        } else {
            key.toString() to value
        }
    }
}
