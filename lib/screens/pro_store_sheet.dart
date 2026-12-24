import 'package:material_ui/material_ui.dart';
import '../config/billing_config.dart';
import '../l10n/app_localizations.dart';
import '../services/billing_service.dart';
import '../services/sound_service.dart';
import '../state/game_state.dart';
import '../theme/app_theme.dart';

/// Google Play Billing storefront bottom sheet offering:
/// - NeuroPulse Pro (Yearly / Monthly subscriptions)
/// - Remove Ads Forever (one-time non-consumable)
/// - Instant NP Coin Bundles (+500 / +2,000 NP)
/// - Mandatory Restore Purchases + US FTC / EU / TR 6502 TKHK subscription disclosures.
class ProStoreSheet extends StatefulWidget {
  final GameState gameState;

  const ProStoreSheet({super.key, required this.gameState});

  static Future<void> open(BuildContext context, GameState gameState) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => ProStoreSheet(gameState: gameState),
    );
  }

  @override
  State<ProStoreSheet> createState() => _ProStoreSheetState();
}

class _ProStoreSheetState extends State<ProStoreSheet> {
  final BillingService _billing = BillingService.instance;

  @override
  void initState() {
    super.initState();
    _billing.clearFeedback();
    if (!_billing.isInitialized) {
      _billing.initialize(widget.gameState);
    }
  }

  Future<void> _buy(String productId) async {
    SoundService.instance.playClick();
    await _billing.purchaseProduct(productId);
  }

  Future<void> _restore() async {
    SoundService.instance.playClick();
    await _billing.restorePurchases();
  }

  String? _feedbackText(AppLocalizations l10n) {
    switch (_billing.lastFeedback) {
      case BillingFeedbackType.none:
        return null;
      case BillingFeedbackType.purchasePending:
        return l10n.tr('iap_status_pending');
      case BillingFeedbackType.purchaseSuccess:
        return l10n.tr('iap_status_success');
      case BillingFeedbackType.purchaseRestored:
        return l10n.tr('iap_status_restored');
      case BillingFeedbackType.purchaseCancelled:
        return l10n.tr('iap_status_cancelled');
      case BillingFeedbackType.webPreviewOnly:
        return l10n.tr('iap_status_web_only');
      case BillingFeedbackType.storeUnavailable:
        return l10n.tr('iap_status_unavailable');
      case BillingFeedbackType.purchaseError:
        return l10n.tr('iap_status_error');
    }
  }

  Color _feedbackColor() {
    switch (_billing.lastFeedback) {
      case BillingFeedbackType.purchaseSuccess:
      case BillingFeedbackType.purchaseRestored:
        return AppColors.phosphorGreen;
      case BillingFeedbackType.purchasePending:
      case BillingFeedbackType.webPreviewOnly:
        return AppColors.cyan;
      case BillingFeedbackType.purchaseCancelled:
      case BillingFeedbackType.storeUnavailable:
        return AppColors.amber;
      case BillingFeedbackType.purchaseError:
        return AppColors.coral;
      case BillingFeedbackType.none:
        return AppColors.teal;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge([widget.gameState, _billing]),
      builder: (context, _) {
        final gs = widget.gameState;
        final feedback = _feedbackText(l10n);
        final feedbackColor = _feedbackColor();

        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * 0.90,
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Header
                  Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [AppColors.gold, AppColors.amber],
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.workspace_premium_rounded,
                          color: Color(0xFF0A121F),
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.tr('iap_store_title'),
                              style: const TextStyle(
                                fontSize: 17.5,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            Text(
                              l10n.tr('iap_store_subtitle'),
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        key: const Key('iap_status_pill'),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 9, vertical: 4),
                        decoration: BoxDecoration(
                          color: (gs.isProSubscriber
                                  ? AppColors.gold
                                  : gs.hasRemoveAds
                                      ? AppColors.phosphorGreen
                                      : AppColors.surfaceElevated)
                              .withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: gs.isProSubscriber
                                ? AppColors.gold
                                : gs.hasRemoveAds
                                    ? AppColors.phosphorGreen
                                    : AppColors.border,
                          ),
                        ),
                        child: Text(
                          gs.isProSubscriber
                              ? 'PRO VIP'
                              : gs.hasRemoveAds
                                  ? 'AD-FREE'
                                  : 'FREE',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w900,
                            color: gs.isProSubscriber
                                ? AppColors.gold
                                : gs.hasRemoveAds
                                    ? AppColors.phosphorGreen
                                    : AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Pro Perks Summary Card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(13),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF14273D), Color(0xFF0E1A2B)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: AppColors.gold.withValues(alpha: 0.55),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _PerkRow(text: l10n.tr('iap_perk_adfree')),
                        const SizedBox(height: 6),
                        _PerkRow(text: l10n.tr('iap_perk_hearts')),
                        const SizedBox(height: 6),
                        _PerkRow(text: l10n.tr('iap_perk_vip_rewards')),
                        const SizedBox(height: 6),
                        _PerkRow(text: l10n.tr('iap_perk_xp')),
                      ],
                    ),
                  ),

                  if (gs.isMinorProtected) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.amber.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppColors.amber.withValues(alpha: 0.5),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.family_restroom_rounded,
                              color: AppColors.amber, size: 18),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              l10n.tr('iap_minor_notice'),
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: AppColors.amber,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  if (feedback != null) ...[
                    const SizedBox(height: 10),
                    Container(
                      key: const Key('iap_feedback_banner'),
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 9),
                      decoration: BoxDecoration(
                        color: feedbackColor.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: feedbackColor.withValues(alpha: 0.65),
                        ),
                      ),
                      child: Text(
                        feedback,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: feedbackColor,
                        ),
                      ),
                    ),
                  ],

                  const SizedBox(height: 14),
                  Text(
                    l10n.tr('iap_section_plans'),
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),

                  // 1. NeuroPulse Pro Yearly (Best Value)
                  _IapProductCard(
                    cardKey: const Key('iap_card_pro_yearly'),
                    icon: Icons.workspace_premium_rounded,
                    accent: AppColors.gold,
                    title: l10n.tr('iap_pro_yearly_t'),
                    desc: l10n.tr('iap_pro_yearly_d'),
                    badge: l10n.tr('iap_badge_best_value'),
                    priceLabel:
                        _billing.localizedPriceFor(BillingConfig.proYearlyId),
                    owned: gs.isProSubscriber &&
                        gs.proPlanId == BillingConfig.proYearlyId,
                    ownedLabel: l10n.tr('iap_owned_label'),
                    busy: _billing.isBusy,
                    highlighted: true,
                    onTap: () => _buy(BillingConfig.proYearlyId),
                  ),
                  const SizedBox(height: 9),

                  // 2. NeuroPulse Pro Monthly
                  _IapProductCard(
                    cardKey: const Key('iap_card_pro_monthly'),
                    icon: Icons.bolt_rounded,
                    accent: AppColors.teal,
                    title: l10n.tr('iap_pro_monthly_t'),
                    desc: l10n.tr('iap_pro_monthly_d'),
                    badge: l10n.tr('iap_badge_flexible'),
                    priceLabel:
                        _billing.localizedPriceFor(BillingConfig.proMonthlyId),
                    owned: gs.isProSubscriber &&
                        gs.proPlanId == BillingConfig.proMonthlyId,
                    ownedLabel: l10n.tr('iap_owned_label'),
                    busy: _billing.isBusy,
                    onTap: () => _buy(BillingConfig.proMonthlyId),
                  ),
                  const SizedBox(height: 9),

                  // 3. Remove Ads Forever (One-Time)
                  _IapProductCard(
                    cardKey: const Key('iap_card_remove_ads'),
                    icon: Icons.block_rounded,
                    accent: AppColors.phosphorGreen,
                    title: l10n.tr('iap_remove_ads_t'),
                    desc: l10n.tr('iap_remove_ads_d'),
                    badge: l10n.tr('iap_badge_onetime'),
                    priceLabel: _billing
                        .localizedPriceFor(BillingConfig.removeAdsForeverId),
                    owned: gs.hasRemoveAds,
                    ownedLabel: l10n.tr('iap_owned_label'),
                    busy: _billing.isBusy,
                    onTap: () => _buy(BillingConfig.removeAdsForeverId),
                  ),

                  const SizedBox(height: 16),
                  Text(
                    l10n.tr('iap_section_coins'),
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),

                  Row(
                    children: [
                      Expanded(
                        child: _CoinBundleCard(
                          cardKey: const Key('iap_card_coins_500'),
                          title: l10n.tr('iap_coins_500_t'),
                          desc: l10n.tr('iap_coins_500_d'),
                          priceLabel: _billing
                              .localizedPriceFor(BillingConfig.coinsPack500Id),
                          busy: _billing.isBusy,
                          onTap: () => _buy(BillingConfig.coinsPack500Id),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _CoinBundleCard(
                          cardKey: const Key('iap_card_coins_2000'),
                          title: l10n.tr('iap_coins_2000_t'),
                          desc: l10n.tr('iap_coins_2000_d'),
                          badge: l10n.tr('iap_badge_bonus'),
                          priceLabel: _billing
                              .localizedPriceFor(BillingConfig.coinsPack2000Id),
                          busy: _billing.isBusy,
                          onTap: () => _buy(BillingConfig.coinsPack2000Id),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Mandatory Restore Purchases button (Google Play Billing requirement)
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      key: const Key('iap_restore_btn'),
                      onPressed: _billing.isBusy ? null : _restore,
                      icon: const Icon(Icons.restore_rounded, size: 18),
                      label: Text(l10n.tr('iap_restore_btn')),
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Legal subscription & auto-renewal disclosure (US FTC / EU / TR 6502 TKHK)
                  Text(
                    l10n.tr('iap_legal_disclosure'),
                    style: const TextStyle(
                      fontSize: 10.5,
                      color: AppColors.textMuted,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _PerkRow extends StatelessWidget {
  final String text;

  const _PerkRow({required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.check_circle_rounded,
            color: AppColors.phosphorGreen, size: 16),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 12.2,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
              height: 1.25,
            ),
          ),
        ),
      ],
    );
  }
}

class _IapProductCard extends StatelessWidget {
  final Key cardKey;
  final IconData icon;
  final Color accent;
  final String title;
  final String desc;
  final String? badge;
  final String priceLabel;
  final bool owned;
  final String ownedLabel;
  final bool busy;
  final bool highlighted;
  final VoidCallback onTap;

  const _IapProductCard({
    required this.cardKey,
    required this.icon,
    required this.accent,
    required this.title,
    required this.desc,
    this.badge,
    required this.priceLabel,
    required this.owned,
    required this.ownedLabel,
    required this.busy,
    this.highlighted = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      key: cardKey,
      onTap: (owned || busy) ? null : onTap,
      borderRadius: BorderRadius.circular(15),
      child: Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: highlighted
              ? accent.withValues(alpha: 0.10)
              : AppColors.surfaceElevated,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(
            color: owned
                ? AppColors.phosphorGreen
                : highlighted
                    ? accent
                    : AppColors.border,
            width: highlighted ? 1.5 : 1.0,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: accent, size: 21),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (badge != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: accent.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            badge!,
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w900,
                              color: accent,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    desc,
                    style: const TextStyle(
                      fontSize: 11.3,
                      color: AppColors.textSecondary,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: owned
                    ? AppColors.phosphorGreen.withValues(alpha: 0.18)
                    : accent,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                owned ? ownedLabel : priceLabel,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w900,
                  color: owned
                      ? AppColors.phosphorGreen
                      : const Color(0xFF0A121F),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CoinBundleCard extends StatelessWidget {
  final Key cardKey;
  final String title;
  final String desc;
  final String? badge;
  final String priceLabel;
  final bool busy;
  final VoidCallback onTap;

  const _CoinBundleCard({
    required this.cardKey,
    required this.title,
    required this.desc,
    this.badge,
    required this.priceLabel,
    required this.busy,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      key: cardKey,
      onTap: busy ? null : onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.surfaceElevated,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.gold.withValues(alpha: 0.45)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.monetization_on_rounded,
                    color: AppColors.gold, size: 18),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: AppColors.gold,
                    ),
                  ),
                ),
              ],
            ),
            if (badge != null) ...[
              const SizedBox(height: 4),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                decoration: BoxDecoration(
                  color: AppColors.phosphorGreen.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  badge!,
                  style: const TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.phosphorGreen,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 4),
            Text(
              desc,
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: Container(
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.gold,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  priceLabel,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF0A121F),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
