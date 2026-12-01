import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    // Kotlin is built into AGP 9+. The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// ── Release signing ───────────────────────────────────────────
// Put your upload key details in android/key.properties (never commit it):
//   storePassword=...
//   keyPassword=...
//   keyAlias=upload
//   storeFile=/absolute/path/to/upload-keystore.jks
// Without key.properties the release build is signed with the debug key
// (fine for local testing only). Set UNSIGNED_RELEASE=1 to produce an
// unsigned bundle that is signed afterwards with jarsigner.
val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
val hasReleaseKey = keystorePropertiesFile.exists()
if (hasReleaseKey) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}
val unsignedRelease = System.getenv("UNSIGNED_RELEASE") == "1"

android {
    namespace = "com.madhavp.utilzhub"
    compileSdk = 36
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }


    defaultConfig {
        applicationId = "com.madhavp.utilzhub"
        minSdk = maxOf(flutter.minSdkVersion, 24) // Android 7.0+ (APK Signature Scheme v2)
        targetSdk = 36
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (hasReleaseKey) {
            create("release") {
                keyAlias = keystoreProperties["keyAlias"] as String
                keyPassword = keystoreProperties["keyPassword"] as String
                storeFile = file(keystoreProperties["storeFile"] as String)
                storePassword = keystoreProperties["storePassword"] as String
            }
        }
    }

    buildTypes {
        release {
            signingConfig = when {
                unsignedRelease -> null
                hasReleaseKey -> signingConfigs.getByName("release")
                else -> signingConfigs.getByName("debug")
            }
            // ── Size optimizations ──────────────────────────
            isMinifyEnabled = true       // R8 code shrinking & obfuscation
            isShrinkResources = true     // Remove unused Android resources
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )
        }
    }

    dependenciesInfo {
        // Play Console doesn't need the Google-encrypted dependency blob.
        includeInApk = false
        includeInBundle = false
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

dependencies {
    // Pinned-shortcut APIs used by MainActivity.
    implementation("androidx.core:core:1.13.1")
}
