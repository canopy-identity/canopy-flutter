package com.canopyio.flutter

import java.io.BufferedInputStream
import java.io.ByteArrayOutputStream
import java.io.InputStream
import java.net.InetAddress
import java.net.ServerSocket
import java.net.SocketException
import kotlin.concurrent.thread

/** One request the server received: the path keeps its query. */
internal class ServedRequest(
    val method: String,
    val target: String,
    val headers: Map<String, String>,
    val body: String,
)

/** What the server writes back; `null` from the handler closes the connection unanswered. */
internal class ServedResponse(
    val status: Int,
    val headers: Map<String, String> = emptyMap(),
    val body: String = "",
)

/**
 * A minimal HTTP/1.1 server on the loopback address, on a port the system picks, for tests: it
 * hands each request, headers included, to `answer`, and writes the status, headers and body it
 * returns, closing the connection after each. An answer of `null` closes the connection without a
 * response, as a network that drops the request would.
 */
internal class ReplayServer(private val answer: (ServedRequest) -> ServedResponse?) :
    AutoCloseable {
    private val socket = ServerSocket(0, 50, InetAddress.getLoopbackAddress())

    /** The port it listens on. */
    val port: Int = socket.localPort

    /** Its origin, as a client is configured with it. */
    val origin: String = "http://127.0.0.1:$port"

    init {
        thread(isDaemon = true, name = "replay-server") {
            while (!socket.isClosed) {
                val connection =
                    try {
                        socket.accept()
                    } catch (_: SocketException) {
                        break
                    }

                connection.use {
                    val input = BufferedInputStream(it.getInputStream())
                    val head = readHead(input)
                    val requestLine = head.firstOrNull()?.split(" ") ?: return@use
                    val headers = LinkedHashMap<String, String>()

                    for (line in head.drop(1)) {
                        val colon = line.indexOf(':')

                        if (colon > 0) {
                            headers[line.substring(0, colon).trim()] =
                                line.substring(colon + 1).trim()
                        }
                    }

                    val length =
                        headers.entries
                            .firstOrNull { (name, _) -> name.equals("content-length", true) }
                            ?.value
                            ?.toInt() ?: 0
                    val body = String(input.readNBytes(length), Charsets.UTF_8)
                    val response =
                        answer(ServedRequest(requestLine[0], requestLine[1], headers, body))
                            ?: return@use
                    val bytes = response.body.toByteArray(Charsets.UTF_8)
                    val text = StringBuilder("HTTP/1.1 ${response.status} Status\r\n")

                    for ((name, value) in response.headers) {
                        text.append("$name: $value\r\n")
                    }

                    text.append("Content-Length: ${bytes.size}\r\n")
                    text.append("Connection: close\r\n\r\n")

                    it.getOutputStream().apply {
                        write(text.toString().toByteArray(Charsets.US_ASCII))
                        write(bytes)
                        flush()
                    }
                }
            }
        }
    }

    override fun close() {
        socket.close()
    }

    private fun readHead(input: InputStream): List<String> {
        val bytes = ByteArrayOutputStream()
        var matched = 0

        while (matched < 4) {
            val next = input.read()

            if (next < 0) {
                break
            }

            bytes.write(next)
            matched =
                when {
                    (matched == 0 || matched == 2) && next == '\r'.code -> matched + 1
                    (matched == 1 || matched == 3) && next == '\n'.code -> matched + 1
                    next == '\r'.code -> 1
                    else -> 0
                }
        }

        return String(bytes.toByteArray(), Charsets.US_ASCII).split("\r\n").filter {
            it.isNotEmpty()
        }
    }
}
