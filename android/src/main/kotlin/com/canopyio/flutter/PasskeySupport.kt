package com.canopyio.flutter

import android.os.Build

/**
 * Whether a device on Android [sdk] can run a passkey: Credential Manager signs in with one from
 * Android 9, and the SDK's passkey calls refuse below it. The one place the plugin decides it.
 */
internal fun devicePasskeysSupported(sdk: Int = Build.VERSION.SDK_INT): Boolean =
    sdk >= Build.VERSION_CODES.P
