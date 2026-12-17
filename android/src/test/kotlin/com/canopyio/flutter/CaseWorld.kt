package com.canopyio.flutter

import java.net.URLDecoder
import java.security.MessageDigest
import java.time.Instant
import java.time.ZoneOffset
import java.time.format.DateTimeFormatter
import java.util.Base64
import org.json.JSONArray
import org.json.JSONObject
import org.json.JSONTokener

/** JSON as plain values: maps, lists, strings, Booleans, `Long` or `Double` numbers and `null`. */
internal object CaseJson {
    fun parse(text: String): Any? = plain(JSONTokener(text).nextValue())

    fun parseOrNull(text: String): Any? =
        try {
            parse(text)
        } catch (_: Exception) {
            null
        }

    private fun plain(value: Any?): Any? =
        when (value) {
            null,
            JSONObject.NULL -> null
            is JSONObject ->
                value.keys().asSequence().associateWithTo(LinkedHashMap()) { plain(value.opt(it)) }
            is JSONArray -> (0 until value.length()).map { plain(value.opt(it)) }
            else -> canonical(value)
        }

    fun write(value: Any?): String =
        when (value) {
            null -> "null"
            is String -> JSONObject.quote(value)
            is Map<*, *> ->
                value.entries.joinToString(",", "{", "}") {
                    "${JSONObject.quote(it.key.toString())}:${write(it.value)}"
                }
            is List<*> -> value.joinToString(",", "[", "]") { write(it) }
            is Number -> canonical(value).toString()
            else -> value.toString()
        }

    /** Numbers as one type each (a whole number as a `Long`), at every depth. */
    fun canonical(value: Any?): Any? =
        when (value) {
            is Map<*, *> -> value.entries.associate { it.key.toString() to canonical(it.value) }
            is List<*> -> value.map { canonical(it) }
            is Number -> {
                val double = value.toDouble()

                if (double == Math.rint(double) && Math.abs(double) < 9.0e15) {
                    double.toLong()
                } else {
                    double
                }
            }
            else -> value
        }
}

@Suppress("UNCHECKED_CAST")
internal operator fun Any?.get(key: String): Any? = (this as? Map<Any?, Any?>)?.get(key)

internal fun Any?.has(key: String): Boolean = (this as? Map<*, *>)?.containsKey(key) == true

/** A query string's parameters, decoded. */
internal fun queryOf(target: String): Map<String, String> {
    val query = target.substringAfter('?', "")

    if (query.isEmpty()) {
        return emptyMap()
    }

    return query.split('&').associate { pair ->
        val name = pair.substringBefore('=')
        val value = pair.substringAfter('=', "")

        URLDecoder.decode(name, "UTF-8") to URLDecoder.decode(value, "UTF-8")
    }
}

/**
 * What a Direct API conformance case fakes, as the native SDKs' own replays do: the server's side
 * of each exchange (checking each request the client makes against the step's next exchange and
 * answering it with the recorded response), and what the case has captured and encoded along the
 * way. The format is specified in Canopy's repository
 * (`apps/canopy-api/src/auth/conformance/types.ts`).
 *
 * The client is a `body_refresh_token` client: it keeps no cookie jar, so `credentials` and
 * `cookies` are not checked and an answer's cookies are not sent.
 */
internal class CaseWorld(
    private val testCase: Any?,
    /** The case's clock, in seconds since the epoch. */
    private val clockSeconds: Double,
) {
    private val captured = HashMap<String, String>()
    private val encoded = HashMap<String, String>()
    private var pending = ArrayDeque<Any?>()
    private val problems = ArrayList<String>()

    fun expect(exchanges: List<*>) =
        synchronized(this) {
            pending = ArrayDeque(exchanges)
        }

    /** Every exchange the step listed and the client never made, then every problem found. */
    fun takeProblems(): List<String> =
        synchronized(this) {
            val left = pending.map { exchange ->
                "not requested: ${exchange["request"]["method"]} ${exchange["request"]["path"]}"
            }
            val taken = left + problems

            pending = ArrayDeque()
            problems.clear()
            taken
        }

    fun problem(text: String) =
        synchronized(this) {
            problems += text
        }

    /** The recorded answer to `request`, or `null` for a network that drops it. */
    fun answer(request: ServedRequest): ServedResponse? =
        synchronized(this) {
            val place = "${request.method} ${request.target.substringBefore('?')}"
            val exchange = pending.removeFirstOrNull()

            if (exchange == null || !exchange.has("request")) {
                problems += "$place: requested, but the case lists no request here"

                return null
            }

            check(request, exchange["request"], place)

            val answer = exchange["response"]

            if (answer["network_error"] == true) {
                return null
            }

            val headers = LinkedHashMap<String, String>()
            var body = ""

            if (answer.has("body")) {
                body = CaseJson.write(resolve(answer["body"]))
                headers["Content-Type"] = "application/json"
            }

            for ((name, value) in (answer["headers"] as? Map<*, *>).orEmpty()) {
                headers[name.toString()] = value.toString()
            }

            ServedResponse((answer["status"] as? Number)?.toInt() ?: 200, headers, body)
        }

    private fun check(request: ServedRequest, expected: Any?, place: String) {
        val method = expected["method"] as? String ?: ""
        val path = expected["path"] as? String ?: ""

        if (request.method != method || request.target.substringBefore('?') != path) {
            problems += "$place: requested, but the case expects $method $path"
        }

        // The query as a whole: no parameter it does not name.
        val query = queryOf(request.target)

        matchQuery(query, expected["query"], "$place query")

        for (name in query.keys.sorted()) {
            if (!expected["query"].has(name)) {
                problems += "$place query.$name: sent, but the case names no such parameter"
            }
        }

        // The headers as a subset, and none of the three credentials it does not name.
        val headers = (expected["headers"] as? Map<*, *>).orEmpty()
        val named = headers.keys.map { it.toString().lowercase() }.toSet()

        for ((name, matcher) in headers) {
            var value =
                request.headers.entries
                    .firstOrNull { it.key.equals(name.toString(), ignoreCase = true) }
                    ?.value

            if (name.toString().equals("content-type", ignoreCase = true)) {
                value = value?.substringBefore(';')?.trim()?.lowercase()
            }

            match(value, matcher, "$place header $name", sentAtAll = value != null)
        }

        for (header in listOf("authorization", "cookie", "x-api-key")) {
            if (header !in named && request.headers.keys.any { it.lowercase() == header }) {
                problems += "$place header $header: sent, but the case does not name it"
            }
        }

        // The body as a whole.
        val sent = request.body.takeIf { it.isNotEmpty() }?.let { CaseJson.parseOrNull(it) }

        if (expected.has("json")) {
            match(sent, expected["json"], "$place json", sentAtAll = sent != null, whole = true)
        } else if (sent != null) {
            problems += "$place: sent the body ${CaseJson.write(sent)}, but the case sends none"
        }
    }

    // Values that are not literal

    /** A value with every reference resolved. */
    fun resolve(value: Any?, inClaims: Boolean = false): Any? =
        synchronized(this) {
            val reference = reference(value)

            if (reference != null) {
                val (kind, name) = reference
                val offset = (name as? Number)?.toDouble() ?: 0.0

                when {
                    kind == "served_seconds" && inClaims ->
                        return CaseJson.canonical(clockSeconds + offset)
                    kind == "served_time" -> return time(clockSeconds + offset)
                    kind == "captured" -> return captured[name as? String]
                    kind == "jwt" -> return encode(name as? String ?: "")
                    kind == "bearer" -> return "Bearer ${encode(name as? String ?: "")}"
                }
            }

            when (value) {
                is List<*> -> value.map { resolve(it, inClaims) }
                is Map<*, *> ->
                    value.entries.associate { it.key.toString() to resolve(it.value, inClaims) }
                else -> value
            }
        }

    /** A token is encoded once, and every later reference is that same string. */
    private fun encode(name: String): String =
        encoded.getOrPut(name) {
            val claims =
                resolve(
                    testCase["tokens"][name]["claims"] ?: emptyMap<String, Any?>(),
                    inClaims = true,
                )
            val encoder = Base64.getUrlEncoder().withoutPadding()

            listOf(
                    """{"alg":"RS256","typ":"JWT","kid":"conformance"}""",
                    CaseJson.write(claims),
                    "conformance-signature",
                )
                .joinToString(".") { encoder.encodeToString(it.toByteArray(Charsets.UTF_8)) }
        }

    // Matching what the client sent

    /** Match one sent value (`sentAtAll` false: not sent), capturing what a rule asks to. */
    fun match(
        actual: Any?,
        matcher: Any?,
        place: String,
        sentAtAll: Boolean = true,
        whole: Boolean = false,
    ) {
        if (isRule(matcher)) {
            if (matcher["absent"] == true) {
                if (sentAtAll) {
                    problems += "$place: sent, but the case says it is not"
                }

                return
            }

            val sent = if (sentAtAll) scalarText(actual) else null

            if (sent == null) {
                problems += "$place: not sent"

                return
            }

            val pattern = matcher["pattern"] as? String

            if (pattern != null && !Regex(pattern).containsMatchIn(sent)) {
                problems += "$place: $sent does not match $pattern"
            }

            val challenge = matcher["verifies_challenge"] as? String

            if (challenge != null) {
                if (captured[challenge] == null) {
                    problems += "$place: verifies $challenge, which the case has not captured"
                } else if (challengeOf(sent) != captured[challenge]) {
                    problems += "$place: $sent is not the verifier of the challenge $challenge"
                }
            }

            val name = matcher["capture"] as? String

            if (name != null) {
                captured[name] = sent
            }

            return
        }

        if (matcher is Map<*, *> && reference(matcher) == null) {
            if (!sentAtAll || actual !is Map<*, *>) {
                problems += "$place: sent ${describe(actual, sentAtAll)}, expected an object"

                return
            }

            for ((key, inner) in matcher) {
                val name = key.toString()

                match(actual[name], inner, "$place.$name", actual.has(name), whole)
            }

            if (whole) {
                for (key in actual.keys) {
                    if (!matcher.containsKey(key)) {
                        problems += "$place.$key: sent, but the case names no such field"
                    }
                }
            }

            return
        }

        if (matcher is List<*>) {
            if (!sentAtAll || actual !is List<*> || actual.size != matcher.size) {
                problems +=
                    "$place: sent ${describe(actual, sentAtAll)}, " +
                        "expected ${CaseJson.write(matcher)}"

                return
            }

            matcher.forEachIndexed { index, inner ->
                match(actual[index], inner, "$place[$index]", whole = whole)
            }

            return
        }

        val expected = CaseJson.canonical(resolve(matcher))

        if (!sentAtAll || CaseJson.canonical(actual) != expected) {
            problems +=
                "$place: sent ${describe(actual, sentAtAll)}, expected ${CaseJson.write(expected)}"
        }
    }

    /** Match a query, a parameter at a time. */
    fun matchQuery(parameters: Map<String, String>, matcher: Any?, place: String) =
        synchronized(this) {
            for ((key, inner) in (matcher as? Map<*, *>).orEmpty()) {
                val name = key.toString()

                match(parameters[name], inner, "$place.$name", parameters.containsKey(name))
            }
        }

    private fun describe(value: Any?, sentAtAll: Boolean): String =
        if (sentAtAll) CaseJson.write(value) else "nothing"

    private fun scalarText(value: Any?): String? =
        when (value) {
            is String -> value
            is Number,
            is Boolean -> CaseJson.write(value)
            else -> null
        }

    private fun reference(value: Any?): Pair<String, Any?>? {
        val map = value as? Map<*, *> ?: return null

        if (map.size != 1) {
            return null
        }

        val (key, inner) = map.entries.first()

        return if (key in REFERENCES) key.toString() to inner else null
    }

    private fun isRule(value: Any?): Boolean {
        val map = value as? Map<*, *> ?: return false

        return map.isNotEmpty() && map.keys.all { it in RULES }
    }

    companion object {
        private val REFERENCES = setOf("jwt", "bearer", "captured", "served_seconds", "served_time")
        private val RULES = setOf("absent", "capture", "pattern", "verifies_challenge")
        private val TIME_FORMAT =
            DateTimeFormatter.ofPattern("yyyy-MM-dd'T'HH:mm:ss.SSS'Z'").withZone(ZoneOffset.UTC)

        /** The PKCE S256 challenge of `verifier`: its SHA-256, base64url without padding. */
        fun challengeOf(verifier: String): String =
            Base64.getUrlEncoder()
                .withoutPadding()
                .encodeToString(
                    MessageDigest.getInstance("SHA-256").digest(verifier.toByteArray(Charsets.UTF_8))
                )

        /** `{ "served_time": n }`: ISO 8601 with milliseconds, in UTC. */
        fun time(seconds: Double): String =
            TIME_FORMAT.format(Instant.ofEpochMilli(Math.round(seconds * 1000)))
    }
}
