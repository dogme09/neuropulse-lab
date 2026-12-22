import 'package:flutter/foundation.dart';

/// Centralized Google AdMob Configuration for NeuroPulse Lab (Kuralgames).
///
/// IMPORTANT FOR GOOGLE PLAY STORE PRODUCTION RELEASE:
/// 1. Create your App and Ad Units in Google AdMob (https://apps.admob.com).
/// 2. Replace the `prod*` unit IDs below with your Kuralgames Ad Unit IDs.
/// 3. Update `com.google.android.gms.ads.APPLICATION_ID` inside
///    `android/app/src/main/AndroidManifest.xml`.
/// 4. Set [useTestAds] to `false` before running `flutter build appbundle --release`.
class AdConfig {
  /// Keep `true` during development and QA to prevent invalid traffic violations.
  static const bool useTestAds = true;

  /// Minimum cooldown between interstitial ads (policy-friendly UX).
  static const Duration interstitialCooldown = Duration(seconds: 90);

  // Official Google AdMob Android Test Ad Unit IDs
  static const String _testAndroidBannerId =
      'ca-app-pub-3940256099942544/6300978111';
  static const String _testAndroidInterstitialId =
      'ca-app-pub-3940256099942544/1033173712';
  static const String _testAndroidRewardedId =
      'ca-app-pub-3940256099942544/5224354917';

  // Kuralgames Production Ad Unit IDs (replace before Play Store release)
  static const String _prodAndroidBannerId =
      'ca-app-pub-XXXXXXXXXXXXXXXX/1111111111';
  static const String _prodAndroidInterstitialId =
      'ca-app-pub-XXXXXXXXXXXXXXXX/2222222222';
  static const String _prodAndroidRewardedId =
      'ca-app-pub-XXXXXXXXXXXXXXXX/3333333333';

  static bool get isMobileAdsSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  static String get bannerAdUnitId =>
      useTestAds ? _testAndroidBannerId : _prodAndroidBannerId;

  static String get interstitialAdUnitId =>
      useTestAds ? _testAndroidInterstitialId : _prodAndroidInterstitialId;

  static String get rewardedAdUnitId =>
      useTestAds ? _testAndroidRewardedId : _prodAndroidRewardedId;
}
