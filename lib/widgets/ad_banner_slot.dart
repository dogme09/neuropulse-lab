import 'package:material_ui/material_ui.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import '../config/ad_config.dart';
import '../l10n/app_localizations.dart';
import '../services/ad_service.dart';
import '../theme/app_theme.dart';

/// Non-intrusive bottom banner slot displaying live Google AdMob on Android/iOS
/// and a clean AdMob test placeholder on Web/Desktop previews.
class AdBannerSlot extends StatefulWidget {
  const AdBannerSlot({super.key});

  @override
  State<AdBannerSlot> createState() => _AdBannerSlotState();
}

class _AdBannerSlotState extends State<AdBannerSlot> {
  BannerAd? _bannerAd;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _loadBanner();
  }

  void _loadBanner() {
    if (!AdConfig.isMobileAdsSupported || !AdService.instance.isInitialized) {
      return;
    }
    final ad = BannerAd(
      adUnitId: AdConfig.bannerAdUnitId,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          if (mounted) {
            setState(() => _loaded = true);
          }
        },
        onAdFailedToLoad: (ad, error) {
          ad.dispose();
          debugPrint('BannerAd failed: ${error.message}');
        },
      ),
    );
    _bannerAd = ad;
    ad.load().catchError((Object e) {
      debugPrint('BannerAd load skipped: $e');
    });
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (AdConfig.isMobileAdsSupported && _loaded && _bannerAd != null) {
      return Container(
        color: AppColors.bg,
        alignment: Alignment.center,
        width: _bannerAd!.size.width.toDouble(),
        height: _bannerAd!.size.height.toDouble(),
        child: AdWidget(ad: _bannerAd!),
      );
    }

    // Subtle test-mode preview bar (for web/desktop QA & when offline)
    if (!AdConfig.useTestAds) {
      return const SizedBox.shrink();
    }

    final l10n = AppLocalizations.of(context);
    return Container(
      height: 50,
      width: double.infinity,
      decoration: const BoxDecoration(
        color: Color(0xFF0E1726),
        border: Border(top: BorderSide(color: AppColors.border, width: 0.8)),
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
