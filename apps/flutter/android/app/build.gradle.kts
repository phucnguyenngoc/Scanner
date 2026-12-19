plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// T14: take the detector and fixtures from the Kotlin baseline at build time.
// Only debug consumes these two generated directories.
val baseline = rootProject.layout.projectDirectory.dir("../../kotlin/app/src")
val probeSources = layout.buildDirectory.dir("generated/probe/debug/kotlin")
val probeAssets = layout.buildDirectory.dir("generated/probe/debug/assets")
val syncProbeSources = tasks.register<Sync>("syncProbeSources") {
    from(baseline.dir("main/java")) {
        include("com/example/docscan/engine/DocumentDetector.kt")
        include("com/example/docscan/model/DocumentQuad.kt")
    }
    into(probeSources)
}
val syncProbeAssets = tasks.register<Sync>("syncProbeAssets") {
    from(baseline.dir("test/resources/ground_truth")) {
        into("flutter_assets/probe")
    }
    into(probeAssets)
}
tasks.matching { it.name == "preDebugBuild" }.configureEach {
    dependsOn(syncProbeSources, syncProbeAssets)
}

android {
    sourceSets {
        getByName("debug") {
            java.srcDir(probeSources.get().asFile)
            assets.srcDir(probeAssets.get().asFile)
        }
        // Share the no-op probe between profile and release.
        matching { it.name == "profile" || it.name == "release" }.configureEach {
            java.srcDir("src/nonDebug/kotlin")
        }
    }

    namespace = "com.dnscanner.preview.dnscanner"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.dnscanner.preview.dnscanner"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            // TODO: Add your own signing config for the release build.
            // Signing with the debug keys for now, so `flutter run --release` works.
            signingConfig = signingConfigs.getByName("debug")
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
