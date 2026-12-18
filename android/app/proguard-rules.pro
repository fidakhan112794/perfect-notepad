# App classes
-keep class com.fidbyte.perfectnotepad.** { *; }

# Flutter & plugins
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }
-keep class com.github.dart_lang.jni.** { *; }

# Room & SQLite (fixes WorkDatabase_Impl InstantiationException under R8 full mode)
-keep class * extends androidx.room.RoomDatabase {
    public <init>();
    <init>(...);
}
-keepclassmembers class * extends androidx.room.RoomDatabase {
    public <init>();
    <init>(...);
}
-keep class androidx.room.** { *; }
-keep class androidx.sqlite.** { *; }

# AndroidX WorkManager & Startup & ProfileInstaller
-keep class androidx.work.** { *; }
-keep class * extends androidx.work.Worker { <init>(...); }
-keep class * extends androidx.work.ListenableWorker { <init>(...); }
-keep class * extends androidx.work.InputMerger { <init>(...); }
-keep class * extends androidx.startup.Initializer { <init>(); }
-keep class androidx.startup.** { *; }
-keep class androidx.profileinstaller.** { *; }
-keep class androidx.lifecycle.ProcessLifecycleInitializer { <init>(); }

# Google Mobile Ads / AdMob & UMP
-keep class com.google.android.gms.ads.** { *; }
-keep class com.google.ads.** { *; }
-keep class com.google.android.ump.** { *; }
-keepclassmembers class * {
    @android.webkit.JavascriptInterface <methods>;
}
