plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.adikern.sir_gen_ahanna"
    compileSdk = 36
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.adikern.sir_gen_ahanna"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        // The in-app video call (Jitsi SDK) needs Android 8.0 or newer.
        minSdk = maxOf(flutter.minSdkVersion, 26)
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        // The Jitsi SDK adds ~45 MB of native code per chip type. Build one APK per type:
        // flutter build apk --release --android-project-arg abi=arm64-v8a   (most phones)
        // flutter build apk --release --android-project-arg abi=armeabi-v7a (older 32-bit phones)
    }

    (project.findProperty("abi") as String?)?.let { keep ->
        packaging {
            jniLibs {
                listOf("arm64-v8a", "armeabi-v7a", "x86_64", "x86")
                    .filter { it != keep }
                    .forEach { excludes += "lib/$it/**" }
            }
        }
    }

    buildTypes {
        release {
            // TODO: Add your own signing config for the release build.
            // Signing with the debug keys for now, so `flutter run --release` works.
            signingConfig = signingConfigs.getByName("debug")
            // The Jitsi SDK (React Native inside) looks up its classes and resources by name.
            // Code and resource shrinking renames or drops them and the app crashes at launch.
            isMinifyEnabled = false
            isShrinkResources = false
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

// The Jitsi SDK ships its own copy of the media3 RTSP classes inside react-native-video,
// which clashes with the one video_player pulls in. Keep only Jitsi's copy.
configurations.all {
    exclude(group = "androidx.media3", module = "media3-exoplayer-rtsp")
}
