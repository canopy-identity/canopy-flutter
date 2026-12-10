package com.canopyio.flutter

import android.content.Context
import com.canopyio.CanopyDirectClient
import com.canopyio.CanopyError

/**
 * The process's native Direct API clients, one per configuration, shared by every Flutter engine
 * that opens the same configuration, as [ClientRegistry] holds the hosted clients.
 *
 * Two clients over one configuration would read and write the same stored session and rotate each
 * other's refresh token. A client is dropped when the last engine that opened it detaches.
 */
internal object DirectClientRegistry {
    private class Entry(
        val id: Long,
        val configuration: DirectConfigurationMessage,
        val client: CanopyDirectClient,
    ) {
        val hosts = LinkedHashSet<DirectHost>()
    }

    private val entries = LinkedHashMap<Long, Entry>()
    private var nextId = 1L

    /**
     * The id of the client for `configuration`, made if no engine holds one, and held for `host`
     * until it is released. `context` is the application's: the SDK opens its Custom Tab and its
     * passkey prompt from it, through activities it declares in its own manifest.
     */
    @Synchronized
    fun open(context: Context, configuration: DirectConfigurationMessage, host: DirectHost): Long {
        val existing = entries.values.firstOrNull { it.configuration == configuration }

        if (existing != null) {
            existing.hosts.add(host)

            return existing.id
        }

        val id = nextId++
        // The SDK's default store: the refresh token encrypted under a key in the Android Keystore.
        val client =
            CanopyDirectClient(
                context = context,
                publishableKey = configuration.publishableKey,
                baseUrl = configuration.baseUrl,
                onSessionEnd = { error -> sessionEnded(id, error) },
            )
        val entry = Entry(id, configuration, client)

        entry.hosts.add(host)
        entries[id] = entry

        return id
    }

    /** The client `id` names, or `null` when no engine holds it. */
    @Synchronized
    fun client(id: Long): CanopyDirectClient? = entries[id]?.client

    /** `host`'s engine detached: it holds no client now, and a client nobody holds is dropped. */
    @Synchronized
    fun release(host: DirectHost) {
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
