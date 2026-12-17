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
 * it and text to the share sheet, the device's own formats for the form's language, and whether
 * Recents may take a picture of the app while a secret is on the screen. Both
 * activity hand-offs start from the application context in a task of its own, as the Canopy SDK's
 * own form does.
 */
internal class FormHost(
    private val context: Context,
    private val recents: RecentsScreenshot = RecentsScreenshot(),
) : CanopyFormHostApi {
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

    /**
     * Whether a secret is on the screen: while one is, Recents takes no picture of the app, from
     * Android 13. Screenshots and recording are left alone: a person may keep a picture of their
     * own codes.
     */
    override fun showingSecret(shown: Boolean) {
        recents.showingSecret(shown)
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
 * Whether Recents may take a picture of the activity the engine is attached to: not while a secret
 * (recovery codes, an authenticator app's key) is on the screen. The switch,
 * `Activity.setRecentsScreenshotEnabled`, is Android 13's; before it, Recents is left alone and the
 * form only fades the secret out when the app stops being active. The choice is applied to each
 * activity the engine is attached to, and an activity let go while a secret shows is put back as
 * it was.
 */
internal class RecentsScreenshot(private val sdk: Int = Build.VERSION.SDK_INT) {
    private var shown = false
    private var apply: ((Boolean) -> Unit)? = null

    /** The activity is now [apply]'s, which sets whether Recents may take its picture. */
    fun attach(apply: (Boolean) -> Unit) {
        this.apply = apply

        if (shown) {
            set(false)
        }
    }

    /** The activity is let go. */
    fun detach() {
        if (shown) {
            set(true)
        }

        apply = null
    }

    /** Whether a secret is on the screen. */
    fun showingSecret(shown: Boolean) {
        if (shown == this.shown) {
            return
        }

        this.shown = shown
        set(!shown)
    }

    private fun set(enabled: Boolean) {
        if (sdk >= Build.VERSION_CODES.TIRAMISU) {
            apply?.invoke(enabled)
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
