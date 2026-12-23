import 'package:material_ui/material_ui.dart';
import '../l10n/app_localizations.dart';
import '../models/clinical_models.dart';
import '../services/firebase_cloud_service.dart';
import '../state/game_state.dart';
import '../theme/app_theme.dart';
import 'leaderboard_screen.dart';

class CareerScreen extends StatelessWidget {
  final GameState gameState;

  const CareerScreen({super.key, required this.gameState});

  static const List<_BadgeDef> _badges = [
    _BadgeDef('badge_first_shift', 'badge_first_shift_t', 'badge_first_shift_d',
        Icons.medical_services_outlined, AppColors.teal),
    _BadgeDef('badge_perfect', 'badge_perfect_t', 'badge_perfect_d',
        Icons.workspace_premium_outlined, AppColors.gold),
    _BadgeDef('badge_1020', 'badge_1020_t', 'badge_1020_d', Icons.hub_outlined,
        AppColors.cyan),
    _BadgeDef('badge_eeg', 'badge_eeg_t', 'badge_eeg_d',
        Icons.show_chart_rounded, AppColors.phosphorGreen),
    _BadgeDef('badge_emg', 'badge_emg_t', 'badge_emg_d', Icons.bolt_rounded,
        AppColors.amber),
    _BadgeDef('badge_psg', 'badge_psg_t', 'badge_psg_d', Icons.bedtime_outlined,
        AppColors.coral),
    _BadgeDef('badge_blitz', 'badge_blitz_t', 'badge_blitz_d',
        Icons.timer_outlined, AppColors.amber),
    _BadgeDef('badge_ncs_pro', 'badge_ncs_pro_t', 'badge_ncs_pro_d',
        Icons.calculate_outlined, AppColors.cyan),
    _BadgeDef('badge_psg_scorer', 'badge_psg_scorer_t', 'badge_psg_scorer_d',
        Icons.nights_stay_outlined, AppColors.phosphorGreen),
    _BadgeDef('badge_error_crusher', 'badge_error_crusher_t',
        'badge_error_crusher_d', Icons.auto_fix_high_rounded, AppColors.coral),
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final nextXp = gameState.xpToNextRank;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        Text(
          l10n.tr('profile_title'),
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 14),

        // Firebase Cloud Sync & Global Leaderboard Card
        _CloudAccountCard(gameState: gameState),
        const SizedBox(height: 14),

        // Rank Progress Card
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.teal.withValues(alpha: 0.45)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: AppColors.teal.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(Icons.military_tech_rounded,
                        color: AppColors.teal, size: 28),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.tr(gameState.rankTitleKey),
                          style: const TextStyle(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          nextXp != null
                              ? l10n.tr('rank_next_xp', {'xp': '$nextXp'})
                              : l10n.tr('rank_max'),
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: gameState.rankProgress,
                  minHeight: 8,
                  backgroundColor: AppColors.bg,
                  valueColor:
                      const AlwaysStoppedAnimation<Color>(AppColors.teal),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Metrics Grid
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.75,
          children: [
            _MetricCard(
              label: l10n.tr('profile_total_xp'),
              value: '${gameState.totalXp}',
              color: AppColors.teal,
            ),
            _MetricCard(
              label: l10n.tr('profile_accuracy'),
              value: '${gameState.overallAccuracy.round()}%',
              color: AppColors.phosphorGreen,
            ),
            _MetricCard(
              label: l10n.tr('profile_cases_solved'),
              value: '${gameState.casesSolved}',
              color: AppColors.cyan,
            ),
            _MetricCard(
              label: l10n.tr('profile_shifts_done'),
              value: '${gameState.shiftsCompleted}',
              color: AppColors.amber,
            ),
          ],
        ),
        const SizedBox(height: 18),

        // Module Mastery Summary
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.tr('home_mastery'),
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              _MasteryBar(
                label: l10n.tr('mod_ten_twenty_short'),
                pct: gameState.masteryFor(GameModuleId.tenTwenty),
                color: AppColors.teal,
              ),
              _MasteryBar(
                label: l10n.tr('mod_eeg_short'),
                pct: gameState.masteryFor(GameModuleId.eegLab),
                color: AppColors.phosphorGreen,
              ),
              _MasteryBar(
                label: l10n.tr('mod_emg_short'),
                pct: gameState.masteryFor(GameModuleId.emgNcs),
                color: AppColors.cyan,
              ),
              _MasteryBar(
                label: l10n.tr('mod_psg_short'),
                pct: gameState.masteryFor(GameModuleId.psgSafety),
                color: AppColors.amber,
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        Text(
          l10n.tr('profile_badges_title'),
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 10),
        ..._badges.map((b) {
          final unlocked = gameState.unlockedBadges.contains(b.id);
          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: unlocked ? b.color.withValues(alpha: 0.65) : AppColors.border,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: unlocked
                        ? b.color.withValues(alpha: 0.16)
                        : AppColors.bg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    b.icon,
                    color: unlocked ? b.color : AppColors.textMuted,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.tr(b.titleKey),
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                          color: unlocked
                              ? AppColors.textPrimary
                              : AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        l10n.tr(b.descKey),
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  unlocked ? Icons.check_circle : Icons.lock_outline,
                  color: unlocked ? b.color : AppColors.textMuted,
                  size: 20,
                ),
              ],
            ),
          );
        }),
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _MetricCard({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            value,
            style: TextStyle(
              fontFamily: 'monospace',
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _MasteryBar extends StatelessWidget {
  final String label;
  final int pct;
  final Color color;

  const _MasteryBar({
    required this.label,
    required this.pct,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              Text(
                '$pct%',
                style: TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: pct / 100.0,
              minHeight: 6,
              backgroundColor: AppColors.bg,
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
        ],
      ),
    );
  }
}

class _BadgeDef {
  final String id;
  final String titleKey;
  final String descKey;
  final IconData icon;
  final Color color;

  const _BadgeDef(this.id, this.titleKey, this.descKey, this.icon, this.color);
}

class _CloudAccountCard extends StatelessWidget {
  final GameState gameState;

  const _CloudAccountCard({required this.gameState});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cloud = FirebaseCloudService.instance;

    return ListenableBuilder(
      listenable: cloud,
      builder: (context, _) {
        final signedIn = cloud.isSignedIn;
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surfaceElevated,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: signedIn
                  ? AppColors.phosphorGreen.withValues(alpha: 0.55)
                  : AppColors.cyan.withValues(alpha: 0.45),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: (signedIn ? AppColors.phosphorGreen : AppColors.cyan)
                          .withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      signedIn
                          ? Icons.cloud_done_rounded
                          : Icons.cloud_sync_outlined,
                      color: signedIn ? AppColors.phosphorGreen : AppColors.cyan,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          signedIn
                              ? cloud.technicianDisplayName
                              : l10n.tr('cloud_card_title'),
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          signedIn
                              ? l10n.tr('cloud_card_synced_desc')
                              : l10n.tr('cloud_card_signedout_desc'),
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (!signedIn)
                    ElevatedButton.icon(
                      onPressed: cloud.isBusy
                          ? null
                          : () async {
                              final ok = await cloud.signInWithGoogle(gameState);
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    ok
                                        ? l10n.tr('cloud_signin_success')
                                        : l10n.tr('cloud_signin_failed'),
                                  ),
                                ),
                              );
                            },
                      icon: cloud.isBusy
                          ? const SizedBox(
                              width: 15,
                              height: 15,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.login_rounded, size: 17),
                      label: Text(l10n.tr('cloud_signin_btn')),
                    )
                  else ...[
                    OutlinedButton.icon(
                      onPressed: cloud.isBusy
                          ? null
                          : () async {
                              final ok =
                                  await cloud.syncProgressToCloud(gameState);
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    ok
                                        ? l10n.tr('cloud_sync_success')
                                        : l10n.tr('cloud_sync_failed'),
                                  ),
                                ),
                              );
                            },
                      icon: const Icon(Icons.sync_rounded,
                          size: 16, color: AppColors.phosphorGreen),
                      label: Text(l10n.tr('cloud_sync_now')),
                    ),
                    OutlinedButton.icon(
                      onPressed: cloud.isBusy
                          ? null
                          : () async {
                              await cloud.signOut();
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(l10n.tr('cloud_signout_done')),
                                ),
                              );
                            },
                      icon: const Icon(Icons.logout_rounded,
                          size: 16, color: AppColors.textSecondary),
                      label: Text(l10n.tr('cloud_signout_btn')),
                    ),
                  ],
                  OutlinedButton.icon(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) =>
                              LeaderboardScreen(gameState: gameState),
                        ),
                      );
                    },
                    icon: const Icon(Icons.emoji_events_outlined,
                        size: 16, color: AppColors.gold),
                    label: Text(l10n.tr('leaderboard_open_btn')),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
