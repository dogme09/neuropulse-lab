import 'package:material_ui/material_ui.dart';
import '../l10n/app_localizations.dart';
import '../services/ad_service.dart';
import '../services/sound_service.dart';
import '../state/game_state.dart';
import '../theme/app_theme.dart';

/// 7-Day Escalating Clinical Login Reward Calendar modal sheet with opt-in 2x
/// Rewarded Ad double claim and Day 7 Mega Clinical Supply Chest.
class DailyLoginSheet extends StatefulWidget {
  final GameState gameState;

  const DailyLoginSheet({super.key, required this.gameState});

  @override
  State<DailyLoginSheet> createState() => _DailyLoginSheetState();
}

class _DailyLoginSheetState extends State<DailyLoginSheet> {
  bool _busy = false;

  Future<void> _claim({required bool doubled}) async {
    if (_busy || !widget.gameState.canClaimDailyLoginReward) return;
    setState(() => _busy = true);
    try {
      if (doubled && !widget.gameState.isAdFree) {
        final watched = await AdService.instance.showRewardedAd(context);
        if (!watched || !mounted) return;
      }
      final ok = await widget.gameState.claimDailyLoginReward(doubled: doubled);
      if (ok && mounted) {
        SoundService.instance.playVictory();
        final l10n = AppLocalizations.of(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.tr('login_cal_claimed_toast'))),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      } else {
        _busy = false;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return ListenableBuilder(
      listenable: widget.gameState,
      builder: (context, _) {
        final claimedCount = widget.gameState.claimedLoginDaysCount;
        final nextIdx = widget.gameState.nextLoginRewardDayIndex;
        final canClaim = widget.gameState.canClaimDailyLoginReward;
        final todayReward = GameState.dailyLoginRewards[nextIdx];

        return Container(
          decoration: const BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            border: Border(
              top: BorderSide(color: AppColors.gold, width: 1.5),
            ),
          ),
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 22),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 42,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.border,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.gold.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: AppColors.gold.withValues(alpha: 0.55),
                          ),
                        ),
                        child: const Icon(
                          Icons.calendar_month_rounded,
                          color: AppColors.gold,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.tr('login_cal_title'),
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              l10n.tr('login_cal_subtitle'),
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.teal.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '$claimedCount/7',
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                            color: AppColors.teal,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // 7-day grid (Days 1-6 in 3x2 + Day 7 Mega Chest full-width banner)
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: 6,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      mainAxisSpacing: 8,
                      crossAxisSpacing: 8,
                      childAspectRatio: 1.08,
                    ),
                    itemBuilder: (context, idx) {
                      final r = GameState.dailyLoginRewards[idx];
                      final isClaimed = idx < claimedCount;
                      final isToday = canClaim && idx == nextIdx;
                      final borderColor = isClaimed
                          ? AppColors.phosphorGreen
                          : isToday
                              ? AppColors.gold
                              : AppColors.border;

                      return Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: isToday
                              ? AppColors.gold.withValues(alpha: 0.13)
                              : isClaimed
                                  ? AppColors.phosphorGreen
                                      .withValues(alpha: 0.09)
                                  : AppColors.bg,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: borderColor,
                            width: isToday ? 1.8 : 1,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              l10n.tr('login_cal_day', {'n': '${idx + 1}'}),
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: isClaimed
                                    ? AppColors.phosphorGreen
                                    : isToday
                                        ? AppColors.gold
                                        : AppColors.textMuted,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Icon(
                              isClaimed
                                  ? Icons.check_circle_rounded
                                  : r.xpBoost > 0
                                      ? Icons.bolt_rounded
                                      : r.streakFreeze > 0
                                          ? Icons.ac_unit_rounded
                                          : r.fiftyFifty > 0
                                              ? Icons.filter_2_rounded
                                              : Icons.monetization_on_rounded,
                              size: 20,
                              color: isClaimed
                                  ? AppColors.phosphorGreen
                                  : isToday
                                      ? AppColors.gold
                                      : AppColors.cyan,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '+${r.coins} NP',
                              style: const TextStyle(
                                fontFamily: 'monospace',
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            Text(
                              '+${r.xp} XP',
                              style: const TextStyle(
                                fontFamily: 'monospace',
                                fontSize: 10,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 8),

                  // Day 7 Mega Chest Banner
                  Builder(
                    builder: (context) {
                      final r7 = GameState.dailyLoginRewards[6];
                      final isClaimed7 = claimedCount >= 7;
                      final isToday7 = canClaim && nextIdx == 6;
                      return Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              AppColors.gold.withValues(alpha: 0.22),
                              AppColors.teal.withValues(alpha: 0.14),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isClaimed7
                                ? AppColors.phosphorGreen
                                : isToday7
                                    ? AppColors.gold
                                    : AppColors.gold.withValues(alpha: 0.55),
                            width: isToday7 ? 1.8 : 1.1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              isClaimed7
                                  ? Icons.check_circle_rounded
                                  : Icons.workspace_premium_rounded,
                              color: isClaimed7
                                  ? AppColors.phosphorGreen
                                  : AppColors.gold,
                              size: 28,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${l10n.tr('login_cal_day', {'n': '7'})} • ${l10n.tr('login_cal_mega')}',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.gold,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '+${r7.coins} NP • +${r7.xp} XP • 50:50 ×2 • Freeze • 2× XP',
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 16),

                  if (canClaim) ...[
                    ElevatedButton.icon(
                      key: const Key('login_cal_claim_btn'),
                      onPressed: _busy ? null : () => _claim(doubled: false),
                      icon: const Icon(Icons.card_giftcard_rounded, size: 18),
                      label: Text(
                        l10n.tr('login_cal_claim', {
                          'coins': '${todayReward.coins}',
                          'xp': '${todayReward.xp}',
                        }),
                      ),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      key: const Key('login_cal_claim_2x_btn'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.gold,
                        side: const BorderSide(color: AppColors.gold),
                      ),
                      onPressed: _busy ? null : () => _claim(doubled: true),
                      icon: Icon(
                        widget.gameState.isAdFree
                            ? Icons.workspace_premium_rounded
                            : Icons.play_circle_filled_rounded,
                        size: 18,
                      ),
                      label: Text(
                        l10n.tr('login_cal_claim_2x', {
                          'coins': '${todayReward.coins * 2}',
                          'xp': '${todayReward.xp * 2}',
                        }),
                      ),
                    ),
                  ] else
                    Container(
                      padding: const EdgeInsets.symmetric(
                        vertical: 12,
                        horizontal: 14,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.phosphorGreen.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: AppColors.phosphorGreen.withValues(alpha: 0.5),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.verified_rounded,
                            color: AppColors.phosphorGreen,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            l10n.tr('login_cal_claimed_today'),
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                              color: AppColors.phosphorGreen,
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
