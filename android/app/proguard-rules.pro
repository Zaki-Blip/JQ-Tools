# Aturan keep untuk JQ' Tools.
#
# R8/minify saat ini DIMATIKAN di android/app/build.gradle.kts. File ini tetap
# disiapkan agar build tetap aman bila nanti `isMinifyEnabled = true`.
#
# ONNX Runtime di Flutter memakai dart:ffi + JNI, sehingga kelas Java plugin
# tidak boleh dihapus/di-rename oleh R8.

-keep class com.gtbluesky.onnxruntime.** { *; }
-keep class ai.onnxruntime.** { *; }
-keepclassmembers class * {
    native <methods>;
}

# Flutter embedding.
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }
-dontwarn io.flutter.embedding.**

# Plugin yang memakai reflection / platform channel.
-keep class com.baseflow.** { *; }
-keep class dev.fluttercommunity.plus.** { *; }
-keep class com.natsuk4ze.gal.** { *; }

# Jangan menyarangkan kelas anonim yang dipakai callback.
-keepattributes Signature
-keepattributes *Annotation*
