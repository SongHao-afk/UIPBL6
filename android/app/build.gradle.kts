plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Match dotenv's first-key-wins rule, quotes, export prefix and inline comments.
// Keep this flag a literal boolean; other .env values may still use interpolation.
val environmentFile = rootProject.file("../.env")
val allowHttpAssignment = Regex("""^\s*(?:export\s+)?APP_ALLOW_HTTP\s*=\s*(.*)$""")
val allowHttpLiteral = Regex("""^(?:"(true|false)"|'(true|false)'|(true|false))\s*(?:#.*)?$""", RegexOption.IGNORE_CASE)
val allowHttpValue = if (environmentFile.exists()) {
    environmentFile.readLines().firstNotNullOfOrNull { allowHttpAssignment.matchEntire(it)?.groupValues?.get(1) }
} else null
val allowHttp = allowHttpValue?.let { value ->
    val parsed = allowHttpLiteral.matchEntire(value.trim())
        ?: throw GradleException("APP_ALLOW_HTTP must be literal true or false; quotes and inline comments are allowed.")
    parsed.groupValues.drop(1).first { it.isNotEmpty() }.equals("true", ignoreCase = true)
} ?: false

android {
    namespace = "com.example.flutter_pbl6"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_11.toString()
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        // ".v2" installs next to the first app (com.example.flutter_pbl6) instead of replacing it.
        applicationId = "com.example.flutter_pbl6.v2"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        manifestPlaceholders["allowHttp"] = allowHttp.toString()
    }

    buildTypes {
        release {
            // TODO: Add your own signing config for the release build.
            // Signing with the debug keys for now, so `flutter run --release` works.
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

flutter {
    source = "../.."
}
