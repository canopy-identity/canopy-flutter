package com.canopyio.flutter

import com.canopyio.CanopySdk
import io.flutter.embedding.engine.plugins.FlutterPlugin

/**
 * The Android side of the Canopy SDK for Flutter: it answers the Dart API's calls from the Canopy
 * SDK for Android, one engine at a time.
 *
 * The SDK opens its Custom Tab, and the Direct API client its passkey and security key prompt, from
 * the application context, through activities it declares in its own manifest, and the sign-in
 * form opens links and the share sheet in a task of their own, so the plugin needs no activity of
 * its own.
 */
class CanopyFlutterPlugin : FlutterPlugin {
    private var host: CanopyHost? = null
    private var directHost: DirectHost? = null

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        val host = CanopyHost(binding.applicationContext, binding.binaryMessenger)
        val directHost = DirectHost(binding.applicationContext, binding.binaryMessenger)

        CanopyHostApi.setUp(binding.binaryMessenger, host)
        CanopyDirectHostApi.setUp(binding.binaryMessenger, directHost)
        CanopyFormHostApi.setUp(binding.binaryMessenger, FormHost(binding.applicationContext))
        this.host = host
        this.directHost = directHost
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        CanopyHostApi.setUp(binding.binaryMessenger, null)
        CanopyDirectHostApi.setUp(binding.binaryMessenger, null)
        CanopyFormHostApi.setUp(binding.binaryMessenger, null)
        host?.detach()
        directHost?.detach()
        host = null
        directHost = null
    }

    internal companion object {
        /**
         * The version of the Canopy SDK for Android this plugin is built against. Naming it here
         * makes the build fail when that SDK does not resolve.
         */
        const val NATIVE_SDK_VERSION: String = CanopySdk.VERSION
    }
}
