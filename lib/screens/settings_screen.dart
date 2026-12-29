import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../config/ad_config.dart';
import '../l10n/app_localizations.dart';
import '../services/ad_service.dart';
import '../services/billing_service.dart';
import '../services/firebase_cloud_service.dart';
import '../services/sound_service.dart';
import '../state/game_state.dart';
import '../theme/app_theme.dart';
import 'legal_compliance_screen.dart';
import 'pro_store_sheet.dart';

class SettingsScreen extends StatefulWidget {
  final GameState gameState;

  const SettingsScreen({super.key, required this.gameState});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _cloudBusy = false;
  bool _busyRestore = false;
  bool _busyConsent = false;

  GameState get gameState => widget.gameState;

  Future<void> _handleCloudAction(AppLocalizations l10n) async {
    if (_cloudBusy) return;
    setState(() => _cloudBusy = true);
    try {
      final cloud = FirebaseCloudService.instance;
      if (cloud.isSignedIn) {
        final ok = await cloud.syncProgressToCloud(gameState);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                ok ? l10n.tr('settings_sync_done') : l10n.tr('cloud_sync_failed'),
              ),
            ),
          );
        }
      } else {
        final ok = await cloud.signInWithGoogle(gameState);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                ok
                    ? l10n.tr('cloud_signin_success')
                    : l10n.tr('cloud_signin_failed'),
              ),
            ),
          );
        }
      }
    } finally {
      if (mounted) {
        setState(() => _cloudBusy = false);
      } else {
        _cloudBusy = false;
      }
    }
  }

  Future<void> _copyProgressReport(AppLocalizations l10n) async {
    final rank = l10n.tr(gameState.rankTitleKey);
    final league = l10n.tr(gameState.leagueTitleKey);
    final acc = gameState.overallAccuracy.toStringAsFixed(1);
    final summary = [
      'NeuroPulse Lab — ${l10n.tr('developed_by')}',
      '${l10n.tr('profile_title')}: $rank ($league)',
      '${l10n.tr('profile_total_xp')}: ${gameState.totalXp} XP | ${l10n.tr('profile_accuracy')}: $acc%',
      '${l10n.tr('profile_cases_solved')}: ${gameState.casesSolved} | ${l10n.tr('profile_shifts_done')}: ${gameState.shiftsCompleted}',
      '${l10n.tr('daily_streak_days', {'days': '${gameState.dailyStreak}'})} | FSRS Mastered: ${gameState.srsMasteredCount} | Badges: ${gameState.unlockedBadges.length}',
      l10n.tr('settings_version'),
    ].join('\n');
    await Clipboard.setData(ClipboardData(text: summary));
    SoundService.instance.playClick();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.tr('settings_copy_report_toast'))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cloud = FirebaseCloudService.instance;
    final todayDone = gameState.todayActivityCount;
    final goal = gameState.dailyCaseGoal;
    final goalPct = (todayDone / goal).clamp(0.0, 1.0);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        Text(
          l10n.tr('settings_title'),
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 14),

        // 1. Technician Account, Active Plan & Cloud Sync Card (reacts live to FirebaseCloudService)
        ListenableBuilder(
          listenable: cloud,
          builder: (context, _) {
            return Container(
              key: const Key('settings_profile_card'),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF102438), Color(0xFF0E1828)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: gameState.isProSubscriber
                      ? AppColors.gold.withValues(alpha: 0.65)
                      : AppColors.teal.withValues(alpha: 0.45),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: AppColors.teal.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          cloud.isSignedIn
                              ? Icons.cloud_done_rounded
                              : Icons.badge_rounded,
                          color: AppColors.teal,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.tr('settings_profile_section'),
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${l10n.tr(gameState.rankTitleKey)} • ${gameState.totalXp} XP',
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: AppColors.cyan,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: (gameState.isProSubscriber
                                  ? AppColors.gold
                                  : gameState.hasRemoveAds
                                      ? AppColors.phosphorGreen
                                      : AppColors.surface)
                              .withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: gameState.isProSubscriber
                                ? AppColors.gold
                                : gameState.hasRemoveAds
                                    ? AppColors.phosphorGreen
                                    : AppColors.border,
                          ),
                        ),
                        child: Text(
                          gameState.isProSubscriber
                              ? 'PRO VIP'
                              : gameState.hasRemoveAds
                                  ? 'AD-FREE'
                                  : 'FREE',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            color: gameState.isProSubscriber
                                ? AppColors.gold
                                : gameState.hasRemoveAds
                                    ? AppColors.phosphorGreen
                                    : AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    cloud.isSignedIn
                        ? l10n.tr('settings_cloud_connected', {
                            'name': cloud.technicianDisplayName,
                          })
                        : l10n.tr('settings_cloud_guest'),
                    style: const TextStyle(
                      fontSize: 11.8,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.bg.withValues(alpha: 0.65),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.person_pin_outlined,
                          color: AppColors.cyan,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.tr('settings_nickname_label'),
                                style: const TextStyle(
                                  fontSize: 10.5,
                                  color: AppColors.textMuted,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                gameState.hasCustomNickname
                                    ? gameState.customNickname
                                    : cloud.technicianDisplayName,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        TextButton(
                          key: const Key('settings_nickname_btn'),
                          onPressed: () async {
                            final ctrl = TextEditingController(
                              text: gameState.customNickname,
                            );
                            final saved = await showDialog<String>(
                              context: context,
                              builder: (ctx) => AlertDialog(
                                backgroundColor: AppColors.surface,
                                title: Text(l10n.tr('settings_nickname_label')),
                                content: TextField(
                                  key: const Key('settings_nickname_input'),
                                  controller: ctrl,
                                  maxLength: 24,
                                  autofocus: true,
                                  decoration: InputDecoration(
                                    hintText:
                                        l10n.tr('settings_nickname_hint'),
                                  ),
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () =>
                                        Navigator.of(ctx).pop(null),
                                    child: Text(l10n.tr('settings_cancel')),
                                  ),
                                  ElevatedButton(
                                    key: const Key('settings_nickname_save'),
                                    onPressed: () =>
                                        Navigator.of(ctx).pop(ctrl.text),
                                    child: Text(l10n.tr('settings_confirm')),
                                  ),
                                ],
                              ),
                            );
                            ctrl.dispose();
                            if (saved != null) {
                              await gameState.setCustomNickname(saved);
                            }
                          },
                          child: Text(l10n.tr('settings_nickname_edit')),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: (_cloudBusy || cloud.isBusy)
                          ? null
                          : () => _handleCloudAction(l10n),
                      icon: Icon(
                        cloud.isSignedIn
                            ? Icons.sync_rounded
                            : Icons.login_rounded,
                        size: 17,
                      ),
                      label: Text(
                        cloud.isSignedIn
                            ? l10n.tr('settings_sync_now')
                            : l10n.tr('cloud_signin_btn'),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 12),

        // 2. Language & Region Card (6 Global Languages + RTL + Match Device)
        Container(
          key: const Key('settings_language_card'),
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
                  const Icon(Icons.translate_rounded,
                      color: AppColors.teal, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l10n.tr('settings_language'),
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.teal.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      l10n.tr('settings_lang_count', {
                        'count': '${SupportedLanguage.all.length}',
                      }),
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.teal,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                l10n.tr('settings_language_desc'),
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 12),
              LayoutBuilder(
                builder: (context, constraints) {
                  final tileWidth = (constraints.maxWidth - 10) / 2;
                  return Wrap(
                    spacing: 10,
                    runSpacing: 9,
                    children: SupportedLanguage.all.map((lang) {
                      final active = gameState.languageCode == lang.code;
                      return SizedBox(
                        width: tileWidth,
                        child: InkWell(
                          key: Key('settings_lang_${lang.code}'),
                          onTap: () {
                            SoundService.instance.playClick();
                            gameState.setLanguage(lang.code);
                          },
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 9),
                            decoration: BoxDecoration(
                              color: active
                                  ? AppColors.teal.withValues(alpha: 0.18)
                                  : AppColors.bg,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color:
                                    active ? AppColors.teal : AppColors.border,
                                width: active ? 1.5 : 1.0,
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 28,
                                  height: 24,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: (active
                                            ? AppColors.teal
                                            : AppColors.surfaceElevated)
                                        .withValues(alpha: active ? 0.25 : 1.0),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    lang.flagLabel,
                                    style: TextStyle(
                                      fontFamily: 'monospace',
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w900,
                                      color: active
                                          ? AppColors.teal
                                          : AppColors.textSecondary,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        lang.nativeName,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w800,
                                          color: active
                                              ? AppColors.teal
                                              : AppColors.textPrimary,
                                        ),
                                      ),
                                      Text(
                                        lang.isRtl
                                            ? '${lang.englishName} • RTL'
                                            : lang.englishName,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 10,
                                          color: AppColors.textMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (active)
                                  const Icon(Icons.check_circle_rounded,
                                      size: 16, color: AppColors.teal),
                              ],
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  );
                },
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  key: const Key('settings_auto_lang_btn'),
                  onPressed: () async {
                    final deviceLocale =
                        WidgetsBinding.instance.platformDispatcher.locale;
                    final matched = await gameState
                        .matchSystemLanguage(deviceLocale.languageCode);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            l10n.tr('settings_lang_auto_toast', {
                              'lang': matched.nativeName,
                            }),
                          ),
                        ),
                      );
                    }
                  },
                  icon: const Icon(Icons.language_rounded, size: 17),
                  label: Text(l10n.tr('settings_lang_auto')),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // 3. Audio & Haptic Feedback Card (with Master Volume Slider & Test Sound)
        Material(
          key: const Key('settings_audio_card'),
          color: AppColors.surface,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
                child: Row(
                  children: [
                    const Icon(Icons.graphic_eq_rounded,
                        color: AppColors.phosphorGreen, size: 19),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l10n.tr('settings_audio_section'),
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SwitchListTile(
                key: const Key('settings_sound_switch'),
                value: gameState.soundEnabled,
                onChanged: gameState.setSoundEnabled,
                activeThumbColor: AppColors.phosphorGreen,
                title: Text(
                  l10n.tr('settings_sound'),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  l10n.tr('settings_sound_desc'),
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              if (gameState.soundEnabled)
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 12, 8),
                  child: Row(
                    children: [
                      const Icon(Icons.volume_up_rounded,
                          size: 18, color: AppColors.textSecondary),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.tr('settings_volume_label', {
                                'pct': '${(gameState.soundVolume * 100).round()}',
                              }),
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            Slider(
                              key: const Key('settings_volume_slider'),
                              value: gameState.soundVolume,
                              min: 0.2,
                              max: 1.0,
                              divisions: 8,
                              activeColor: AppColors.phosphorGreen,
                              onChanged: (v) => gameState.setSoundVolume(v),
                            ),
                          ],
                        ),
                      ),
                      TextButton.icon(
                        key: const Key('settings_test_sound_btn'),
                        onPressed: () => SoundService.instance.playCorrect(),
                        icon: const Icon(Icons.play_arrow_rounded, size: 17),
                        label: Text(l10n.tr('settings_test_sound')),
                      ),
                    ],
                  ),
                ),
              const Divider(height: 1),
              SwitchListTile(
                value: gameState.hapticsEnabled,
                onChanged: gameState.setHapticsEnabled,
                activeThumbColor: AppColors.teal,
                title: Text(
                  l10n.tr('settings_haptics'),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  l10n.tr('settings_haptics_desc'),
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // 4. Clinical Display, Text Scale, High-Contrast Grid & Daily Study Goal
        Material(
          key: const Key('settings_display_card'),
          color: AppColors.surface,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                child: Row(
                  children: [
                    const Icon(Icons.tune_rounded,
                        color: AppColors.cyan, size: 19),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l10n.tr('settings_display_section'),
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              // Adaptive Cortex Studio — 3-Theme Clinical Switcher
              Padding(
                key: const Key('settings_theme_selector'),
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            l10n.tr('settings_theme_title'),
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.gold.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: AppColors.gold.withValues(alpha: 0.5),
                            ),
                          ),
                          child: Text(
                            l10n.tr('settings_theme_award'),
                            style: const TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.gold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: NeuroThemeMode.values.map((mode) {
                        final swatch = NeuroPalette.forMode(mode);
                        final selected = gameState.themeMode == mode;
                        final labelKey = switch (mode) {
                          NeuroThemeMode.icuDark => 'theme_icu_dark',
                          NeuroThemeMode.daylightClinic => 'theme_daylight',
                          NeuroThemeMode.nightWatchAmber => 'theme_night_amber',
                        };
                        return Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(
                              right: mode == NeuroThemeMode.values.last ? 0 : 6,
                            ),
                            child: InkWell(
                              key: Key('theme_chip_${mode.storageKey}'),
                              borderRadius: BorderRadius.circular(12),
                              onTap: () => gameState.setThemeMode(mode),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 9,
                                ),
                                decoration: BoxDecoration(
                                  color: swatch.bg,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: selected
                                        ? swatch.primary
                                        : swatch.border,
                                    width: selected ? 2.0 : 1.0,
                                  ),
                                ),
                                child: Column(
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Container(
                                          width: 10,
                                          height: 10,
                                          decoration: BoxDecoration(
                                            color: swatch.primary,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                        const SizedBox(width: 4),
                                        Container(
                                          width: 10,
                                          height: 10,
                                          decoration: BoxDecoration(
                                            color: swatch.accent,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      l10n.tr(labelKey),
                                      textAlign: TextAlign.center,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w800,
                                        color: swatch.textPrimary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              // Daily Clinical Goal Selector + Live Progress Bar
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 2, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          l10n.tr('settings_daily_goal'),
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          l10n.tr('settings_daily_goal_progress', {
                            'done': '$todayDone',
                            'goal': '$goal',
                          }),
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.teal,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: goalPct,
                        minHeight: 6,
                        backgroundColor: AppColors.bg,
                        valueColor: const AlwaysStoppedAnimation<Color>(
                            AppColors.teal),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [5, 10, 20].map((target) {
                        final selected = gameState.dailyCaseGoal == target;
                        return ChoiceChip(
                          key: Key('settings_goal_$target'),
                          label: Text(
                            l10n.tr('settings_goal_chip', {'n': '$target'}),
                          ),
                          selected: selected,
                          selectedColor: AppColors.teal.withValues(alpha: 0.28),
                          backgroundColor: AppColors.bg,
                          checkmarkColor: Colors.white,
                          labelStyle: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: selected
                                ? Colors.white
                                : AppColors.textPrimary,
                          ),
                          side: BorderSide(
                            color: selected ? AppColors.teal : AppColors.border,
                          ),
                          onSelected: (_) {
                            SoundService.instance.playClick();
                            gameState.setDailyCaseGoal(target);
                          },
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              // Clinical Text Readability Scale
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.tr('settings_text_size'),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        (1.0, 'settings_text_normal', 'settings_scale_100'),
                        (1.15, 'settings_text_large', 'settings_scale_115'),
                        (1.25, 'settings_text_xl', 'settings_scale_125'),
                      ].map((entry) {
                        final (scale, labelKey, keyName) = entry;
                        final selected =
                            (gameState.textScale - scale).abs() < 0.01;
                        return ChoiceChip(
                          key: Key(keyName),
                          label: Text(
                            '${l10n.tr(labelKey)} (${(scale * 100).round()}%)',
                          ),
                          selected: selected,
                          selectedColor: AppColors.cyan.withValues(alpha: 0.26),
                          backgroundColor: AppColors.bg,
                          checkmarkColor: Colors.white,
                          labelStyle: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: selected
                                ? Colors.white
                                : AppColors.textPrimary,
                          ),
                          side: BorderSide(
                            color: selected ? AppColors.cyan : AppColors.border,
                          ),
                          onSelected: (_) {
                            SoundService.instance.playClick();
                            gameState.setTextScale(scale);
                          },
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              SwitchListTile(
                key: const Key('settings_high_contrast_switch'),
                value: gameState.highContrastGrid,
                onChanged: gameState.setHighContrastGrid,
                activeThumbColor: AppColors.cyan,
                title: Text(
                  l10n.tr('settings_high_contrast'),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  l10n.tr('settings_high_contrast_desc'),
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              const Divider(height: 1),
              SwitchListTile(
                value: gameState.hide1020Labels,
                onChanged: gameState.setHide1020Labels,
                activeThumbColor: AppColors.amber,
                title: Text(
                  l10n.tr('settings_pro_labels'),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  l10n.tr('settings_pro_labels_desc'),
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // 5. AdMob, Pro Purchases & Legal Compliance Card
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
                  const Icon(Icons.monetization_on_outlined,
                      color: AppColors.amber, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l10n.tr('settings_admob_section'),
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Text(
                    '${l10n.tr('settings_admob_status')}: ',
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      gameState.isAdFree
                          ? l10n.tr('settings_admob_adfree')
                          : AdConfig.useTestAds
                              ? l10n.tr('settings_admob_test')
                              : l10n.tr('settings_admob_prod'),
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: gameState.isAdFree
                            ? AppColors.phosphorGreen
                            : AdConfig.useTestAds
                                ? AppColors.amber
                                : AppColors.phosphorGreen,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  key: const Key('settings_pro_store_btn'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.gold,
                    foregroundColor: const Color(0xFF0A121F),
                  ),
                  onPressed: () => ProStoreSheet.open(context, gameState),
                  icon: const Icon(Icons.workspace_premium_rounded, size: 18),
                  label: Text(
                    gameState.isProSubscriber
                        ? l10n.tr('iap_pro_active_banner')
                        : l10n.tr('iap_store_title'),
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  key: const Key('settings_restore_purchases_btn'),
                  onPressed: _busyRestore
                      ? null
                      : () async {
                          setState(() => _busyRestore = true);
                          try {
                            await BillingService.instance.restorePurchases();
                            if (context.mounted) {
                              final key = BillingService.feedbackKeyFor(
                                    BillingService.instance.lastFeedback,
                                  ) ??
                                  'iap_status_restore_checked';
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(l10n.tr(key))),
                              );
                            }
                          } finally {
                            if (mounted) {
                              setState(() => _busyRestore = false);
                            } else {
                              _busyRestore = false;
                            }
                          }
                        },
                  icon: const Icon(Icons.restore_rounded, size: 18),
                  label: Text(l10n.tr('iap_restore_btn')),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) =>
                            LegalComplianceScreen(gameState: gameState),
                      ),
                    );
                  },
                  icon: const Icon(Icons.verified_user_outlined, size: 18),
                  label: Text(l10n.tr('legal_center_title')),
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: () {
                      showDialog<void>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          backgroundColor: AppColors.surface,
                          title: Text(l10n.tr('settings_privacy_btn')),
                          content: Text(
                            l10n.tr('settings_privacy_body'),
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              height: 1.45,
                            ),
                          ),
                          actions: [
                            ElevatedButton(
                              onPressed: () => Navigator.of(ctx).pop(),
                              child: const Text('OK'),
                            ),
                          ],
                        ),
                      );
                    },
                    icon: const Icon(Icons.privacy_tip_outlined, size: 18),
                    label: Text(l10n.tr('settings_privacy_btn')),
                  ),
                  OutlinedButton.icon(
                    onPressed: _busyConsent
                        ? null
                        : () async {
                            setState(() => _busyConsent = true);
                            try {
                              final shown = await AdService.instance
                                  .showPrivacyOptionsForm(
                                allowInitialize: gameState.legalAccepted,
                              );
                              if (!shown && context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                        l10n.tr('settings_consent_not_req')),
                                  ),
                                );
                              }
                            } finally {
                              if (mounted) {
                                setState(() => _busyConsent = false);
                              } else {
                                _busyConsent = false;
                              }
                            }
                          },
                    icon: const Icon(Icons.gpp_good_outlined, size: 18),
                    label: Text(l10n.tr('settings_manage_consent')),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // 6. Kuralgames Studio Credit, Copy Clinical Report & Reset Card
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.surfaceElevated,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.teal.withValues(alpha: 0.45)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.asset(
                      'assets/icon/app_icon.png',
                      width: 48,
                      height: 48,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.tr('settings_about_title'),
                          style: const TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          l10n.tr('developed_by'),
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.teal,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                l10n.tr('settings_about_body'),
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppColors.textSecondary,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  key: const Key('settings_copy_report_btn'),
                  onPressed: () => _copyProgressReport(l10n),
                  icon: const Icon(Icons.content_copy_rounded, size: 16),
                  label: Text(l10n.tr('settings_copy_report')),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                l10n.tr('settings_version'),
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 11,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Reset progress button (paid entitlements are strictly preserved)
        OutlinedButton.icon(
          onPressed: () async {
            final ok = await showDialog<bool>(
              context: context,
              builder: (ctx) => AlertDialog(
                backgroundColor: AppColors.surface,
                title: Text(l10n.tr('settings_reset_progress')),
                content: Text(l10n.tr('settings_reset_confirm')),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(ctx).pop(false),
                    child: Text(l10n.tr('settings_cancel')),
                  ),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.coral,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () => Navigator.of(ctx).pop(true),
                    child: Text(l10n.tr('settings_confirm')),
                  ),
                ],
              ),
            );
            if (ok == true) {
              await gameState.resetAllProgress();
              if (FirebaseCloudService.instance.hasCloudSession) {
                final deletedCloud = await FirebaseCloudService.instance
                    .deleteCloudUserData(signOutAfterDelete: false);
                if (!deletedCloud && context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(l10n.tr('cloud_sync_failed'))),
                  );
                }
              }
            }
          },
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.coral,
            side: BorderSide(color: AppColors.coral.withValues(alpha: 0.5)),
          ),
          icon: const Icon(Icons.restart_alt_rounded, size: 18),
          label: Text(l10n.tr('settings_reset_progress')),
        ),
      ],
    );
  }
}
