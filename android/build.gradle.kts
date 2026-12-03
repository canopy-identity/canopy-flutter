// The Android side of the plugin. It depends on the Canopy SDK for Android,
// pinned exactly, and resolves it from Maven Central.
group = "com.canopyio.flutter"

buildscript {
    // The Android Gradle plugin and Kotlin versions of the Flutter 3.50.1
    // plugin template.
    val kotlinVersion = "2.4.20"
    repositories {
        google()
        mavenCentral()
    }

    dependencies {
        classpath("com.android.tools.build:gradle:9.3.1")
        classpath("org.jetbrains.kotlin:kotlin-gradle-plugin:$kotlinVersion")
    }
}

allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

plugins {
    id("com.android.library")
}

android {
    namespace = "com.canopyio.flutter"

    compileSdk = 37

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    sourceSets {
        getByName("main") {
            java.srcDirs("src/main/kotlin")
        }
    }

    defaultConfig {
        // The Canopy SDK for Android's own minimum.
        minSdk = 24
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

dependencies {
    // Exact, never a range: an app resolves the native SDK this plugin was
    // built and tested against. Raised on purpose, with a changelog entry.
    implementation("com.canopy-io:canopy-android:0.2.0")
}
