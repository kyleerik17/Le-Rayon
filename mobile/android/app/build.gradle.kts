import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val releaseSigningFile = rootProject.file("key.properties")
val releaseSigningProperties = Properties().apply {
    if (releaseSigningFile.exists()) releaseSigningFile.inputStream().use { load(it) }
}
val signingValues = listOf("storeFile", "storePassword", "keyAlias", "keyPassword")
    .map { releaseSigningProperties.getProperty(it).orEmpty() }
val releaseKeystore = signingValues.firstOrNull()?.takeIf { it.isNotBlank() }?.let { rootProject.file(it) }
val releaseSigningConfigured = signingValues.all { it.isNotBlank() && !it.startsWith("REPLACE_") } &&
    releaseKeystore?.isFile == true

android {
    namespace = "com.stockpro.app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    if (releaseSigningConfigured) {
        signingConfigs {
            create("release") {
                storeFile = rootProject.file(releaseSigningProperties.getProperty("storeFile"))
                storePassword = releaseSigningProperties.getProperty("storePassword")
                keyAlias = releaseSigningProperties.getProperty("keyAlias")
                keyPassword = releaseSigningProperties.getProperty("keyPassword")
            }
        }
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.stockpro.app"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        getByName("release") {
            if (releaseSigningConfigured) signingConfig = signingConfigs.getByName("release")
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

if (!releaseSigningConfigured) {
    tasks.configureEach {
        if (name == "assembleRelease" || name == "bundleRelease" || name.startsWith("packageRelease")) {
            doFirst {
                throw GradleException(
                    "Signature Android release absente. Configure mobile/android/key.properties avec une clé privée hors dépôt."
                )
            }
        }
    }
}
