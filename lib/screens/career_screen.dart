import 'dart:math';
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
    _BadgeDef('badge_ionm', 'badge_ionm_t', 'badge_ionm_d',
        Icons.waves_rounded, AppColors.gold),
    _BadgeDef('badge_or_guardian', 'badge_or_guardian_t', 'badge_or_guardian_d',
        Icons.monitor_heart_rounded, AppColors.coral),
    _BadgeDef('badge_case_master', 'badge_case_master_t', 'badge_case_master_d',
        Icons.local_hospital_rounded, AppColors.gold),
    _BadgeDef('badge_srs_master', 'badge_srs_master_t', 'badge_srs_master_d',
        Icons.style_rounded, AppColors.cyan),
    _BadgeDef('badge_academy', 'badge_academy_t', 'badge_academy_d',
        Icons.school_rounded, AppColors.teal),
    _BadgeDef('badge_board_certified', 'badge_board_certified_t',
        'badge_board_certified_d', Icons.assignment_turned_in_rounded,
        AppColors.gold),
    _BadgeDef('badge_artifact_hunter', 'badge_artifact_hunter_t',
        'badge_artifact_hunter_d', Icons.cleaning_services_rounded,
        AppColors.phosphorGreen),
    _BadgeDef('badge_qeeg_analyst', 'badge_qeeg_analyst_t',
        'badge_qeeg_analyst_d', Icons.blur_circular_rounded, AppColors.cyan),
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

        // Metrics Grid (fixed mainAxisExtent prevents overflow at 360px + 1.25× text scale)
        GridView(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            mainAxisExtent: 108,
          ),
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

        // Module Mastery Summary + 4-Axis Clinical Competency Radar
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
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.tr('home_mastery'),
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.teal.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      l10n.tr('career_radar_badge'),
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.teal,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              _CompetencyRadarChart(
                key: const Key('competency_radar_chart'),
                tenTwentyPct: gameState.masteryFor(GameModuleId.tenTwenty),
                eegPct: gameState.masteryFor(GameModuleId.eegLab),
                emgPct: gameState.masteryFor(GameModuleId.emgNcs),
                psgPct: gameState.masteryFor(GameModuleId.psgSafety),
                epIonmPct: gameState.masteryFor(GameModuleId.epIonm),
                tenTwentyLabel: l10n.tr('mod_ten_twenty_short'),
                eegLabel: l10n.tr('mod_eeg_short'),
                emgLabel: l10n.tr('mod_emg_short'),
                psgLabel: l10n.tr('mod_psg_short'),
                epIonmLabel: l10n.tr('mod_ep_short'),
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
              _MasteryBar(
                label: l10n.tr('mod_ep_short'),
                pct: gameState.masteryFor(GameModuleId.epIonm),
                color: AppColors.gold,
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        // 12-Week Study Consistency Heatmap (Anki Review Heatmap / GitHub Style)
        _StudyActivityHeatmapCard(
          key: const Key('study_activity_heatmap'),
          gameState: gameState,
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

/// 5-Axis Clinical ENP Competency Radar Chart (10-20, EEG, EMG/NCS, PSG, EP/IONM).
class _CompetencyRadarChart extends StatelessWidget {
  final int tenTwentyPct;
  final int eegPct;
  final int emgPct;
  final int psgPct;
  final int epIonmPct;
  final String tenTwentyLabel;
  final String eegLabel;
  final String emgLabel;
  final String psgLabel;
  final String epIonmLabel;

  const _CompetencyRadarChart({
    super.key,
    required this.tenTwentyPct,
    required this.eegPct,
    required this.emgPct,
    required this.psgPct,
    required this.epIonmPct,
    required this.tenTwentyLabel,
    required this.eegLabel,
    required this.emgLabel,
    required this.psgLabel,
    required this.epIonmLabel,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 214,
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFF060D18),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: CustomPaint(
        painter: _CompetencyRadarPainter(
          values: [
            tenTwentyPct.clamp(0, 100) / 100.0,
            eegPct.clamp(0, 100) / 100.0,
            emgPct.clamp(0, 100) / 100.0,
            psgPct.clamp(0, 100) / 100.0,
            epIonmPct.clamp(0, 100) / 100.0,
          ],
          pcts: [tenTwentyPct, eegPct, emgPct, psgPct, epIonmPct],
          labels: [
            tenTwentyLabel,
            eegLabel,
            emgLabel,
            psgLabel,
            epIonmLabel,
          ],
          colors: const [
            AppColors.teal,
            AppColors.phosphorGreen,
            AppColors.cyan,
            AppColors.amber,
            AppColors.gold,
          ],
          textDirection: Directionality.of(context),
        ),
      ),
    );
  }
}

class _CompetencyRadarPainter extends CustomPainter {
  final List<double> values;
  final List<int> pcts;
  final List<String> labels;
  final List<Color> colors;
  final TextDirection textDirection;

  const _CompetencyRadarPainter({
    required this.values,
    required this.pcts,
    required this.labels,
    required this.colors,
    required this.textDirection,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2 + 4);
    final radius = (size.height * 0.30).clamp(44.0, 66.0);
    final n = values.length;

    // 5 regular pentagon unit vectors starting straight up (-pi/2)
    final dirs = List<Offset>.generate(n, (i) {
      final angle = -pi / 2 + (2 * pi * i / n);
      return Offset(cos(angle), sin(angle));
    });

    // Concentric pentagon reference grids at 25%, 50%, 75%, 100%
    final gridPaint = Paint()
      ..color = AppColors.border.withValues(alpha: 0.72)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9;
    for (final ring in const [0.25, 0.50, 0.75, 1.0]) {
      final r = radius * ring;
      final path = Path();
      for (int i = 0; i < n; i++) {
        final pt = Offset(center.dx + dirs[i].dx * r, center.dy + dirs[i].dy * r);
        if (i == 0) {
          path.moveTo(pt.dx, pt.dy);
        } else {
          path.lineTo(pt.dx, pt.dy);
        }
      }
      path.close();
      canvas.drawPath(path, gridPaint);
    }

    // Radial axes from center to each vertex
    final axisPaint = Paint()
      ..color = AppColors.border.withValues(alpha: 0.85)
      ..strokeWidth = 1.0;
    for (int i = 0; i < n; i++) {
      canvas.drawLine(
        center,
        Offset(center.dx + dirs[i].dx * radius, center.dy + dirs[i].dy * radius),
        axisPaint,
      );
    }

    // Subtle 50% / 100% scale ticks along upper-right
    _drawText(
      canvas,
      '50%',
      Offset(center.dx + radius * 0.26, center.dy - radius * 0.24),
      AppColors.textMuted.withValues(alpha: 0.65),
      7.5,
      bold: false,
    );
    _drawText(
      canvas,
      '100%',
      Offset(center.dx + radius * 0.54, center.dy - radius * 0.48),
      AppColors.textMuted.withValues(alpha: 0.65),
      7.5,
      bold: false,
    );

    // Build 5-axis clinical competency polygon
    final points = <Offset>[];
    for (int i = 0; i < n; i++) {
      final norm = (0.08 + values[i] * 0.92).clamp(0.08, 1.0);
      points.add(Offset(
        center.dx + dirs[i].dx * radius * norm,
        center.dy + dirs[i].dy * radius * norm,
      ));
    }

    final polyPath = Path();
    for (int i = 0; i < n; i++) {
      if (i == 0) {
        polyPath.moveTo(points[i].dx, points[i].dy);
      } else {
        polyPath.lineTo(points[i].dx, points[i].dy);
      }
    }
    polyPath.close();

    // Radial phosphor fill
    canvas.drawPath(
      polyPath,
      Paint()
        ..shader = RadialGradient(
          colors: [
            AppColors.teal.withValues(alpha: 0.36),
            AppColors.cyan.withValues(alpha: 0.14),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: radius))
        ..style = PaintingStyle.fill,
    );

    // Phosphor glow perimeter + crisp stroke
    canvas.drawPath(
      polyPath,
      Paint()
        ..color = AppColors.teal.withValues(alpha: 0.34)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5.0
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4.0),
    );
    canvas.drawPath(
      polyPath,
      Paint()
        ..color = AppColors.teal
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.9,
    );

    // Vertex dots + axis labels around pentagon perimeter
    for (int i = 0; i < n; i++) {
      canvas.drawCircle(
        points[i],
        5.5,
        Paint()
          ..color = colors[i].withValues(alpha: 0.28)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
      );
      canvas.drawCircle(points[i], 3.4, Paint()..color = colors[i]);

      final labelDist = i == 0 ? radius + 18 : radius + 28;
      final extraX = dirs[i].dx.abs() > 0.5 ? dirs[i].dx * 16 : 0.0;
      final labelOffset = Offset(
        center.dx + dirs[i].dx * labelDist + extraX,
        center.dy + dirs[i].dy * labelDist,
      );
      _drawText(
        canvas,
        '${labels[i]}\n${pcts[i]}%',
        labelOffset,
        colors[i],
        9.2,
        bold: true,
        maxWidth: 82,
        localized: true,
      );
    }
  }

  void _drawText(
    Canvas canvas,
    String text,
    Offset center,
    Color color,
    double fontSize, {
    required bool bold,
    double maxWidth = 90,
    bool localized = false,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: fontSize,
          fontFamily: 'monospace',
          fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
          height: 1.15,
        ),
      ),
      textDirection: localized ? textDirection : TextDirection.ltr,
      textAlign: TextAlign.center,
    )..layout(maxWidth: maxWidth);
    tp.paint(
      canvas,
      Offset(center.dx - tp.width / 2, center.dy - tp.height / 2),
    );
  }

  @override
  bool shouldRepaint(covariant _CompetencyRadarPainter oldDelegate) {
    if (oldDelegate.textDirection != textDirection ||
        oldDelegate.values.length != values.length) {
      return true;
    }
    for (int i = 0; i < values.length; i++) {
      if (oldDelegate.values[i] != values[i] ||
          oldDelegate.labels[i] != labels[i]) {
        return true;
      }
    }
    return false;
  }
}

/// 12-Week (84-Day) Clinical Study Consistency Heatmap inspired by Anki Review
/// Heatmap & GitHub contributions graph.
class _StudyActivityHeatmapCard extends StatelessWidget {
  final GameState gameState;

  const _StudyActivityHeatmapCard({super.key, required this.gameState});

  Color _cellColor(int count) {
    if (count <= 0) return const Color(0xFF0E1B2B);
    if (count <= 2) return AppColors.teal.withValues(alpha: 0.35);
    if (count <= 5) return AppColors.teal.withValues(alpha: 0.65);
    if (count <= 9) return AppColors.phosphorGreen.withValues(alpha: 0.8);
    return AppColors.phosphorGreen;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final today = DateTime.now();
    final activeDays = gameState.totalActiveDays(days: 84, now: today);
    final totalCount = gameState.totalActivities(days: 84, now: today);

    // 12 columns (weeks) x 7 rows (days) ending at today (DST-safe calendar arithmetic)
    const weeks = 12;
    const daysPerWeek = 7;
    const totalDays = weeks * daysPerWeek;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.calendar_view_month_rounded,
                  size: 18, color: AppColors.phosphorGreen),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.tr('heatmap_title'),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.phosphorGreen.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  l10n.tr('heatmap_summary', {
                    'days': '$activeDays',
                    'total': '$totalCount',
                  }),
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.phosphorGreen,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (_, constraints) {
              const gap = 4.0;
              final cellSize =
                  ((constraints.maxWidth - (weeks - 1) * gap) / weeks)
                      .clamp(10.0, 22.0);
              return Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(weeks, (w) {
                  return Column(
                    children: List.generate(daysPerWeek, (d) {
                      final dayIndex = w * daysPerWeek + d;
                      final daysAgo = (totalDays - 1) - dayIndex;
                      final date =
                          DateTime(today.year, today.month, today.day - daysAgo);
                      final count = gameState.activityCountForDate(date);
                      final isToday = daysAgo == 0;
                      return Container(
                        width: cellSize,
                        height: cellSize,
                        margin: EdgeInsets.only(
                            bottom: d == daysPerWeek - 1 ? 0 : gap),
                        decoration: BoxDecoration(
                          color: _cellColor(count),
                          borderRadius: BorderRadius.circular(3.5),
                          border: isToday
                              ? Border.all(
                                  color: AppColors.cyan,
                                  width: 1.2,
                                )
                              : Border.all(
                                  color: Colors.white.withValues(alpha: 0.05),
                                  width: 0.6,
                                ),
                        ),
                      );
                    }),
                  );
                }),
              );
            },
          ),
          const SizedBox(height: 10),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 6,
            children: [
              Text(
                l10n.tr('heatmap_srs_stat', {
                  'reviews': '${gameState.srsTotalReviews}',
                  'mastered': '${gameState.srsMasteredCount}',
                }),
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    l10n.tr('heatmap_less'),
                    style: const TextStyle(
                        fontSize: 10, color: AppColors.textSecondary),
                  ),
                  const SizedBox(width: 4),
                  for (final lvl in [0, 1, 4, 7, 12])
                    Container(
                      width: 10,
                      height: 10,
                      margin: const EdgeInsets.symmetric(horizontal: 1.5),
                      decoration: BoxDecoration(
                        color: _cellColor(lvl),
                        borderRadius: BorderRadius.circular(2.5),
                      ),
                    ),
                  const SizedBox(width: 4),
                  Text(
                    l10n.tr('heatmap_more'),
                    style: const TextStyle(
                        fontSize: 10, color: AppColors.textSecondary),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

