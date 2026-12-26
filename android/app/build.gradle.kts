import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// The permanent signing key, described in android/key.properties. That file and
// the key stay out of git; docs/releasing.md says how to make them.
val keyProperties = rootProject.file("key.properties")

android {
    namespace = "com.goalonwall.goal_on_wall"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.goalonwall.goal_on_wall"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (keyProperties.exists()) {
            create("release") {
                val keys = Properties().apply { keyProperties.reader().use { load(it) } }
                fun key(name: String) = keys.getProperty(name)
                    ?: throw GradleException("android/key.properties has no $name")
                storeFile = rootProject.file(key("storeFile"))
                storePassword = key("storePassword")
                keyAlias = key("keyAlias")
                keyPassword = key("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            // Without the permanent key, `flutter run --release` still works.
            signingConfig = signingConfigs.getByName(
                if (keyProperties.exists()) "release" else "debug"
            )
        }
    }
}

if (!keyProperties.exists()) {
    tasks.matching { it.name == "packageRelease" }.configureEach {
        doLast {
            // Flutter runs Gradle with -q, which hides anything below this level.
            logger.quiet(
                "WARNING: signed with this computer's debug key. Do not publish this " +
                    "build: see docs/releasing.md."
            )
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
