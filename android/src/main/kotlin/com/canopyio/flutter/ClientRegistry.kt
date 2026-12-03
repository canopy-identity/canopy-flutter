package com.canopyio.flutter

import android.content.Context
import com.canopyio.CanopyClient
import com.canopyio.CanopyError

/**
 * The process's native clients, one per configuration, shared by every Flutter engine that opens
 * the same configuration.
 *
 * Two clients over one configuration would read and write the same stored session, and each would
 * rotate the refresh token the other holds, so an app running several engines still gets one
 * client per configuration. A client is dropped when the last engine that opened it detaches.
 */
internal object ClientRegistry {
    private class Entry(
        val id: Long,
        val configuration: ConfigurationMessage,
        val client: CanopyClient,
    ) {
        val hosts = LinkedHashSet<CanopyHost>()
    }

    private val entries = LinkedHashMap<Long, Entry>()
    private var nextId = 1L

    /**
     * The id of the client for `configuration`, made if no engine holds one, and held for `host`
     * until it is released. `context` is the application's.
     */
    @Synchronized
    fun open(context: Context, configuration: ConfigurationMessage, host: CanopyHost): Long {
        val existing = entries.values.firstOrNull { it.configuration == configuration }

        if (existing != null) {
            existing.hosts.add(host)

            return existing.id
        }

        val id = nextId++
        // The SDK's default store: the session encrypted under a key in the Android Keystore.
        val client =
            CanopyClient(
                context = context,
                issuer = configuration.issuer,
                clientId = configuration.clientId,
                redirectUri = configuration.redirectUri,
                scopes = configuration.scopes,
                postLogoutRedirectUri = configuration.postLogoutRedirectUri,
                onSessionEnd = { error -> sessionEnded(id, error) },
            )
        val entry = Entry(id, configuration, client)

        entry.hosts.add(host)
        entries[id] = entry

        return id
    }

    /** The client `id` names, or `null` when no engine holds it. */
    @Synchronized
    fun client(id: Long): CanopyClient? = entries[id]?.client

    /** `host`'s engine detached: it holds no client now, and a client nobody holds is dropped. */
    @Synchronized
    fun release(host: CanopyHost) {
        val iterator = entries.values.iterator()

        while (iterator.hasNext()) {
            val entry = iterator.next()

            entry.hosts.remove(host)

            if (entry.hosts.isEmpty()) {
                iterator.remove()
            }
        }
    }

    /** The SDK calls this on a background thread; each host moves it to its engine's thread. */
    private fun sessionEnded(id: Long, error: CanopyError) {
        val hosts = synchronized(this) { entries[id]?.hosts?.toList() ?: emptyList() }

        for (host in hosts) {
            host.sessionEnded(id, error)
        }
    }
}
