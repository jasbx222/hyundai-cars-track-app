import java.util.Base64
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// The values given with --dart-define. A notification can start the app without its screens, and Firebase needs them then too.
val dartDefines: Map<String, String> = (project.findProperty("dart-defines") as String?).orEmpty()
    .split(",").filter { it.isNotEmpty() }
    .map { String(Base64.getDecoder().decode(it)) }
    .associate { it.substringBefore("=") to it.substringAfter("=") }

// The company's key, described in the README. A phone takes a new version as an update only when both carry the same key.
val companyKey = Properties().apply {
    rootProject.file("key.properties").takeIf { it.exists() }?.reader()?.use { load(it) }
}

android {
    namespace = "iq.hyundai.hyundai_track"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    buildFeatures {
        resValues = true
    }

    defaultConfig {
        // The stores do not allow changing this after the first release.
        applicationId = "iq.hyundai.hyundai_track"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName

        // The app of lib/main_card_trial.dart stands beside the real one on a phone.
        val cardTrial = dartDefines["CARD_TRIAL"] == "true"
        if (cardTrial) applicationIdSuffix = ".card"
        manifestPlaceholders["appLabel"] = if (cardTrial) "تجربة الهوية" else "هيونداي"

        mapOf(
            "google_app_id" to "FIREBASE_APP_ID",
            "google_api_key" to "FIREBASE_API_KEY",
            "gcm_defaultSenderId" to "FIREBASE_SENDER_ID",
            "project_id" to "FIREBASE_PROJECT_ID",
        ).forEach { (resource, define) -> dartDefines[define]?.takeIf { it.isNotEmpty() }?.let { resValue("string", resource, it) } }
    }

    signingConfigs {
        if (companyKey.isNotEmpty()) {
            create("company") {
                storeFile = rootProject.file(companyKey.getProperty("storeFile"))
                storePassword = companyKey.getProperty("storePassword")
                keyAlias = companyKey.getProperty("keyAlias")
                keyPassword = companyKey.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            // Without the company's key the build is for trying only: another computer signs with another key.
            signingConfig = signingConfigs.findByName("company") ?: signingConfigs.getByName("debug")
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
