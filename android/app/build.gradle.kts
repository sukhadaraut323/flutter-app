plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.example.donor_connect"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = "27.0.12077973"

    defaultConfig {
        // Application ID for your app
        applicationId = "com.example.donor_connect"
        
        // SDK versions
        minSdk = flutter.minSdkVersion.toString().toInt()
        targetSdk = flutter.targetSdkVersion.toString().toInt()
        
        // Version settings
        versionCode = flutter.versionCode.toString().toInt()
        versionName = flutter.versionName
        
        // Enable back navigation gesture
        manifestPlaceholders["enableOnBackInvokedCallback"] = true
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    buildTypes {
        debug {
            signingConfig = signingConfigs.getByName("debug")
        }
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

// Copy APK to Flutter's expected locations after build
afterEvaluate {
    tasks.named("assembleDebug") {
        doLast {
            val buildDir = layout.buildDirectory.get().asFile
            // Copy to standard location
            copy {
                from("${buildDir}/outputs/apk/debug")
                into("${project.rootDir}/../build/app/outputs/apk/debug")
                include("*.apk", "*.json")
            }
            // Copy to flutter-apk location
            copy {
                from("${buildDir}/outputs/apk/debug")
                into("${project.rootDir}/../build/app/outputs/flutter-apk")
                include("*.apk", "*.json")
            }
        }
    }
    
    tasks.named("assembleRelease") {
        doLast {
            val buildDir = layout.buildDirectory.get().asFile
            // Copy to standard location
            copy {
                from("${buildDir}/outputs/apk/release")
                into("${project.rootDir}/../build/app/outputs/apk/release")
                include("*.apk", "*.json")
            }
            // Copy to flutter-apk location
            copy {
                from("${buildDir}/outputs/apk/release")
                into("${project.rootDir}/../build/app/outputs/flutter-apk")
                include("*.apk", "*.json")
            }
        }
    }
}
