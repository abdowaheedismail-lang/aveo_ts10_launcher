-keep class com.aveo.launcher.aveo_ts10_launcher.** { *; }
-keepclassmembers class * {
    @android.webkit.JavascriptInterface <methods>;
}
-dontwarn android.bluetooth.**