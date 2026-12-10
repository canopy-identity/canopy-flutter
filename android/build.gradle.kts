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

    compileSdk = 36

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    sourceSets {
        getByName("main") {
            java.srcDirs("src/main/kotlin")
        }
        getByName("test") {
            java.srcDirs("src/test/kotlin")
            // The Direct API conformance cases, shared with the iOS tests.
            resources.srcDirs("../test/resources")
        }
    }

    defaultConfig {
        // The Canopy SDK for Android's own minimum.
        minSdk = 24
    }

    testOptions {
        unitTests {
            // The tests run on the JVM against android.jar's stubs; the
            // little of the Android API the native SDK touches outside a
            // device answers with defaults rather than throwing.
            isReturnDefaultValues = true
            all {
                it.testLogging {
                    events("passed", "skipped", "failed")
                }
            }
        }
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
    implementation("com.canopy-io:canopy-android:0.3.0")

    // Tests only, never part of an app: the versions canopy-android's own
    // tests use. Android ships org.json, the JVM that runs the tests does not.
    testImplementation("junit:junit:4.13.2")
    testImplementation("org.json:json:20260814")
}
