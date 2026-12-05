plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.canopyio.flutter.example"
    compileSdk = 36
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // A hyphen is not allowed in an Android package name, so the
        // canopy-io.com domain reads as canopyio here.
        applicationId = "com.canopyio.flutter.example"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        // The Canopy SDK for Android's redirect activity receives every
        // address on this scheme, and the manifest merge fails without it.
        // The application id, so no other app receives the answer.
        manifestPlaceholders["canopyRedirectScheme"] = "com.canopyio.flutter.example"
    }

    buildTypes {
        release {
            // The example is never distributed: its release build is signed
            // with the debug key.
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}
