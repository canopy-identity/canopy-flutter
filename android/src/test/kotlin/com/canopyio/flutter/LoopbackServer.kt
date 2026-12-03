package com.canopyio.flutter

import java.io.BufferedInputStream
import java.io.ByteArrayOutputStream
import java.io.InputStream
import java.net.InetAddress
import java.net.ServerSocket
import java.net.SocketException
import kotlin.concurrent.thread

/**
 * A minimal HTTP/1.1 server on the loopback address, on a port the system picks, for tests: it
 * reads each request, hands its method, path and body to `answer`, and writes the status and JSON
 * body `answer` returns, closing the connection after each.
 */
internal class LoopbackServer(private val answer: (String, String, String) -> Pair<Int, String>) :
    AutoCloseable {
    private val socket = ServerSocket(0, 50, InetAddress.getLoopbackAddress())

    /** The port it listens on. */
    val port: Int = socket.localPort

    init {
        thread(isDaemon = true, name = "loopback-server") {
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
                    val length =
                        head
                            .drop(1)
                            .firstOrNull { line -> line.lowercase().startsWith("content-length:") }
                            ?.substringAfter(':')
                            ?.trim()
                            ?.toInt() ?: 0
                    val body = String(input.readNBytes(length), Charsets.UTF_8)
                    val (status, json) =
                        answer(requestLine[0], requestLine[1].substringBefore('?'), body)
                    val bytes = json.toByteArray(Charsets.UTF_8)
                    val response =
                        "HTTP/1.1 $status ${if (status == 200) "OK" else "Error"}\r\n" +
                            "Content-Type: application/json\r\n" +
                            "Content-Length: ${bytes.size}\r\n" +
                            "Connection: close\r\n\r\n"

                    it.getOutputStream().apply {
                        write(response.toByteArray(Charsets.US_ASCII))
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

    /** The request line and headers, up to the blank line that ends them. */
    private fun readHead(input: InputStream): List<String> {
        val lines = mutableListOf<String>()
        val line = ByteArrayOutputStream()

        while (true) {
            val byte = input.read()

            if (byte == -1) {
                return lines
            }

            if (byte == '\n'.code) {
                val text = line.toString(Charsets.US_ASCII.name()).trimEnd('\r')

                if (text.isEmpty()) {
                    return lines
                }

                lines.add(text)
                line.reset()
            } else {
                line.write(byte)
            }
        }
    }
}
