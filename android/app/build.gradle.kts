import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// The key that signs every build which leaves this computer. Google knows the app
// by it. A computer without it signs with its own debug key, and there signing in
// with Google does not work.
val signing = Properties().apply {
    val file = rootProject.file("../.secrets/android-signing.properties")
    if (file.exists()) file.inputStream().use { load(it) }
}

android {
    namespace = "com.namaa.app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.namaa.app"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (!signing.isEmpty) {
            create("namaa") {
                storeFile = rootProject.file("../.secrets/android-signing.jks")
                storePassword = signing.getProperty("password")
                keyAlias = "namaa"
                keyPassword = signing.getProperty("password")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName(if (signing.isEmpty) "debug" else "namaa")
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
