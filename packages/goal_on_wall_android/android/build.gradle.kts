group = "com.goalonwall.android"
version = "1.0"

plugins {
    id("com.android.library")
}

// Java on purpose: a plugin with Kotlin in it breaks whenever Flutter and the
// Android Gradle Plugin change how Kotlin is set up.
android {
    namespace = "com.goalonwall.android"
    compileSdk = 36

    defaultConfig {
        minSdk = 24
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    testOptions {
        unitTests.isIncludeAndroidResources = true
    }
}

dependencies {
    testImplementation("junit:junit:4.13.2")
    testImplementation("org.robolectric:robolectric:4.16")
}
