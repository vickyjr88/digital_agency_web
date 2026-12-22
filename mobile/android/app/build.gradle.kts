import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Release signing uses the same upload key as the Drip Emporium app, with the same four
// settings: storeFile, storePassword, keyAlias and keyPassword. They are read from
// android/key.properties if that file exists (it is never committed), otherwise from Gradle
// properties, e.g. ~/.gradle/gradle.properties, which is where the Drip Emporium build reads them.
// Nothing secret is kept in this repository.
val keyProperties = Properties().apply {
    val file = rootProject.file("key.properties")
    if (file.exists()) file.inputStream().use { load(it) }
}

fun signingValue(name: String): String? =
    (keyProperties.getProperty(name) ?: project.findProperty(name)?.toString())?.trim()?.takeIf { it.isNotEmpty() }

val releaseKey: Map<String, String>? = listOf("storeFile", "storePassword", "keyAlias", "keyPassword")
    .associateWith { signingValue(it) }
    .takeIf { values -> values.values.all { it != null } }
    ?.mapValues { it.value!! }

android {
    namespace = "ke.co.volt254.app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "ke.co.volt254.app"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (releaseKey != null) {
            create("release") {
                // Read the same way as the Drip Emporium app: absolute, or relative to android/app.
                storeFile = file(releaseKey.getValue("storeFile"))
                storePassword = releaseKey.getValue("storePassword")
                keyAlias = releaseKey.getValue("keyAlias")
                keyPassword = releaseKey.getValue("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            // Never fall back to the debug key: Play only accepts the upload key.
            signingConfig = if (releaseKey != null) signingConfigs.getByName("release") else null
        }
    }
}

// A release built without the upload key would be unsigned and useless, so stop early and say why.
gradle.taskGraph.whenReady {
    val wantsRelease = allTasks.any { task ->
        task.project == project && (task.name == "assembleRelease" || task.name == "bundleRelease")
    }
    if (wantsRelease && releaseKey == null) {
        throw GradleException(
            "No upload key found. Add storeFile, storePassword, keyAlias and keyPassword to " +
                "android/key.properties or ~/.gradle/gradle.properties (the same settings the Drip Emporium app uses)."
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
