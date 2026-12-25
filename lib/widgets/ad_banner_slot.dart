import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:material_ui/material_ui.dart';
import '../config/ad_config.dart';
import '../l10n/app_localizations.dart';
import '../services/ad_service.dart';
import '../theme/app_theme.dart';

/// Policy-compliant Anchored Adaptive Banner slot with safe visual separation
/// from interactive controls (maximizes legitimate viewability & eCPM with zero
/// accidental-click policy risk).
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

  @override
  void initState() {
    super.initState();
    AdService.instance.adFreeNotifier.addListener(_onAdFreeChanged);
  }

  void _onAdFreeChanged() {
    if (AdService.instance.isAdFree) {
      _disposeBanner();
    } else if (mounted && !_loadStarted && AdService.instance.isInitialized) {
      _loadStarted = true;
      _loadAdaptiveBanner();
    }
  }

  void _disposeBanner() {
    _bannerAd?.dispose();
    _bannerAd = null;
    _adSize = null;
    _loaded = false;
    _loadStarted = false;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loadStarted &&
        !AdService.instance.isAdFree &&
        AdService.instance.isInitialized) {
      _loadStarted = true;
      _loadAdaptiveBanner();
    }
  }

  Future<void> _loadAdaptiveBanner() async {
    if (AdService.instance.isAdFree ||
        !AdConfig.isMobileAdsSupported ||
        !AdService.instance.isInitialized) {
      _loadStarted = false;
      return;
    }
    try {
      final width = MediaQuery.sizeOf(context).width.truncate();
      final adaptiveSize =
          await AdSize.getLargeAnchoredAdaptiveBannerAdSize(
        width > 0 ? width : 320,
      );
      if (!mounted || AdService.instance.isAdFree) {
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
            if (mounted && !AdService.instance.isAdFree) {
              setState(() {
                _adSize = size;
                _loaded = true;
              });
            } else {
              ad.dispose();
            }
          },
          onAdFailedToLoad: (ad, error) {
            if (_bannerAd == ad) _bannerAd = null;
            ad.dispose();
            debugPrint('Adaptive BannerAd failed: ${error.message}');
          },
        ),
      );
      _bannerAd = ad;
      await ad.load();
    } catch (e) {
      _loadStarted = false;
      debugPrint('Adaptive BannerAd load skipped: $e');
    }
  }

  @override
  void dispose() {
    AdService.instance.adFreeNotifier.removeListener(_onAdFreeChanged);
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
