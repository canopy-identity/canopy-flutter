package com.canopyio.flutter

import android.content.Context
import android.content.ContextWrapper
import com.canopyio.CanopyClient
import com.canopyio.InMemoryTokenStore
import java.util.Base64
import java.util.Collections
import kotlinx.coroutines.runBlocking
import org.json.JSONArray
import org.json.JSONObject
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Before
import org.junit.Test

/**
 * The checks one Dart frame sends in one channel message leave the device in one evaluate request.
 *
 * The plugin hands a message's checks to the Canopy SDK for Android through [CanopyHost.askAll], so
 * this test calls it with a real `CanopyClient` whose issuer is a server on the loopback address,
 * and counts the requests that server receives. Nothing in the SDK is replaced: its own transport,
 * clock and 8 millisecond gathering window run as they do in an app.
 *
 * The client is signed in by handing it a store that already holds a session, written in the form
 * the SDK writes it to its store (`access_token`, `expires_at` in milliseconds). That form is the
 * SDK's own and is not a published contract, so this test is the first thing to fail if it changes.
 */
class OneRequestTest {
    private lateinit var server: LoopbackServer
    private val evaluateBodies: MutableList<String> = Collections.synchronizedList(mutableListOf())
    private val otherRequests: MutableList<String> = Collections.synchronizedList(mutableListOf())

    @Before
    fun startServer() {
        server = LoopbackServer { method, path, body ->
            if (method == "POST" && path == EVALUATE_PATH) {
                evaluateBodies.add(body)

                val checks = JSONObject(body).getJSONArray("checks")
                val items = JSONArray()

                // Each check is answered by its own node, so the answers do not depend on the
                // order the checks were queued in: the plugin starts them together.
                for (index in 0 until checks.length()) {
                    val nodeId = checks.getJSONObject(index).optString("node_id", "")

                    items.put(JSONObject().put("allowed", allowed(nodeId)))
                }

                200 to JSONObject().put("items", items).toString()
            } else {
                otherRequests.add("$method $path")

                404 to """{"error":{"code":"not_found"}}"""
            }
        }
    }

    @After
    fun stopServer() {
        server.close()
    }

    @Test
    fun aFrameOfChecksLeavesInOneEvaluateRequest() = runBlocking {
        val client = signedInClient()
        val checks = (0 until 8).map { CheckMessage(permission = "projects.edit", nodeId = "node-$it") }

        val results = CanopyHost.askAll(client, checks)

        assertEquals(checks.map { allowed(it.nodeId.orEmpty()) }, results.map { it.allowed })
        assertEquals(listOf<String>(), otherRequests)
        assertEquals(1, evaluateBodies.size)

        val sent = JSONObject(evaluateBodies.single()).getJSONArray("checks")

        assertEquals(8, sent.length())
        assertEquals(
            (0 until 8).map { "node-$it" }.toSet(),
            (0 until sent.length()).map { sent.getJSONObject(it).getString("node_id") }.toSet(),
        )

        // The same frame asked again, as a gate does after a change, is answered from what the
        // SDK holds: nothing more leaves.
        val again = CanopyHost.askAll(client, checks)

        assertEquals(results, again)
        assertEquals(1, evaluateBodies.size)
    }

    @Test
    fun checksAtTheSameNodeAndAnywhereShareTheRequest() = runBlocking {
        val client = signedInClient()
        val checks =
            listOf(
                CheckMessage(permission = "projects.read"),
                CheckMessage(permission = "projects.edit", nodeId = "node-1"),
                CheckMessage(permission = "projects.delete", nodeId = "node-1"),
            )

        CanopyHost.askAll(client, checks)

        assertEquals(1, evaluateBodies.size)
        assertEquals(3, JSONObject(evaluateBodies.single()).getJSONArray("checks").length())
    }

    private fun signedInClient(): CanopyClient {
        val store = InMemoryTokenStore()
        val session =
            JSONObject()
                .put("access_token", accessToken())
                .put("expires_at", System.currentTimeMillis() + 60 * 60 * 1000)

        store.write(session.toString().toByteArray(Charsets.UTF_8))

        return CanopyClient(
            context = ApplicationContext(),
            issuer = "http://127.0.0.1:${server.port}/environments/env-1",
            clientId = "client-1",
            redirectUri = "com.example.app:/callback",
            tokenStore = store,
        )
    }

    /**
     * An access token carrying no `permissions` claim, so the token answers no check and every
     * check goes to the API. The SDK reads its claims and never checks its signature.
     */
    private fun accessToken(): String {
        val encoder = Base64.getUrlEncoder().withoutPadding()
        val header = encoder.encodeToString("""{"alg":"none","typ":"JWT"}""".toByteArray())
        val claims =
            encoder.encodeToString("""{"sub":"identity-1","scope":"openid"}""".toByteArray())

        return "$header.$claims.signature"
    }

    /** The only context the client reads: its application context, itself. */
    private class ApplicationContext : ContextWrapper(null) {
        override fun getApplicationContext(): Context = this
    }

    private companion object {
        const val EVALUATE_PATH = "/v1/identity/auth/me/permissions/evaluate"

        /** The server's answer for a check at [nodeId]: allowed at the even-numbered nodes. */
        fun allowed(nodeId: String): Boolean {
            val number = nodeId.removePrefix("node-").toIntOrNull() ?: return false

            return number % 2 == 0
        }
    }
}
