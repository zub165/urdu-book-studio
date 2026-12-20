# Flutter
-keep class io.flutter.** { *; }
-dontwarn io.flutter.embedding.**

# audioplayers / file_picker / url_launcher platform channels
-keep class xyz.luan.audioplayers.** { *; }
-keep class com.mr.flutter.plugin.filepicker.** { *; }
-keep class io.flutter.plugins.urllauncher.** { *; }

-keepattributes Signature
-keepattributes *Annotation*
-dontwarn sun.misc.**
