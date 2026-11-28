plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// `flutter build apk --split-per-abi` mengatur `splits.abi`. AGP menolak
// `ndk.abiFilters` yang aktif bersamaan dengan splits, jadi filter hanya
// dipakai untuk APK universal.
val isSplitPerAbi = project.hasProperty("split-per-abi")

android {
    namespace = "com.jq.jq_tools"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        applicationId = "com.jq.jq_tools"
        // Flutter 3.35 memaksa minimum API 24 (Android 7.0). Nilai 23 akan
        // otomatis ditulis ulang oleh `flutter build`, jadi ditulis eksplisit.
        minSdk = 24
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName

        if (!isSplitPerAbi) {
            // onnxruntime 1.4.1 hanya membawa libonnxruntime.so untuk
            // arm64-v8a dan armeabi-v7a. Tanpa filter ini, APK x86_64 akan
            // dibuat tetapi fitur AI selalu gagal (library native tidak ada).
            ndk {
                abiFilters += listOf("arm64-v8a", "armeabi-v7a")
            }
        }
    }

    buildTypes {
        release {
            // TODO: Ganti dengan keystore rilis milikmu sebelum publikasi.
            // Sementara memakai debug key agar `flutter run --release` jalan.
            signingConfig = signingConfigs.getByName("debug")

            // R8/minify dimatikan agar tidak ada kelas plugin yang terhapus.
            // Aturan keep tetap disediakan bila nanti ingin diaktifkan.
            isMinifyEnabled = false
            isShrinkResources = false
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
        }
    }
}

flutter {
    source = "../.."
}
