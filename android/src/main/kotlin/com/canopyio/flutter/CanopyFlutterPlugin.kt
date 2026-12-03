package com.canopyio.flutter

import com.canopyio.CanopySdk
import io.flutter.embedding.engine.plugins.FlutterPlugin

/**
 * The Android side of the Canopy SDK for Flutter: it answers the Dart API's calls from the Canopy
 * SDK for Android, one engine at a time.
 *
 * The SDK opens its Custom Tab from the application context, through activities it declares in its
 * own manifest, so the plugin needs no activity of its own.
 */
class CanopyFlutterPlugin : FlutterPlugin {
    private var host: CanopyHost? = null

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        val host = CanopyHost(binding.applicationContext, binding.binaryMessenger)

        CanopyHostApi.setUp(binding.binaryMessenger, host)
        this.host = host
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        CanopyHostApi.setUp(binding.binaryMessenger, null)
        host?.detach()
        host = null
    }

    internal companion object {
        /**
         * The version of the Canopy SDK for Android this plugin is built against. Naming it here
         * makes the build fail when that SDK does not resolve.
         */
        const val NATIVE_SDK_VERSION: String = CanopySdk.VERSION
    }
}
