import java.util.Properties

plugins {
    id("com.android.application")
    // START: FlutterFire Configuration
    id("com.google.gms.google-services")
    // END: FlutterFire Configuration
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Load Google Maps keys.
// Priority for native Android build:
// 1. Environment variable GOOGLE_MAPS_ANDROID_API_KEY (Android-restricted key)
// 2. local.properties entry GOOGLE_MAPS_ANDROID_API_KEY=...
// 3. Generic GOOGLE_MAPS_API_KEY (env or local.properties)
// 4. Fallback hardcoded default (NOT recommended for production)
val localProps = Properties().apply {
    val f = rootProject.file("local.properties")
    if (f.exists()) {
        f.inputStream().use { load(it) }
    }
}
val fallbackMapsKey = "REPLACE_ME_WITH_REAL_ANDROID_KEY" // <-- put a safe placeholder, don't ship real key

fun firstNonBlank(vararg candidates: String?): String? = candidates.firstOrNull { !it.isNullOrBlank() }

// Try Android–specific key first
val androidKey = firstNonBlank(
    System.getenv("GOOGLE_MAPS_ANDROID_API_KEY"),
    localProps.getProperty("GOOGLE_MAPS_ANDROID_API_KEY")
)

// Then generic key (shared or web) – NOT ideal for Android if it's a browser referrer‑restricted key
val genericKey = firstNonBlank(
    System.getenv("GOOGLE_MAPS_API_KEY"),
    localProps.getProperty("GOOGLE_MAPS_API_KEY")
)

// Decide which to use
val resolvedMapsKey = androidKey ?: genericKey ?: fallbackMapsKey

if (resolvedMapsKey == fallbackMapsKey) {
    println("[build.gradle.kts] WARNING: Using fallback Google Maps key placeholder. Provide a real Android-restricted key via local.properties or environment.")
}

android {
    namespace = "com.agroaipro"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        isCoreLibraryDesugaringEnabled = true
    }

    // Kotlin compiler target will be set for all KotlinCompile tasks below

    // Load release signing config from key.properties if it exists
    val keystorePropertiesFile = rootProject.file("key.properties")
    val keystoreProperties = Properties()
    if (keystorePropertiesFile.exists()) {
        keystorePropertiesFile.inputStream().use { keystoreProperties.load(it) }
    }

    signingConfigs {
        if (keystorePropertiesFile.exists()) {
            create("release") {
                keyAlias = keystoreProperties["keyAlias"] as String
                keyPassword = keystoreProperties["keyPassword"] as String
                storeFile = file(keystoreProperties["storeFile"] as String)
                storePassword = keystoreProperties["storePassword"] as String
            }
        }
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
    applicationId = "com.agroaipro"
    // You can update the following values to match your application needs.
    // For more information, see: https://flutter.dev/to/review-gradle-config.
    // Override the flutter-provided minSdkVersion because some plugins (e.g., tflite_flutter)
    // require a higher minimum Android SDK. Set to 26 to match the plugin's requirement.
    minSdk = 26
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        manifestPlaceholders += mapOf(
            // Single placeholder consumed in AndroidManifest.xml
            "GOOGLE_MAPS_API_KEY" to resolvedMapsKey
        )
    }

    buildTypes {
        release {
            // Use release signing if key.properties exists, otherwise fall back to debug
            val keystorePropertiesFile = rootProject.file("key.properties")
            signingConfig = if (keystorePropertiesFile.exists()) {
                signingConfigs.getByName("release")
            } else {
                // Warning: Debug signing - only for testing, NOT for Play Store!
                println("[build.gradle.kts] WARNING: Using debug signing. Create key.properties for Play Store release!")
                signingConfigs.getByName("debug")
            }
            // Enable ProGuard/R8 minification
            isMinifyEnabled = true
            // Enable resource shrinking
            isShrinkResources = true
            // Add ProGuard rules
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )
        }
    }
}

flutter {
    source = "../.."
}

dependencies {
    // Required for library desugaring support by some Android AARs (e.g., flutter_local_notifications)
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}

// Ensure Kotlin compile JVM target for this module matches Java (17)
afterEvaluate {
    tasks.withType<org.jetbrains.kotlin.gradle.tasks.KotlinCompile>().configureEach {
        compilerOptions {
            jvmTarget.set(org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17)
        }
    }
}
