import 'dart:async';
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

  InterstitialAd? _interstitialAd;
  RewardedAd? _rewardedAd;
  DateTime? _lastInterstitialShownAt;

  bool get isInitialized => _initialized;
  bool get isPrivacyOptionsRequired => _privacyOptionsRequired;
  bool get isMinorProtected => _isMinorProtected;
  bool get nonPersonalizedAds => _nonPersonalizedAds || _isMinorProtected;

  /// Builds a legally compliant [AdRequest] honoring CCPA/GDPR/KVKK non-personalized opt-out.
  AdRequest buildAdRequest() {
    return AdRequest(
      nonPersonalizedAds: nonPersonalizedAds,
    );
  }

  /// Applies COPPA / GDPR Art. 8 / KVKK child & privacy protection flags to Google Mobile Ads.
  Future<void> applyComplianceConfiguration({
    required bool isMinorProtected,
    required bool nonPersonalizedAdsOnly,
  }) async {
    _isMinorProtected = isMinorProtected;
    _nonPersonalizedAds = isMinorProtected || nonPersonalizedAdsOnly;

    if (!AdConfig.isMobileAdsSupported || !_initialized) return;
    try {
      await MobileAds.instance.updateRequestConfiguration(
        RequestConfiguration(
          ageRestrictedTreatment: isMinorProtected
              ? AgeRestrictedTreatment.child
              : AgeRestrictedTreatment.unspecified,
          maxAdContentRating: isMinorProtected
              ? MaxAdContentRating.g
              : MaxAdContentRating.t,
        ),
      );
      // Reload cached ads so new consent/non-personalized flags take effect immediately
      _interstitialAd?.dispose();
      _interstitialAd = null;
      _rewardedAd?.dispose();
      _rewardedAd = null;
      if (_initialized) {
        _loadInterstitial();
        _loadRewarded();
      }
    } catch (e) {
      debugPrint('AdService compliance config warning: $e');
    }
  }

  /// Requests Google UMP consent (GDPR/US States) BEFORE initializing MobileAds SDK.
  Future<void> initialize({
    bool isMinorProtected = false,
    bool nonPersonalizedAdsOnly = false,
  }) async {
    _isMinorProtected = isMinorProtected;
    _nonPersonalizedAds = isMinorProtected || nonPersonalizedAdsOnly;

    if (_initialized) return;
    if (!AdConfig.isMobileAdsSupported) {
      _initialized = true;
      return;
    }

    await _gatherConsent();

    try {
      final canRequest = await ConsentInformation.instance.canRequestAds();
      // In production, strictly refuse to initialize ads unless UMP permits requesting ads
      if (canRequest || AdConfig.useTestAds) {
        await MobileAds.instance.initialize();
        await applyComplianceConfiguration(
          isMinorProtected: _isMinorProtected,
          nonPersonalizedAdsOnly: _nonPersonalizedAds,
        );
        _initialized = true;
        _loadInterstitial();
        _loadRewarded();
      }
    } catch (e) {
      debugPrint('AdService init warning: $e');
    }
  }

  Future<void> _gatherConsent() async {
    final completer = Completer<void>();
    try {
      final params = ConsentRequestParameters(
        tagForUnderAgeOfConsent: _isMinorProtected,
      );
      ConsentInformation.instance.requestConsentInfoUpdate(
        params,
        () async {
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
          } finally {
            if (!completer.isCompleted) completer.complete();
          }
        },
        (FormError error) {
          debugPrint('UMP consent info update error: ${error.message}');
          if (!completer.isCompleted) completer.complete();
        },
      );
    } catch (e) {
      debugPrint('UMP unavailable: $e');
      if (!completer.isCompleted) completer.complete();
    }
    return completer.future.timeout(
      const Duration(seconds: 4),
      onTimeout: () {},
    );
  }

  /// Opens the Google UMP Privacy Options form on Android/iOS (GDPR & US State Privacy).
  Future<bool> showPrivacyOptionsForm() async {
    if (!AdConfig.isMobileAdsSupported) return false;
    final completer = Completer<bool>();
    try {
      ConsentForm.showPrivacyOptionsForm((formError) {
        if (formError != null) {
          debugPrint('UMP privacy options error: ${formError.message}');
        }
        if (!completer.isCompleted) completer.complete(formError == null);
      });
    } catch (e) {
      debugPrint('UMP privacy options unavailable: $e');
      if (!completer.isCompleted) completer.complete(false);
    }
    return completer.future;
  }

  void _loadInterstitial() {
    if (!AdConfig.isMobileAdsSupported) return;
    InterstitialAd.load(
      adUnitId: AdConfig.interstitialAdUnitId,
      request: buildAdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _interstitialAd = ad;
          ad.setImmersiveMode(true);
        },
        onAdFailedToLoad: (error) {
          debugPrint('InterstitialAd failed to load: ${error.message}');
          _interstitialAd = null;
        },
      ),
    );
  }

  void _loadRewarded() {
    if (!AdConfig.isMobileAdsSupported) return;
    RewardedAd.load(
      adUnitId: AdConfig.rewardedAdUnitId,
      request: buildAdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _rewardedAd = ad;
          ad.setImmersiveMode(true);
        },
        onAdFailedToLoad: (error) {
          debugPrint('RewardedAd failed to load: ${error.message}');
          _rewardedAd = null;
        },
      ),
    );
  }

  /// Policy-compliant cooldown-guarded Interstitial between natural shift transitions.
  Future<void> showInterstitialIfEligible() async {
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

    final ad = _interstitialAd;
    if (ad == null) {
      _loadInterstitial();
      return;
    }

    final completer = Completer<void>();
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _interstitialAd = null;
        _loadInterstitial();
        if (!completer.isCompleted) completer.complete();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        ad.dispose();
        _interstitialAd = null;
        _loadInterstitial();
        if (!completer.isCompleted) completer.complete();
      },
    );

    _lastInterstitialShownAt = now;
    await ad.show();
    await completer.future;
  }

  /// Plays an opt-in Rewarded Ad (live AdMob on Android/iOS, safe test preview on Web).
  Future<bool> showRewardedAd(BuildContext context) async {
    if (AdConfig.isMobileAdsSupported && _rewardedAd != null) {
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

      await ad.show(
        onUserEarnedReward: (ad, reward) {
          rewarded = true;
        },
      );
      return completer.future;
    }

    if (AdConfig.isMobileAdsSupported) {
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
