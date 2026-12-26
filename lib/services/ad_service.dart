import 'dart:async';
import 'package:flutter/services.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:material_ui/material_ui.dart';
import '../config/ad_config.dart';
import '../l10n/app_localizations.dart';
import '../theme/app_theme.dart';

/// Singleton service managing Google AdMob lifecycle (Anchored Adaptive Banner,
/// cooldown-guarded Interstitial, high-value Opt-In Rewarded Ads) plus strict
/// US (COPPA / CCPA / CPRA), EU/UK (GDPR / IAB TCF / UMP), and Türkiye (6698 KVKK)
/// regulatory compliance.
class AdService {
  AdService._();
  static final AdService instance = AdService._();

  bool _initialized = false;
  bool _privacyOptionsRequired = false;
  bool _isMinorProtected = false;
  bool _nonPersonalizedAds = false;
  bool _loadingInterstitial = false;
  bool _loadingRewarded = false;

  InterstitialAd? _interstitialAd;
  RewardedAd? _rewardedAd;
  DateTime? _lastInterstitialShownAt;

  final ValueNotifier<bool> adFreeNotifier = ValueNotifier<bool>(false);
  final ValueNotifier<int> adConfigVersion = ValueNotifier<int>(0);
  bool _isProVip = false;
  int _loadGeneration = 0;

  bool get isInitialized => _initialized;
  bool get isPrivacyOptionsRequired => _privacyOptionsRequired;
  bool get isMinorProtected => _isMinorProtected;
  bool get nonPersonalizedAds => _nonPersonalizedAds || _isMinorProtected;
  bool get isAdFree => adFreeNotifier.value;
  bool get isProVip => _isProVip;

  void _bumpAdConfigVersion() {
    _loadGeneration++;
    adConfigVersion.value++;
  }

  /// Syncs purchased Google Play Billing entitlements (Remove Ads / NeuroPulse Pro).
  void setEntitlements({
    required bool isAdFree,
    required bool isProVip,
  }) {
    final effectiveAdFree = isAdFree || isProVip;
    final changed =
        _isProVip != isProVip || adFreeNotifier.value != effectiveAdFree;
    _isProVip = isProVip;
    if (adFreeNotifier.value != effectiveAdFree) {
      adFreeNotifier.value = effectiveAdFree;
    }
    if (effectiveAdFree) {
      _interstitialAd?.dispose();
      _interstitialAd = null;
    }
    if (isProVip) {
      _rewardedAd?.dispose();
      _rewardedAd = null;
    }
    if (changed) {
      _bumpAdConfigVersion();
    }
  }

  bool get _isTestEnvironment {
    try {
      return ServicesBinding.instance.runtimeType.toString().contains('Test');
    } catch (_) {
      return false;
    }
  }

  /// Builds a legally compliant [AdRequest] honoring CCPA/GDPR/KVKK non-personalized opt-out.
  AdRequest buildAdRequest() {
    return AdRequest(
      nonPersonalizedAds: nonPersonalizedAds,
    );
  }

  Future<void> _pushRequestConfiguration() async {
    if (!AdConfig.isMobileAdsSupported || _isTestEnvironment) return;
    try {
      await MobileAds.instance.updateRequestConfiguration(
        RequestConfiguration(
          ageRestrictedTreatment: _isMinorProtected
              ? AgeRestrictedTreatment.child
              : AgeRestrictedTreatment.unspecified,
          maxAdContentRating: _isMinorProtected
              ? MaxAdContentRating.g
              : MaxAdContentRating.t,
        ),
      );
    } catch (e) {
      debugPrint('AdService request config warning: $e');
    }
  }

  /// Applies COPPA / GDPR Art. 8 / KVKK child & privacy protection flags to Google Mobile Ads.
  Future<void> applyComplianceConfiguration({
    required bool isMinorProtected,
    required bool nonPersonalizedAdsOnly,
    bool reloadAds = true,
  }) async {
    _isMinorProtected = isMinorProtected;
    _nonPersonalizedAds = isMinorProtected || nonPersonalizedAdsOnly;
    _bumpAdConfigVersion();

    if (!AdConfig.isMobileAdsSupported || _isTestEnvironment) {
      return;
    }
    await _pushRequestConfiguration();

    // Reload cached ads so new consent/non-personalized flags take effect immediately
    _interstitialAd?.dispose();
    _interstitialAd = null;
    _rewardedAd?.dispose();
    _rewardedAd = null;
    if (reloadAds && _initialized) {
      _loadInterstitial();
      _loadRewarded();
    }
  }

  /// Requests Google UMP consent (GDPR/US States) and applies COPPA RequestConfiguration
  /// BEFORE initializing MobileAds SDK.
  Future<void> initialize({
    bool isMinorProtected = false,
    bool nonPersonalizedAdsOnly = false,
  }) async {
    _isMinorProtected = isMinorProtected;
    _nonPersonalizedAds = isMinorProtected || nonPersonalizedAdsOnly;

    if (_initialized) {
      await applyComplianceConfiguration(
        isMinorProtected: _isMinorProtected,
        nonPersonalizedAdsOnly: _nonPersonalizedAds,
      );
      return;
    }
    if (!AdConfig.isMobileAdsSupported || _isTestEnvironment) {
      _initialized = true;
      _bumpAdConfigVersion();
      return;
    }

    // Set COPPA/child-directed RequestConfiguration BEFORE MobileAds.initialize()
    await _pushRequestConfiguration();
    await _gatherConsent();

    try {
      final canRequest = await ConsentInformation.instance.canRequestAds();
      // In production, strictly refuse to initialize ads unless UMP permits requesting ads
      if (canRequest || AdConfig.useTestAds) {
        await MobileAds.instance.initialize();
        _initialized = true;
        _bumpAdConfigVersion();
        _loadInterstitial();
        _loadRewarded();
      }
    } catch (e) {
      debugPrint('AdService init warning: $e');
    }
  }

  Future<void> _gatherConsent() async {
    final infoCompleter = Completer<bool>();
    try {
      final params = ConsentRequestParameters(
        tagForUnderAgeOfConsent: _isMinorProtected,
      );
      ConsentInformation.instance.requestConsentInfoUpdate(
        params,
        () {
          if (!infoCompleter.isCompleted) infoCompleter.complete(true);
        },
        (FormError error) {
          debugPrint('UMP consent info update error: ${error.message}');
          if (!infoCompleter.isCompleted) infoCompleter.complete(false);
        },
      );
    } catch (e) {
      debugPrint('UMP unavailable: $e');
      if (!infoCompleter.isCompleted) infoCompleter.complete(false);
    }

    // Timeout only applies to the network info fetch — never cut off a user reading the UMP form!
    final infoReady = await infoCompleter.future.timeout(
      const Duration(seconds: 6),
      onTimeout: () => false,
    );
    if (!infoReady) return;

    try {
      await ConsentForm.loadAndShowConsentFormIfRequired((formError) {
        if (formError != null) {
          debugPrint('UMP ConsentForm error: ${formError.message}');
        }
      });
      final status = await ConsentInformation.instance
          .getPrivacyOptionsRequirementStatus();
      _privacyOptionsRequired =
          status == PrivacyOptionsRequirementStatus.required;
    } catch (e) {
      debugPrint('UMP flow warning: $e');
    }
  }

  /// Opens the Google UMP Privacy Options form on Android/iOS (GDPR & US State Privacy)
  /// and immediately refreshes ad consent / SDK state afterwards.
  Future<bool> showPrivacyOptionsForm({bool allowInitialize = true}) async {
    if (!AdConfig.isMobileAdsSupported || _isTestEnvironment) return false;
    bool ok = false;
    try {
      await ConsentForm.showPrivacyOptionsForm((formError) {
        if (formError != null) {
          debugPrint('UMP privacy options error: ${formError.message}');
        } else {
          ok = true;
        }
      });
    } catch (e) {
      debugPrint('UMP privacy options unavailable: $e');
      return false;
    }

    // Refresh SDK & cached ads based on updated UMP consent state
    try {
      final canRequest = await ConsentInformation.instance.canRequestAds();
      if (canRequest && allowInitialize) {
        await _pushRequestConfiguration();
        if (!_initialized) {
          await MobileAds.instance.initialize();
          _initialized = true;
        }
        await applyComplianceConfiguration(
          isMinorProtected: _isMinorProtected,
          nonPersonalizedAdsOnly: _nonPersonalizedAds,
        );
      } else if (!canRequest && !AdConfig.useTestAds) {
        _interstitialAd?.dispose();
        _interstitialAd = null;
        _rewardedAd?.dispose();
        _rewardedAd = null;
        _initialized = false;
        _bumpAdConfigVersion();
      }
    } catch (e) {
      debugPrint('UMP post-privacy refresh warning: $e');
    }
    return ok;
  }

  void _loadInterstitial() {
    if (isAdFree ||
        !AdConfig.isMobileAdsSupported ||
        !_initialized ||
        _loadingInterstitial) {
      return;
    }
    _loadingInterstitial = true;
    final gen = _loadGeneration;
    InterstitialAd.load(
      adUnitId: AdConfig.interstitialAdUnitId,
      request: buildAdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _loadingInterstitial = false;
          if (gen != _loadGeneration || isAdFree || !_initialized) {
            ad.dispose();
            if (!isAdFree && _initialized) _loadInterstitial();
            return;
          }
          _interstitialAd?.dispose();
          _interstitialAd = ad;
          ad.setImmersiveMode(true);
        },
        onAdFailedToLoad: (error) {
          _loadingInterstitial = false;
          debugPrint('InterstitialAd failed to load: ${error.message}');
        },
      ),
    );
  }

  void _loadRewarded() {
    if (_isProVip ||
        !AdConfig.isMobileAdsSupported ||
        !_initialized ||
        _loadingRewarded) {
      return;
    }
    _loadingRewarded = true;
    final gen = _loadGeneration;
    RewardedAd.load(
      adUnitId: AdConfig.rewardedAdUnitId,
      request: buildAdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _loadingRewarded = false;
          if (gen != _loadGeneration || _isProVip || !_initialized) {
            ad.dispose();
            if (!_isProVip && _initialized) _loadRewarded();
            return;
          }
          _rewardedAd?.dispose();
          _rewardedAd = ad;
          ad.setImmersiveMode(true);
        },
        onAdFailedToLoad: (error) {
          _loadingRewarded = false;
          debugPrint('RewardedAd failed to load: ${error.message}');
        },
      ),
    );
  }

  /// Policy-compliant cooldown-guarded Interstitial between natural shift transitions.
  Future<void> showInterstitialIfEligible() async {
    if (isAdFree) return;
    final now = DateTime.now();
    if (_lastInterstitialShownAt != null &&
        now.difference(_lastInterstitialShownAt!) <
            AdConfig.interstitialCooldown) {
      return;
    }

    if (!AdConfig.isMobileAdsSupported) {
      _lastInterstitialShownAt = now;
      return;
    }
    if (!_initialized) return;

    final ad = _interstitialAd;
    if (ad == null) {
      _loadInterstitial();
      return;
    }
    _interstitialAd = null;

    final completer = Completer<void>();
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _loadInterstitial();
        if (!completer.isCompleted) completer.complete();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        ad.dispose();
        _loadInterstitial();
        if (!completer.isCompleted) completer.complete();
      },
    );

    _lastInterstitialShownAt = now;
    try {
      await ad.show();
      await completer.future;
    } catch (e) {
      debugPrint('InterstitialAd show error: $e');
      ad.dispose();
      _loadInterstitial();
    }
  }

  /// Plays an opt-in Rewarded Ad (instant VIP claim for NeuroPulse Pro subscribers,
  /// live AdMob on Android/iOS, safe test preview on Web).
  Future<bool> showRewardedAd(BuildContext context) async {
    if (_isProVip) return true;
    if (AdConfig.isMobileAdsSupported && _initialized && _rewardedAd != null) {
      final ad = _rewardedAd!;
      _rewardedAd = null;
      bool rewarded = false;
      final completer = Completer<bool>();

      ad.fullScreenContentCallback = FullScreenContentCallback(
        onAdDismissedFullScreenContent: (ad) {
          ad.dispose();
          _loadRewarded();
          if (!completer.isCompleted) completer.complete(rewarded);
        },
        onAdFailedToShowFullScreenContent: (ad, error) {
          ad.dispose();
          _loadRewarded();
          if (!completer.isCompleted) completer.complete(false);
        },
      );

      try {
        await ad.show(
          onUserEarnedReward: (ad, reward) {
            rewarded = true;
          },
        );
        return await completer.future;
      } catch (e) {
        debugPrint('RewardedAd show error: $e');
        ad.dispose();
        _loadRewarded();
        return false;
      }
    }

    if (AdConfig.isMobileAdsSupported && _initialized) {
      _loadRewarded();
    }

    if (AdConfig.useTestAds || !AdConfig.isMobileAdsSupported) {
      if (!context.mounted) return false;
      final result = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => const _SimulatedRewardedAdDialog(),
      );
      return result ?? false;
    }

    if (context.mounted) {
      final l10n = AppLocalizations.of(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.tr('ad_not_ready'))),
      );
    }
    return false;
  }
}

class _SimulatedRewardedAdDialog extends StatefulWidget {
  const _SimulatedRewardedAdDialog();

  @override
  State<_SimulatedRewardedAdDialog> createState() =>
      _SimulatedRewardedAdDialogState();
}

class _SimulatedRewardedAdDialogState
    extends State<_SimulatedRewardedAdDialog> {
  int _remaining = 3;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        if (_remaining > 0) _remaining--;
        if (_remaining == 0) timer.cancel();
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final unlocked = _remaining == 0;

    return AlertDialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: AppColors.border),
      ),
      title: Row(
        children: [
          const Icon(Icons.play_circle_filled, color: AppColors.amber),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              l10n.tr('ad_rewarded_title'),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
      content: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppColors.bg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.teal.withValues(alpha: 0.4)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              unlocked ? Icons.verified : Icons.ondemand_video_rounded,
              size: 42,
              color: unlocked ? AppColors.phosphorGreen : AppColors.teal,
            ),
            const SizedBox(height: 10),
            Text(
              l10n.tr('ad_rewarded_sim_desc'),
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.textSecondary,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 12),
            if (!unlocked)
              Text(
                l10n.tr('ad_rewarded_countdown', {'sec': '$_remaining'}),
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontWeight: FontWeight.w700,
                  color: AppColors.amber,
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.tr('settings_cancel')),
        ),
        ElevatedButton(
          onPressed: unlocked ? () => Navigator.of(context).pop(true) : null,
          child: Text(l10n.tr('ad_rewarded_claim')),
        ),
      ],
    );
  }
}
