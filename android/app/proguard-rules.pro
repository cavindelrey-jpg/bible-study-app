# Flutter embedding & plugins
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }

# JNI & native methods
-keepclasseswithmembernames class * {
    native <methods>;
}

# AndroidX
-keep class androidx.** { *; }
-dontwarn androidx.**

# Play Core & Split Install
-dontwarn com.google.android.play.core.**

# Supabase / Postgrest / GoTrue
-keep class io.supabase.** { *; }
-dontwarn io.supabase.**

# Keep generic signatures and annotations for JSON serialization
-keepattributes Signature, *Annotation*
