package com.canopyio.flutter

import android.content.ClipDescription
import java.util.Locale
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

/**
 * The sign-in form's formats: a language's numbers and days are written as that language writes
 * them, whatever the device's own; and Recents takes no picture of the app while a secret is on
 * the screen. Copying, opening a link and the share sheet need a device, and
 * are proved by the integration tests.
 */
class FormHostTest {
    @Test
    fun aCopiedValueIsMarkedWithTheSystemsSensitiveKey() {
        // The platform's own name for the key, from Android 13, which the plugin writes out so
        // earlier versions build and ignore it.
        assertEquals(ClipDescription.EXTRA_IS_SENSITIVE, FormHost.SENSITIVE)
    }

    @Test
    fun recentsTakesNoPictureWhileASecretIsShownOnAndroid13AndLater() {
        val applied = mutableListOf<Boolean>()
        val recents = RecentsScreenshot(sdk = 33)

        recents.attach { applied.add(it) }
        recents.showingSecret(true)
        recents.showingSecret(false)

        assertEquals(listOf(false, true), applied)
    }

    @Test
    fun anActivityAttachedWhileASecretIsShownTakesNoPictureUntilLetGo() {
        val first = mutableListOf<Boolean>()
        val second = mutableListOf<Boolean>()
        val recents = RecentsScreenshot(sdk = 34)

        recents.showingSecret(true)
        recents.attach { first.add(it) }
        // The activity is made again, as when the device turns.
        recents.detach()
        recents.attach { second.add(it) }
        recents.detach()
        recents.showingSecret(false)

        // An activity let go is put back as it was.
        assertEquals(listOf(false, true), first)
        assertEquals(listOf(false, true), second)
    }

    @Test
    fun beforeAndroid13RecentsIsLeftAlone() {
        val applied = mutableListOf<Boolean>()
        val recents = RecentsScreenshot(sdk = 32)

        recents.attach { applied.add(it) }
        recents.showingSecret(true)
        recents.showingSecret(false)

        assertEquals(emptyList<Boolean>(), applied)
    }

    @Test
    fun numbersAreWrittenInTheFormsLanguage() {
        val previous = Locale.getDefault()

        try {
            Locale.setDefault(Locale.FRANCE)

            assertEquals("5,000", FormFormats.number(Locale.ENGLISH, 5000.0))
            assertEquals("2.5", FormFormats.number(Locale.ENGLISH, 2.5))
            assertEquals("5.000", FormFormats.number(Locale.GERMAN, 5000.0))
        } finally {
            Locale.setDefault(previous)
        }
    }

    @Test
    fun englishDaysAreWrittenDayFirstInUtc() {
        // 3 November 2026 at midnight in UTC, which is still 2 November west of it.
        val day = 1_793_664_000_000L

        assertEquals("3 November 2026", FormFormats.longDate("en", Locale.ENGLISH, day))
        assertEquals("3 novembre 2026", FormFormats.longDate("fr", Locale.FRENCH, day))
    }

    @Test
    fun everyValueAskedForIsAnsweredInItsOrder() {
        val written =
            FormFormats.of(
                FormFormatsMessage(
                    language = "en",
                    orLists = listOf(FormListMessage(listOf("a", "b"))),
                    numbers = listOf(1.0, 5000.0),
                    days = listOf(1_793_664_000_000L),
                    // 3 November 2026 at noon in UTC, the same day in every zone near it.
                    times = listOf(1_793_707_200_000L),
                )
            )

        assertEquals(listOf("1", "5,000"), written.numbers)
        assertEquals(listOf("3 November 2026"), written.days)
        assertEquals(listOf("Nov 3, 2026"), written.times)
        assertEquals(1, written.orLists.size)
    }

    @Test
    fun beforeAndroid13ThereIsNoOrListAndTheFormWritesItsOwn() {
        // The JVM the tests run on reports no Android version.
        assertNull(FormFormats.orList(Locale.ENGLISH, listOf("a", "b")))
    }
}
