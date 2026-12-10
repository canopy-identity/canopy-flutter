package com.canopyio.flutter

import android.content.Context
import com.canopyio.CanopyClient
import com.canopyio.CanopyError
import io.flutter.plugin.common.BinaryMessenger
import kotlin.coroutines.CoroutineContext
import kotlin.coroutines.cancellation.CancellationException
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.async
import kotlinx.coroutines.cancel
import kotlinx.coroutines.coroutineScope
import kotlinx.coroutines.launch

/**
 * One Flutter engine's side of the channel: it answers the engine's calls from the native clients
 * in [ClientRegistry], and tells the engine when a client it opened changes.
 *
 * Everything it holds is used on the main thread, where the channel delivers calls and expects
 * answers. The SDK's own work runs off it. When the engine detaches, the work under way for it is
 * cancelled and nothing more is sent to it.
 */
internal class CanopyHost(
    private val context: Context,
    messenger: BinaryMessenger,
    mainContext: CoroutineContext = Dispatchers.Main.immediate,
) : CanopyHostApi {
    private val scope = CoroutineScope(SupervisorJob() + mainContext)
    private val flutterApi = CanopyFlutterApi(messenger)
    private val watching = HashMap<Long, Job>()

    override fun open(configuration: ConfigurationMessage): Long {
        val id = ClientRegistry.open(context, configuration, this)

        if (!watching.containsKey(id)) {
            val client = clientOf(id)

            watching[id] = scope.launch { watch(id, client) }
        }

        return id
    }

    /**
     * Send the engine the session each time the client reports a change. Each send waits for the
     * engine's answer, and the client keeps only its latest change meanwhile, so a burst of
     * changes reaches Dart as the session after the burst.
     */
    private suspend fun watch(id: Long, client: CanopyClient) {
        client.changes().collect {
            val snapshot = client.getSnapshot().toMessage()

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
        ClientRegistry.release(this)
    }

    override suspend fun restoreSession(client: Long) = call(client) { restoreSession() }

    override suspend fun signIn(client: Long, options: SignInMessage) =
        call(client) { signIn(options.toOptions()) }

    override suspend fun signOut(client: Long) = call(client) { signOut() }

    override suspend fun getAccessToken(client: Long): String? = call(client) { getAccessToken() }

    override suspend fun refresh(client: Long) = call(client) { refresh() }

    override suspend fun getSnapshot(client: Long): SnapshotMessage =
        call(client) { getSnapshot().toMessage() }

    override suspend fun isSignedIn(client: Long): Boolean = call(client) { isSignedIn() }

    override suspend fun getClaims(client: Long): Map<String, Any?>? =
        call(client) { getClaims()?.toMap() }

    override suspend fun getAccessTokenClaims(client: Long): Map<String, Any?>? =
        call(client) { getAccessTokenClaims()?.toMap() }

    override suspend fun checkPermissions(
        client: Long,
        checks: List<CheckMessage>,
    ): List<CheckResultMessage> = call(client) { askAll(this, checks) }

    override suspend fun getPermissionState(
        client: Long,
        check: CheckMessage,
    ): PermissionStateMessage =
        call(client) { getPermissionState(check.permission, check.nodeId).toMessage() }

    override suspend fun listPermissions(client: Long): List<String> =
        call(client) { listPermissions() }

    override suspend fun listOrganizations(client: Long): List<OrganizationMessage> =
        call(client) { listOrganizations().map { it.toMessage() } }

    override suspend fun getOrganizationsState(client: Long): OrganizationsStateMessage =
        call(client) { getOrganizationsState().toMessage() }

    private fun clientOf(id: Long): CanopyClient =
        ClientRegistry.client(id)
            ?: throw FlutterError("no_client", "No Canopy client is open with the handle $id.")

    /**
     * Run `block` on client `id` in this engine's scope, so detaching cancels it, and throw any
     * failure as the channel's error.
     */
    private suspend fun <T> call(id: Long, block: suspend CanopyClient.() -> T): T {
        val client = clientOf(id)
        val work =
            scope.async {
                try {
                    client.block()
                } catch (error: Throwable) {
                    throw channelErrorOf(error)
                }
            }

        return work.await()
    }

    companion object {
        /**
         * Ask `client` every check of one Dart frame, each from its own coroutine, all started
         * before any is awaited: they reach the SDK within microseconds of each other, inside its
         * 8 millisecond gathering window, so the checks that need the API leave in one request.
         * Each check is answered on its own, so one failure does not fail the others.
         */
        suspend fun askAll(
            client: CanopyClient,
            checks: List<CheckMessage>,
        ): List<CheckResultMessage> = askAll(checks) { permission, nodeId ->
            client.checkPermission(permission, nodeId)
        }

        /** [askAll] for any client's `checkPermission`: the hosted client's or the Direct one's. */
        suspend fun askAll(
            checks: List<CheckMessage>,
            check: suspend (String, String?) -> Boolean,
        ): List<CheckResultMessage> = coroutineScope {
            val answers = checks.map { message -> async { ask(message, check) } }

            answers.map { it.await() }
        }

        private suspend fun ask(
            message: CheckMessage,
            check: suspend (String, String?) -> Boolean,
        ): CheckResultMessage =
            try {
                CheckResultMessage(allowed = check(message.permission, message.nodeId))
            } catch (error: CancellationException) {
                throw error
            } catch (error: Throwable) {
                CheckResultMessage(error = canopyErrorOf(error).toMessage())
            }
    }
}
