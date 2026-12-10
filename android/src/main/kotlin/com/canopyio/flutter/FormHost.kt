package com.canopyio.flutter

import android.annotation.SuppressLint
import android.content.ActivityNotFoundException
import android.content.ClipData
import android.content.ClipboardManager
import android.content.Context
import android.content.Intent
import android.icu.text.ListFormatter
import android.net.Uri
import android.os.Build
import android.os.PersistableBundle
import java.text.DateFormat
import java.text.NumberFormat
import java.util.Date
import java.util.Locale
import java.util.TimeZone

/**
 * What the sign-in form hands to the system, a value to the clipboard, a link to the app that opens
 * it and text to the share sheet, and the device's own formats for the form's language. Both
 * activity hand-offs start from the application context in a task of its own, as the Canopy SDK's
 * own form does.
 */
internal class FormHost(private val context: Context) : CanopyFormHostApi {
    /**
     * Puts `text` on the clipboard marked sensitive, as the Canopy SDK's own form does, so the
     * system does not show it in its preview: it is a secret key or recovery codes.
     */
    override fun copy(text: String) {
        val clipboard = context.getSystemService(ClipboardManager::class.java) ?: return

        clipboard.setPrimaryClip(sensitiveClip(text))
    }

    override suspend fun openUrl(url: String): Boolean =
        start(Intent(Intent.ACTION_VIEW, parse(url)))

    override suspend fun share(text: String) {
        val send = Intent(Intent.ACTION_SEND).setType(PLAIN_TEXT).putExtra(Intent.EXTRA_TEXT, text)

        start(Intent.createChooser(send, null))
    }

    override fun format(request: FormFormatsMessage): FormFormattedMessage =
        FormFormats.of(request)

    private fun start(intent: Intent): Boolean =
        try {
            context.startActivity(intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
            true
        } catch (_: ActivityNotFoundException) {
            false
        }

    /** `Uri.parse` rather than core-ktx's `toUri`, which the plugin does not declare. */
    @SuppressLint("UseKtx") private fun parse(url: String): Uri = Uri.parse(url)

    internal companion object {
        private const val PLAIN_TEXT = "text/plain"

        /**
         * `ClipDescription.EXTRA_IS_SENSITIVE`, named from Android 13; earlier versions ignore it.
         */
        const val SENSITIVE = "android.content.extra.IS_SENSITIVE"

        /** `text` as plain text with no label, marked sensitive. */
        fun sensitiveClip(text: String): ClipData {
            val clip = ClipData.newPlainText(null, text)

            clip.description.extras = PersistableBundle().apply { putBoolean(SENSITIVE, true) }

            return clip
        }
    }
}

/**
 * Lists, numbers and days as a language writes them, never as the device's own language does: an
 * English form on a French device writes 5,000, and a French one 5 000.
 */
internal object FormFormats {
    private val UTC: TimeZone = TimeZone.getTimeZone("UTC")

    /** Every value `request` asks for, in its order. */
    fun of(request: FormFormatsMessage): FormFormattedMessage {
        val locale = Locale.forLanguageTag(request.language)

        return FormFormattedMessage(
            orLists = request.orLists.map { orList(locale, it.names) },
            numbers = request.numbers.map { number(locale, it) },
            days = request.days.map { longDate(request.language, locale, it) },
            times = request.times.map { mediumDate(locale, it) },
        )
    }

    /**
     * `names` as one "or" list in the device's list format, which Android has from 13; `null`
     * before, where the form writes the list itself.
     */
    fun orList(locale: Locale, names: List<String>): String? =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            ListFormatter.getInstance(locale, ListFormatter.Type.OR, ListFormatter.Width.WIDE)
                .format(names)
        } else {
            null
        }

    /** A number with every decimal it has: 5,000 or 5.000 or 5 000. */
    fun number(locale: Locale, value: Double): String {
        val format = NumberFormat.getNumberInstance(locale)

        format.maximumFractionDigits = MOST_DECIMALS

        return format.format(value)
    }

    /**
     * The day starting at `millis` in UTC as a long date ("3 November 2026"). English writes the
     * day first, as the hosted pages do.
     */
    fun longDate(language: String, locale: Locale, millis: Long): String {
        val format =
            DateFormat.getDateInstance(DateFormat.LONG, if (language == "en") Locale.UK else locale)

        format.timeZone = UTC

        return format.format(Date(millis))
    }

    /** The time `millis` as a medium date in the device's time zone ("Nov 2, 2026"). */
    fun mediumDate(locale: Locale, millis: Long): String =
        DateFormat.getDateInstance(DateFormat.MEDIUM, locale).format(Date(millis))

    private const val MOST_DECIMALS = 20
}
