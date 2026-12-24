import 'package:flutter/foundation.dart';

/// Centralized Google AdMob Configuration for NeuroPulse Lab (Kuralgames).
///
/// ZERO-CODE PRODUCTION SWITCH:
/// Pass real Kuralgames AdMob IDs at build time via `--dart-define` (or GitHub
/// Actions repository secrets in `.github/workflows/android_release.yml`):
///   --dart-define=ADMOB_USE_PROD=true
///   --dart-define=ADMOB_BANNER_ID=ca-app-pub-.../...
///   --dart-define=ADMOB_INTERSTITIAL_ID=ca-app-pub-.../...
///   --dart-define=ADMOB_REWARDED_ID=ca-app-pub-.../...
///
/// Safety guard: automatically falls back to official Google Test Ad Unit IDs
/// whenever `ADMOB_USE_PROD` is false or an ID is empty/placeholder, preventing
/// accidental invalid-traffic policy violations during QA.
class AdConfig {
  static const bool _envUseProd =
      bool.fromEnvironment('ADMOB_USE_PROD', defaultValue: false);
  static const String _envBannerId =
      String.fromEnvironment('ADMOB_BANNER_ID', defaultValue: '');
  static const String _envInterstitialId =
      String.fromEnvironment('ADMOB_INTERSTITIAL_ID', defaultValue: '');
  static const String _envRewardedId =
      String.fromEnvironment('ADMOB_REWARDED_ID', defaultValue: '');

  /// True while running test ads (default in dev/QA).
  static bool get useTestAds => !_envUseProd;

  /// Minimum cooldown between interstitial ads (policy-friendly UX between shifts).
  static const Duration interstitialCooldown = Duration(seconds: 60);

  // Official Google AdMob Android Test Ad Unit IDs
  static const String _testAndroidBannerId =
      'ca-app-pub-3940256099942544/6300978111';
  static const String _testAndroidInterstitialId =
      'ca-app-pub-3940256099942544/1033173712';
  static const String _testAndroidRewardedId =
      'ca-app-pub-3940256099942544/5224354917';

  static bool _isValidProdId(String id) =>
      id.startsWith('ca-app-pub-') &&
      id.contains('/') &&
      !id.contains('XXXX');

  static bool get isMobileAdsSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  static String get bannerAdUnitId =>
      (_envUseProd && _isValidProdId(_envBannerId))
          ? _envBannerId
          : _testAndroidBannerId;

  static String get interstitialAdUnitId =>
      (_envUseProd && _isValidProdId(_envInterstitialId))
          ? _envInterstitialId
          : _testAndroidInterstitialId;

  static String get rewardedAdUnitId =>
      (_envUseProd && _isValidProdId(_envRewardedId))
          ? _envRewardedId
          : _testAndroidRewardedId;
}
