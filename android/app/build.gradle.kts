import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Release signing reads android/key.properties (gitignored; copy
// key.properties.example and see ARCHITECTURE.md -> Release signing). A release
// build without it stops with the reason: it never falls back to the debug key.
val keystorePropertiesFile = rootProject.file("key.properties")
val keystoreProperties = Properties()
if (keystorePropertiesFile.exists()) {
    FileInputStream(keystorePropertiesFile).use { keystoreProperties.load(it) }
}

fun signingValue(name: String): String? =
    keystoreProperties.getProperty(name)?.trim()?.takeUnless { it.isEmpty() || it == "CHANGE_ME" }

// Names what is wrong, never a value.
val releaseSigningProblem: String? = run {
    val missing = listOf("storeFile", "storePassword", "keyAlias", "keyPassword").filter { signingValue(it) == null }
    when {
        !keystorePropertiesFile.exists() -> "android/key.properties is missing"
        missing.isNotEmpty() -> "android/key.properties has no value for ${missing.joinToString()}"
        !file(signingValue("storeFile")!!).exists() -> "the file named by storeFile in android/key.properties was not found"
        else -> null
    }
}

android {
    namespace = "com.florex.customer"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.florex.customer"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        manifestPlaceholders["florexLinkHost"] = providers.gradleProperty("florexLinkHost").get()
    }

    signingConfigs {
        if (releaseSigningProblem == null) {
            create("release") {
                storeFile = file(signingValue("storeFile")!!)
                storePassword = signingValue("storePassword")
                keyAlias = signingValue("keyAlias")
                keyPassword = signingValue("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = if (releaseSigningProblem == null) signingConfigs.getByName("release") else null
        }
    }
}

// Stops before anything is compiled. Debug and profile builds are not affected.
gradle.taskGraph.whenReady {
    if (releaseSigningProblem != null && hasTask("${project.path}:preReleaseBuild")) {
        throw GradleException(
            "This release build cannot be signed: $releaseSigningProblem. " +
                "See ARCHITECTURE.md -> Release signing. For a test phone use a debug or profile build.",
        )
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
