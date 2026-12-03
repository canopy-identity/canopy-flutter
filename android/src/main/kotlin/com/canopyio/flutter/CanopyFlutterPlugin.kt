package com.canopyio.flutter

import com.canopyio.CanopySdk
import io.flutter.embedding.engine.plugins.FlutterPlugin

/** The Android side of the Canopy SDK for Flutter. It registers nothing yet. */
class CanopyFlutterPlugin : FlutterPlugin {
    override fun onAttachedToEngine(flutterPluginBinding: FlutterPlugin.FlutterPluginBinding) {}

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {}

    internal companion object {
        /**
         * The version of the Canopy SDK for Android this plugin is built against. Naming it here
         * makes the build fail when that SDK does not resolve.
         */
        const val NATIVE_SDK_VERSION: String = CanopySdk.VERSION
    }
}
