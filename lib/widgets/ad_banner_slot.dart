import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:material_ui/material_ui.dart';
import '../config/ad_config.dart';
import '../l10n/app_localizations.dart';
import '../services/ad_service.dart';
import '../theme/app_theme.dart';

/// Policy-compliant Anchored Adaptive Banner slot with safe visual separation
/// from interactive controls. Automatically disposes native BannerAds when:
/// - user unlocks Ad-Free / Pro VIP,
/// - user changes UMP / Non-Personalized Ads compliance settings,
/// - route is covered by a pushed screen (`!TickerMode.of(context)` — prevents
///   invisible background ad refreshes).
class AdBannerSlot extends StatefulWidget {
  const AdBannerSlot({super.key});

  @override
  State<AdBannerSlot> createState() => _AdBannerSlotState();
}

class _AdBannerSlotState extends State<AdBannerSlot> {
  BannerAd? _bannerAd;
  AdSize? _adSize;
  bool _loaded = false;
  bool _loadStarted = false;
  bool _routeActive = true;
  int _observedConfigVersion = -1;

  @override
  void initState() {
    super.initState();
    _observedConfigVersion = AdService.instance.adConfigVersion.value;
    AdService.instance.adFreeNotifier.addListener(_onAdPolicyChanged);
    AdService.instance.adConfigVersion.addListener(_onAdPolicyChanged);
  }

  void _onAdPolicyChanged() {
    final currentVersion = AdService.instance.adConfigVersion.value;
    if (AdService.instance.isAdFree || !AdService.instance.isInitialized) {
      _observedConfigVersion = currentVersion;
      _disposeBanner(notify: true);
      return;
    }
    if (currentVersion != _observedConfigVersion) {
      _observedConfigVersion = currentVersion;
      _disposeBanner(notify: true);
      if (mounted && _routeActive) {
        _loadStarted = true;
        _loadAdaptiveBanner();
      }
    }
  }

  void _disposeBanner({bool notify = false}) {
    final hadState = _bannerAd != null || _loaded || _adSize != null;
    _bannerAd?.dispose();
    _bannerAd = null;
    _adSize = null;
    _loaded = false;
    _loadStarted = false;
    if (notify && hadState && mounted) {
      setState(() {});
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final isActive = TickerMode.valuesOf(context).enabled;
    _routeActive = isActive;

    if (!isActive || AdService.instance.isAdFree) {
      // Immediately dispose offstage/covered banners so zero hidden ads refresh
      _disposeBanner();
      return;
    }

    if (!_loadStarted && AdService.instance.isInitialized) {
      _observedConfigVersion = AdService.instance.adConfigVersion.value;
      _loadStarted = true;
      _loadAdaptiveBanner();
    }
  }

  Future<void> _loadAdaptiveBanner() async {
    if (AdService.instance.isAdFree ||
        !_routeActive ||
        !AdConfig.isMobileAdsSupported ||
        !AdService.instance.isInitialized) {
      _loadStarted = false;
      return;
    }
    final expectedVersion = AdService.instance.adConfigVersion.value;
    try {
      final width = MediaQuery.sizeOf(context).width.truncate();
      final adaptiveSize =
          await AdSize.getLargeAnchoredAdaptiveBannerAdSize(
        width > 0 ? width : 320,
      );
      if (!mounted ||
          !_routeActive ||
          AdService.instance.isAdFree ||
          AdService.instance.adConfigVersion.value != expectedVersion) {
        _loadStarted = false;
        return;
      }
      final size = adaptiveSize ?? AdSize.banner;
      final ad = BannerAd(
        adUnitId: AdConfig.bannerAdUnitId,
        size: size,
        request: AdService.instance.buildAdRequest(),
        listener: BannerAdListener(
          onAdLoaded: (ad) {
            if (mounted &&
                _routeActive &&
                !AdService.instance.isAdFree &&
                _bannerAd == ad &&
                AdService.instance.adConfigVersion.value == expectedVersion) {
              setState(() {
                _adSize = size;
                _loaded = true;
              });
            } else {
              ad.dispose();
            }
          },
          onAdFailedToLoad: (ad, error) {
            if (_bannerAd == ad) {
              _bannerAd = null;
              _loaded = false;
              _loadStarted = false;
            }
            ad.dispose();
            debugPrint('Adaptive BannerAd failed: ${error.message}');
          },
        ),
      );
      _bannerAd?.dispose();
      _bannerAd = ad;
      await ad.load();
    } catch (e) {
      _loadStarted = false;
      debugPrint('Adaptive BannerAd load skipped: $e');
    }
  }

  @override
  void dispose() {
    AdService.instance.adFreeNotifier.removeListener(_onAdPolicyChanged);
    AdService.instance.adConfigVersion.removeListener(_onAdPolicyChanged);
    _disposeBanner();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: AdService.instance.adFreeNotifier,
      builder: (context, isAdFree, _) {
        if (isAdFree) {
          return const SizedBox.shrink();
        }
        return _buildBannerContent(context);
      },
    );
  }

  Widget _buildBannerContent(BuildContext context) {
    if (AdConfig.isMobileAdsSupported &&
        _loaded &&
        _bannerAd != null &&
        _adSize != null) {
      return Container(
        decoration: const BoxDecoration(
          color: Color(0xFF0A121F),
          border: Border(
            top: BorderSide(color: AppColors.border, width: 1.0),
            bottom: BorderSide(color: AppColors.border, width: 1.0),
          ),
        ),
        padding: const EdgeInsets.symmetric(vertical: 4),
        alignment: Alignment.center,
        width: double.infinity,
        child: SizedBox(
          width: _adSize!.width.toDouble(),
          height: _adSize!.height.toDouble(),
          child: AdWidget(ad: _bannerAd!),
        ),
      );
    }

    if (!AdConfig.useTestAds) {
      return const SizedBox.shrink();
    }

    final l10n = AppLocalizations.of(context);
    return Container(
      height: 54,
      width: double.infinity,
      decoration: const BoxDecoration(
        color: Color(0xFF0E1726),
        border: Border(
          top: BorderSide(color: AppColors.border, width: 1.0),
          bottom: BorderSide(color: AppColors.border, width: 0.8),
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
            decoration: BoxDecoration(
              color: AppColors.amber.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: AppColors.amber.withValues(alpha: 0.5)),
            ),
            child: const Text(
              'AD',
              style: TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w800,
                color: AppColors.amber,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              l10n.tr('ad_banner_preview'),
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11.5,
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
