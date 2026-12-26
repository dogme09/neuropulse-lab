import 'package:material_ui/material_ui.dart';
import '../l10n/app_localizations.dart';
import '../services/ad_service.dart';
import '../services/sound_service.dart';
import '../state/game_state.dart';
import '../theme/app_theme.dart';
import 'pro_store_sheet.dart';

/// Duolingo-inspired Lab Supply Shop modal where technicians spend earned
/// NP Coins on Streak Freezes, 2× XP Shift Boosters, 50:50 Lifeline Kits,
/// and Heart Refills — or open an optional Rewarded Ad Coin Chest (+50 Coins).
class LabShopSheet extends StatefulWidget {
  final GameState gameState;

  const LabShopSheet({super.key, required this.gameState});

  static Future<void> open(BuildContext context, GameState gameState) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => LabShopSheet(gameState: gameState),
    );
  }

  @override
  State<LabShopSheet> createState() => _LabShopSheetState();
}

class _LabShopSheetState extends State<LabShopSheet> {
  bool _busyAd = false;
  bool _busyPurchase = false;
  String? _inlineFeedback;

  Future<void> _buyItem(
    Future<bool> Function() action,
    String successToast,
  ) async {
    if (_busyPurchase) return;
    setState(() => _busyPurchase = true);
    try {
      final ok = await action();
      if (ok && mounted) {
        SoundService.instance.playCoin();
        setState(() => _inlineFeedback = successToast);
      }
    } finally {
      if (mounted) {
        setState(() => _busyPurchase = false);
      } else {
        _busyPurchase = false;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final gameState = widget.gameState;
    final l10n = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: gameState,
      builder: (context, _) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header + Live Coin Balance
                  Row(
                    children: [
                      const Icon(Icons.storefront_rounded,
                          color: AppColors.gold, size: 22),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          l10n.tr('shop_title'),
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.gold.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                              color: AppColors.gold.withValues(alpha: 0.55)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.monetization_on_rounded,
                                color: AppColors.gold, size: 15),
                            const SizedBox(width: 4),
                            Text(
                              '${gameState.clinicalCoins}',
                              style: const TextStyle(
                                fontFamily: 'monospace',
                                fontWeight: FontWeight.w900,
                                fontSize: 13,
                                color: AppColors.gold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    l10n.tr('shop_subtitle'),
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  if (_inlineFeedback != null) ...[
                    const SizedBox(height: 10),
                    Container(
                      key: const Key('shop_inline_feedback'),
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: AppColors.phosphorGreen.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: AppColors.phosphorGreen.withValues(alpha: 0.55),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.check_circle_rounded,
                              size: 16, color: AppColors.phosphorGreen),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _inlineFeedback!,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AppColors.phosphorGreen,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),

                  // Remove Ads / NeuroPulse Pro & Coin Packs Storefront Banner
                  InkWell(
                    key: const Key('shop_open_pro_btn'),
                    onTap: () => ProStoreSheet.open(context, gameState),
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 13, vertical: 11),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF2B2310), Color(0xFF1A1E2E)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: AppColors.gold.withValues(alpha: 0.75),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.workspace_premium_rounded,
                              color: AppColors.gold, size: 22),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  gameState.isProSubscriber
                                      ? l10n.tr('iap_pro_active_banner')
                                      : l10n.tr('iap_shop_banner_title'),
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w900,
                                    color: AppColors.gold,
                                  ),
                                ),
                                Text(
                                  l10n.tr('iap_shop_banner_desc'),
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(Icons.chevron_right_rounded,
                              color: AppColors.gold, size: 20),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // 1. Streak Freeze Shield (Duolingo signature)
                  _ShopItemCard(
                    icon: Icons.ac_unit_rounded,
                    color: AppColors.cyan,
                    title: l10n.tr('shop_freeze_t'),
                    desc: l10n.tr('shop_freeze_d'),
                    ownedLabel:
                        '${gameState.streakFreezes}/${GameState.maxStreakFreezes}',
                    cost: GameState.costStreakFreeze,
                    canAfford: !_busyPurchase &&
                        gameState.clinicalCoins >= GameState.costStreakFreeze &&
                        gameState.streakFreezes < GameState.maxStreakFreezes,
                    onBuy: () => _buyItem(
                      gameState.buyStreakFreeze,
                      l10n.tr('shop_bought_toast'),
                    ),
                  ),
                  const SizedBox(height: 10),

                  // 2. 2× XP Shift Booster
                  _ShopItemCard(
                    icon: Icons.rocket_launch_rounded,
                    color: AppColors.phosphorGreen,
                    title: l10n.tr('shop_xpboost_t'),
                    desc: l10n.tr('shop_xpboost_d'),
                    ownedLabel: '${gameState.xpBoostShiftsLeft}x',
                    cost: GameState.costXpBooster,
                    canAfford: !_busyPurchase &&
                        gameState.clinicalCoins >= GameState.costXpBooster &&
                        gameState.xpBoostShiftsLeft < 5,
                    onBuy: () => _buyItem(
                      gameState.buyXpBooster,
                      l10n.tr('shop_bought_toast'),
                    ),
                  ),
                  const SizedBox(height: 10),

                  // 3. 50:50 Clinical Filter Lifeline Pack (3x)
                  _ShopItemCard(
                    icon: Icons.filter_2_rounded,
                    color: AppColors.amber,
                    title: l10n.tr('shop_5050_t'),
                    desc: l10n.tr('shop_5050_d'),
                    ownedLabel: '${gameState.fiftyFiftyCount}x',
                    cost: GameState.costFiftyFiftyPack,
                    canAfford: !_busyPurchase &&
                        gameState.clinicalCoins >=
                            GameState.costFiftyFiftyPack &&
                        gameState.fiftyFiftyCount < 99,
                    onBuy: () => _buyItem(
                      gameState.buyFiftyFiftyPack,
                      l10n.tr('shop_bought_toast'),
                    ),
                  ),
                  const SizedBox(height: 10),

                  // 4. Full Stamina Heart Refill with Coins (disabled with ∞ for Pro VIPs)
                  _ShopItemCard(
                    icon: Icons.favorite_rounded,
                    color: gameState.hasUnlimitedHearts
                        ? AppColors.gold
                        : AppColors.coral,
                    title: l10n.tr('shop_hearts_t'),
                    desc: l10n.tr('shop_hearts_d'),
                    ownedLabel: gameState.hasUnlimitedHearts
                        ? '∞'
                        : '${gameState.hearts}/${GameState.maxHearts}',
                    cost: GameState.costHeartRefill,
                    canAfford: !_busyPurchase &&
                        !gameState.hasUnlimitedHearts &&
                        gameState.clinicalCoins >= GameState.costHeartRefill &&
                        gameState.hearts < GameState.maxHearts,
                    onBuy: () => _buyItem(
                      gameState.buyHeartRefillWithCoins,
                      l10n.tr('shop_bought_toast'),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Policy-Safe Opt-In Daily Ad Milestone Track (0/3 -> 3/3 Mega Clinical Chest)
                  Container(
                    key: const Key('shop_ad_milestone_card'),
                    padding: const EdgeInsets.all(13),
                    decoration: BoxDecoration(
                      color: AppColors.gold.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: AppColors.gold.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.card_giftcard_rounded,
                                size: 18, color: AppColors.gold),
                            const SizedBox(width: 7),
                            Expanded(
                              child: Text(
                                l10n.tr('shop_ad_track_title'),
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppColors.gold.withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                '${gameState.dailyAdMilestoneCount}/${GameState.adMilestoneTarget}',
                                style: const TextStyle(
                                  fontFamily: 'monospace',
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w900,
                                  color: AppColors.gold,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          l10n.tr('shop_ad_track_desc'),
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: gameState.dailyAdMilestoneCount /
                                GameState.adMilestoneTarget,
                            minHeight: 7,
                            backgroundColor: AppColors.bg,
                            valueColor: const AlwaysStoppedAnimation<Color>(
                                AppColors.gold),
                          ),
                        ),
                        const SizedBox(height: 10),
                        if (gameState.dailyMegaChestClaimed)
                          Container(
                            key: const Key('shop_mega_done_badge'),
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 10),
                            decoration: BoxDecoration(
                              color: AppColors.phosphorGreen
                                  .withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: AppColors.phosphorGreen
                                    .withValues(alpha: 0.55),
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.verified_rounded,
                                    color: AppColors.phosphorGreen, size: 18),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    l10n.tr('shop_mega_done_today'),
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.phosphorGreen,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          )
                        else if (gameState.canClaimDailyMegaChest)
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              key: const Key('shop_claim_mega_btn'),
                              onPressed: _busyAd
                                  ? null
                                  : () async {
                                      setState(() => _busyAd = true);
                                      try {
                                        final ok = await gameState
                                            .claimDailyMegaChest();
                                        if (ok && mounted) {
                                          SoundService.instance.playVictory();
                                          setState(() => _inlineFeedback = l10n
                                              .tr('shop_mega_claimed_toast'));
                                        }
                                      } finally {
                                        if (mounted) {
                                          setState(() => _busyAd = false);
                                        } else {
                                          _busyAd = false;
                                        }
                                      }
                                    },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.phosphorGreen,
                                foregroundColor: Colors.black,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 11),
                              ),
                              icon: const Icon(Icons.celebration_rounded,
                                  size: 18),
                              label: Text(l10n.tr('shop_mega_claim_btn')),
                            ),
                          )
                        else
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              key: const Key('shop_ad_coins_btn'),
                              onPressed: _busyAd
                                  ? null
                                  : () async {
                                      setState(() => _busyAd = true);
                                      try {
                                        final earned = await AdService.instance
                                            .showRewardedAd(context);
                                        if (earned) {
                                          final granted = await gameState
                                              .grantCoinChestFromAd();
                                          if (granted && mounted) {
                                            SoundService.instance.playCoin();
                                            setState(() => _inlineFeedback =
                                                l10n.tr('shop_ad_coins_toast'));
                                          }
                                        }
                                      } finally {
                                        if (mounted) {
                                          setState(() => _busyAd = false);
                                        } else {
                                          _busyAd = false;
                                        }
                                      }
                                    },
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.gold,
                                side: const BorderSide(color: AppColors.gold),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 11),
                              ),
                              icon: Icon(
                                gameState.isProSubscriber
                                    ? Icons.workspace_premium_rounded
                                    : Icons.play_circle_fill,
                                size: 18,
                              ),
                              label: Text(l10n.tr('shop_ad_coins_btn')),
                            ),
                          ),
                      ],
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

class _ShopItemCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String desc;
  final String ownedLabel;
  final int cost;
  final bool canAfford;
  final VoidCallback onBuy;

  const _ShopItemCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.desc,
    required this.ownedLabel,
    required this.cost,
    required this.canAfford,
    required this.onBuy,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.38)),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        title,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 1.5),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        ownedLabel,
                        style: TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: color,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  desc,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.textSecondary,
                    height: 1.32,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          ElevatedButton(
            onPressed: canAfford ? onBuy : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.gold,
              foregroundColor: Colors.black,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              minimumSize: Size.zero,
              textStyle: const TextStyle(
                fontFamily: 'monospace',
                fontSize: 12,
                fontWeight: FontWeight.w900,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.monetization_on_rounded, size: 13),
                const SizedBox(width: 3),
                Text('$cost'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
