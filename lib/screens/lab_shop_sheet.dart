import 'package:material_ui/material_ui.dart';
import '../l10n/app_localizations.dart';
import '../services/ad_service.dart';
import '../services/sound_service.dart';
import '../state/game_state.dart';
import '../theme/app_theme.dart';

/// Duolingo-inspired Lab Supply Shop modal where technicians spend earned
/// NP Coins on Streak Freezes, 2× XP Shift Boosters, 50:50 Lifeline Kits,
/// and Heart Refills — or open an optional Rewarded Ad Coin Chest (+50 Coins).
class LabShopSheet extends StatelessWidget {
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
  Widget build(BuildContext context) {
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
                  const SizedBox(height: 14),

                  // 1. Streak Freeze Shield (Duolingo signature)
                  _ShopItemCard(
                    icon: Icons.ac_unit_rounded,
                    color: AppColors.cyan,
                    title: l10n.tr('shop_freeze_t'),
                    desc: l10n.tr('shop_freeze_d'),
                    ownedLabel:
                        '${gameState.streakFreezes}/${GameState.maxStreakFreezes}',
                    cost: GameState.costStreakFreeze,
                    canAfford: gameState.clinicalCoins >=
                            GameState.costStreakFreeze &&
                        gameState.streakFreezes < GameState.maxStreakFreezes,
                    onBuy: () async {
                      final ok = await gameState.buyStreakFreeze();
                      if (ok && context.mounted) {
                        SoundService.instance.playCoin();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(l10n.tr('shop_bought_toast'))),
                        );
                      }
                    },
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
                    canAfford:
                        gameState.clinicalCoins >= GameState.costXpBooster &&
                            gameState.xpBoostShiftsLeft < 5,
                    onBuy: () async {
                      final ok = await gameState.buyXpBooster();
                      if (ok && context.mounted) {
                        SoundService.instance.playCoin();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(l10n.tr('shop_bought_toast'))),
                        );
                      }
                    },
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
                    canAfford:
                        gameState.clinicalCoins >= GameState.costFiftyFiftyPack &&
                            gameState.fiftyFiftyCount < 99,
                    onBuy: () async {
                      final ok = await gameState.buyFiftyFiftyPack();
                      if (ok && context.mounted) {
                        SoundService.instance.playCoin();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(l10n.tr('shop_bought_toast'))),
                        );
                      }
                    },
                  ),
                  const SizedBox(height: 10),

                  // 4. Full Stamina Heart Refill with Coins
                  _ShopItemCard(
                    icon: Icons.favorite_rounded,
                    color: AppColors.coral,
                    title: l10n.tr('shop_hearts_t'),
                    desc: l10n.tr('shop_hearts_d'),
                    ownedLabel: '${gameState.hearts}/${GameState.maxHearts}',
                    cost: GameState.costHeartRefill,
                    canAfford:
                        gameState.clinicalCoins >= GameState.costHeartRefill &&
                            gameState.hearts < GameState.maxHearts,
                    onBuy: () async {
                      final ok = await gameState.buyHeartRefillWithCoins();
                      if (ok && context.mounted) {
                        SoundService.instance.playCoin();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(l10n.tr('shop_bought_toast'))),
                        );
                      }
                    },
                  ),
                  const SizedBox(height: 12),

                  // Optional Policy-Safe Rewarded Ad Coin Chest (+50 NP Coins)
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final earned =
                            await AdService.instance.showRewardedAd(context);
                        if (earned) {
                          await gameState.grantCoinChestFromAd();
                          SoundService.instance.playCoin();
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(l10n.tr('shop_ad_coins_toast')),
                              ),
                            );
                          }
                        }
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.gold,
                        side: const BorderSide(color: AppColors.gold),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      icon: const Icon(Icons.play_circle_fill, size: 18),
                      label: Text(l10n.tr('shop_ad_coins_btn')),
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
