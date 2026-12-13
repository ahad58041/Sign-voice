import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Release signing (plan 15.3): android/key.properties and the .jks it names
// stay out of git (9.4). Without them, release builds fall back to the debug
// key so a fresh checkout still builds.
val keyProperties = Properties().apply {
    val file = rootProject.file("key.properties")
    if (file.exists()) file.inputStream().use { load(it) }
}

android {
    namespace = "com.signvoice.signvoice"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // Never change the application id: it would move the app's data folder
        // and lose recorded clips (plan D2).
        applicationId = "com.signvoice.signvoice"
        // MediaPipe tasks-vision 1.3.0 declares minSdk 28 (Android 9). Pinned
        // so a future Flutter default cannot change it silently (plan 9.3,
        // raised from 24 in the spike, 10.4).
        minSdk = 28
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (keyProperties.containsKey("storeFile")) {
            create("release") {
                storeFile = file(keyProperties.getProperty("storeFile"))
                storePassword = keyProperties.getProperty("storePassword")
                keyAlias = keyProperties.getProperty("keyAlias")
                keyPassword = keyProperties.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            // The release key when key.properties exists, else the debug key.
            // Moving an installed app from one key to the other needs an
            // uninstall, which deletes its data: back it up first (plan 15.3).
            signingConfig = signingConfigs.findByName("release")
                ?: signingConfigs.getByName("debug")
            // R8 must not rename MediaPipe's protobuf fields (see the file).
            proguardFiles("proguard-rules.pro")
        }
    }

    // MediaPipe memory-maps its .task model files, which fails on compressed
    // assets ("is probably compressed", plan 10.3 step 5).
    androidResources {
        noCompress += "task"
    }
}

dependencies {
    // Hand and pose landmarks (plan 7). One exact version, checked for 16 KB
    // aligned native libraries in the release APK (plan 10.3 step 5).
    implementation("com.google.mediapipe:tasks-vision:1.3.0")
    // Camera owned by Kotlin (plan 10.2 Option B, chosen in the spike, 10.4).
    implementation("androidx.camera:camera-core:1.6.2")
    implementation("androidx.camera:camera-camera2:1.6.2")
    implementation("androidx.camera:camera-lifecycle:1.6.2")
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}
