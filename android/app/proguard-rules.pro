# Flutter, AdMob, UMP Consent, Play Billing & Firebase ProGuard / R8 Keep Rules
-keepattributes SourceFile,LineNumberTable,*Annotation*

# Flutter Engine & Plugins
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }

# Google Mobile Ads SDK (AdMob) & User Messaging Platform (UMP / GDPR)
-keep class com.google.android.gms.ads.** { *; }
-keep class com.google.ads.** { *; }
-keep class com.google.android.ump.** { *; }
-dontwarn com.google.android.gms.ads.**
-dontwarn com.google.android.ump.**

# Google Play Billing Library (IAP & Subscriptions)
-keep class com.android.billingclient.api.** { *; }
-dontwarn com.android.billingclient.**

# Firebase Auth & Cloud Firestore
-keep class com.google.firebase.** { *; }
-keepattributes Signature

# Optional Flutter deferred-components Play Core references
-dontwarn com.google.android.play.core.**
