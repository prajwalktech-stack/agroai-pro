# 🛡️ AgroAI Pro - ProGuard Rules (Anti-Reverse Engineering)
# Aggressive obfuscation + Security protection

# ============================================
# AGGRESSIVE OBFUSCATION
# ============================================
-repackageclasses ''
-allowaccessmodification
-optimizations !code/simplification/arithmetic
-optimizationpasses 5
-overloadaggressively

# String encryption (makes API keys harder to find)
-adaptclassstrings
-adaptresourcefilenames

# Remove debug logging
-assumenosideeffects class android.util.Log {
    public static *** d(...);
    public static *** v(...);
    public static *** i(...);
    public static *** w(...);
}

# ============================================
# KEEP FLUTTER
# ============================================
-keep class io.flutter.** { *; }
-keep class io.flutter.embedding.** { *; }
-keep class io.flutter.plugin.** { *; }

# ============================================
# KEEP TENSORFLOW LITE
# ============================================
-keep class org.tensorflow.lite.** { *; }
-keep interface org.tensorflow.lite.** { *; }
-dontwarn org.tensorflow.lite.**

# Keep TensorFlow Lite GPU delegate
-keep class org.tensorflow.lite.gpu.** { *; }
-dontwarn org.tensorflow.lite.gpu.**

# Keep Google ML Kit classes
-keep class com.google.mlkit.** { *; }
-dontwarn com.google.mlkit.**

# Keep Google AI/Gemini classes
-keep class com.google.ai.** { *; }
-keep class com.google.generativeai.** { *; }
-dontwarn com.google.ai.**

# Keep Flutter classes
-keep class io.flutter.** { *; }
-keep class io.flutter.embedding.** { *; }

# Keep image picker classes
-keep class com.example.image_picker.** { *; }

# Keep Geolocator classes
-keep class com.baseflow.geolocator.** { *; }

# Keep speech recognition classes
-keep class com.csdcorp.speech_to_text.** { *; }
-keep class com.google.android.speech.** { *; }

# Keep TTS classes
-keep class com.tencent.tts.** { *; }

# Keep Google Play Core classes (for Flutter deferred components)
-keep class com.google.android.play.core.** { *; }
-keep interface com.google.android.play.core.** { *; }
-dontwarn com.google.android.play.core.**

# Keep Flutter Play Store Split Application
-keep class io.flutter.embedding.android.FlutterPlayStoreSplitApplication { *; }
-keep class io.flutter.embedding.engine.deferredcomponents.** { *; }
