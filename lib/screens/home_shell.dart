import 'dart:math';
import 'package:material_ui/material_ui.dart';
import '../l10n/app_localizations.dart';
import '../models/clinical_models.dart';
import '../services/ad_service.dart';
import '../state/game_state.dart';
import '../theme/app_theme.dart';
import '../widgets/ad_banner_slot.dart';
import '../widgets/neuro_waveform_canvas.dart';
import 'artifact_hunter_screen.dart';
import 'atlas_screen.dart';
import 'blitz_shift_screen.dart';
import 'board_exam_screen.dart';
import 'career_screen.dart';
import 'clinical_quiz_screen.dart';
import 'daily_login_sheet.dart';
import 'daily_spin_sheet.dart';
import 'edf_workstation_screen.dart';
import 'filter_sandbox_screen.dart';
import 'ionm_alarm_lab_screen.dart';
import 'lab_shop_sheet.dart';
import 'leaderboard_screen.dart';
import 'legal_compliance_screen.dart';
import 'mistake_review_screen.dart';
import 'montage_lab_screen.dart';
import 'ncs_lab_screen.dart';
import 'patient_case_sim_screen.dart';
import 'pro_store_sheet.dart';
import 'psg_staging_lab_screen.dart';
import 'settings_screen.dart';
import 'srs_flashcard_screen.dart';
import 'ten_twenty_game_screen.dart';
import 'topomap_fft_lab_screen.dart';
import 'training_academy_screen.dart';

class SplashIntroScreen extends StatefulWidget {
  final GameState gameState;

  const SplashIntroScreen({super.key, required this.gameState});

  @override
  State<SplashIntroScreen> createState() => _SplashIntroScreenState();
}

class _SplashIntroScreenState extends State<SplashIntroScreen> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 1650), () {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          pageBuilder: (_, _, _) => HomeShell(gameState: widget.gameState),
          transitionsBuilder: (_, anim, _, child) =>
              FadeTransition(opacity: anim, child: child),
          transitionDuration: const Duration(milliseconds: 350),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Spacer(),
              ClipRRect(
                borderRadius: BorderRadius.circular(26),
                child: Image.asset(
                  'assets/icon/app_icon.png',
                  width: 112,
                  height: 112,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                l10n.tr('app_name'),
                style: const TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.4,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                l10n.tr('splash_tagline'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 14,
                  color: AppColors.teal,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 26),
              const SizedBox(
                width: 240,
                child: NeuroWaveformMonitor(
                  visual: WaveformVisualType.eegAlpha,
                  height: 86,
                ),
              ),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.border),
                ),
                child: Text(
                  l10n.tr('developed_by'),
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textSecondary,
                    letterSpacing: 0.3,
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ],
          ),
        ),
      ),
    );
  }
}

class HomeShell extends StatefulWidget {
  final GameState gameState;
  final bool skipLegalGate;

  const HomeShell({
    super.key,
    required this.gameState,
    this.skipLegalGate = false,
  });

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tabIndex = 0;
  int _workbenchSegment = 0;
  bool _legalPrompted = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _legalPrompted || widget.skipLegalGate) return;
      if (!widget.gameState.legalAccepted) {
        _legalPrompted = true;
        showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (_) => LegalOnboardingDialog(gameState: widget.gameState),
        );
      }
    });
  }

  void _toggleQuickLanguage() {
    final langs = SupportedLanguage.all;
    final idx = langs.indexWhere((e) => e.code == widget.gameState.languageCode);
    final next = langs[(idx + 1) % langs.length];
    widget.gameState.setLanguage(next.code);
  }

  bool _busyAdAction = false;

  Future<void> _claimSupplyDrop() async {
    if (_busyAdAction || !widget.gameState.canClaimSupplyDrop) return;
    _busyAdAction = true;
    try {
      final earned = await AdService.instance.showRewardedAd(context);
      if (earned && mounted) {
        await widget.gameState.claimSupplyDrop();
        if (mounted) {
          final l10n = AppLocalizations.of(context);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(l10n.tr('supply_drop_claimed'))),
          );
        }
      }
    } finally {
      _busyAdAction = false;
    }
  }

  Future<void> _refillHeartsWithAd() async {
    if (_busyAdAction ||
        widget.gameState.hasUnlimitedHearts ||
        widget.gameState.hearts >= GameState.maxHearts) {
      return;
    }
    _busyAdAction = true;
    try {
      final earned = await AdService.instance.showRewardedAd(context);
      if (earned) {
        await widget.gameState.refillHearts();
      }
    } finally {
      _busyAdAction = false;
    }
  }

  Future<void> _launchModule(GameModuleId module) async {
    if (_busyAdAction) return;
    if (!widget.gameState.hasUnlimitedHearts && widget.gameState.hearts == 0) {
      _busyAdAction = true;
      try {
        final earned = await AdService.instance.showRewardedAd(context);
        if (earned) {
          await widget.gameState.refillHearts();
        } else {
          return;
        }
      } finally {
        _busyAdAction = false;
      }
    }

    if (!mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => module == GameModuleId.tenTwenty
            ? TenTwentyGameScreen(gameState: widget.gameState)
            : ClinicalQuizScreen(
                gameState: widget.gameState,
                module: module,
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: widget.gameState,
      builder: (context, _) {
        final currentLang =
            SupportedLanguage.fromCode(widget.gameState.languageCode);

        return Scaffold(
          appBar: AppBar(
            title: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.asset(
                    'assets/icon/app_icon.png',
                    width: 28,
                    height: 28,
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    l10n.tr('app_name'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            actions: [
              // NP Coins pill (tap to open Lab Supply Shop)
              GestureDetector(
                key: const Key('home_coins_pill'),
                onTap: () => LabShopSheet.open(context, widget.gameState),
                child: Container(
                  margin: const EdgeInsets.symmetric(vertical: 10),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.gold.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppColors.gold.withValues(alpha: 0.55),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.monetization_on_rounded,
                          color: AppColors.gold, size: 15),
                      const SizedBox(width: 3),
                      Text(
                        '${widget.gameState.clinicalCoins}',
                        style: const TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                          color: AppColors.gold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 6),
              // Hearts pill (Unlimited ∞ for Pro, or tap to refill via Rewarded Ad when < 5)
              GestureDetector(
                onTap: !widget.gameState.hasUnlimitedHearts &&
                        widget.gameState.hearts < GameState.maxHearts
                    ? _refillHeartsWithAd
                    : null,
                child: Container(
                  margin: const EdgeInsets.symmetric(vertical: 10),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: widget.gameState.hasUnlimitedHearts
                          ? AppColors.gold.withValues(alpha: 0.75)
                          : widget.gameState.hearts < GameState.maxHearts
                              ? AppColors.amber.withValues(alpha: 0.7)
                              : AppColors.border,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.favorite,
                        color: widget.gameState.hasUnlimitedHearts
                            ? AppColors.gold
                            : AppColors.coral,
                        size: 15,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        widget.gameState.hasUnlimitedHearts
                            ? '∞'
                            : '${widget.gameState.hearts}/${GameState.maxHearts}',
                        style: TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: widget.gameState.hasUnlimitedHearts
                              ? AppColors.gold
                              : null,
                        ),
                      ),
                      if (!widget.gameState.hasUnlimitedHearts &&
                          widget.gameState.hearts < GameState.maxHearts) ...[
                        const SizedBox(width: 4),
                        const Icon(Icons.play_circle_fill,
                            color: AppColors.amber, size: 14),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 6),
              // 1-Tap Adaptive Cortex Studio Theme Cycle Button (ICU Dark / Daylight / Night-Watch)
              Builder(
                builder: (context) {
                  final palette = NeuroPalette.of(context);
                  final themeIcon = switch (widget.gameState.themeMode) {
                    NeuroThemeMode.icuDark => Icons.dark_mode_rounded,
                    NeuroThemeMode.daylightClinic => Icons.light_mode_rounded,
                    NeuroThemeMode.nightWatchAmber => Icons.bedtime_rounded,
                  };
                  return InkWell(
                    key: const Key('home_theme_toggle_btn'),
                    onTap: () => widget.gameState.cycleThemeMode(),
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: palette.primary.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: palette.primary.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Icon(themeIcon, size: 16, color: palette.primary),
                    ),
                  );
                },
              ),
              const SizedBox(width: 6),
              // Quick EN / TR / DE / ES / FR / AR language toggle button
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 10),
                child: InkWell(
                  onTap: _toggleQuickLanguage,
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.teal.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                          color: AppColors.teal.withValues(alpha: 0.45)),
                    ),
                    child: Text(
                      currentLang.flagLabel,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                        color: AppColors.teal,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          body: IndexedStack(
            index: _tabIndex,
            children: [
              _buildLabHub(l10n),
              AtlasScreen(gameState: widget.gameState),
              CareerScreen(gameState: widget.gameState),
              SettingsScreen(gameState: widget.gameState),
            ],
          ),
          bottomNavigationBar: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const AdBannerSlot(),
              Divider(
                height: 1,
                thickness: 1,
                color: NeuroPalette.of(context).border,
              ),
              NavigationBar(
                selectedIndex: _tabIndex,
                onDestinationSelected: (i) => setState(() => _tabIndex = i),
                destinations: [
                  NavigationDestination(
                    icon: const Icon(Icons.biotech_outlined),
                    selectedIcon: const Icon(Icons.biotech),
                    label: l10n.tr('nav_home'),
                  ),
                  NavigationDestination(
                    icon: const Icon(Icons.menu_book_outlined),
                    selectedIcon: const Icon(Icons.menu_book),
                    label: l10n.tr('nav_atlas'),
                  ),
                  NavigationDestination(
                    icon: const Icon(Icons.workspace_premium_outlined),
                    selectedIcon: const Icon(Icons.workspace_premium),
                    label: l10n.tr('nav_profile'),
                  ),
                  NavigationDestination(
                    icon: const Icon(Icons.settings_outlined),
                    selectedIcon: const Icon(Icons.settings),
                    label: l10n.tr('nav_settings'),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildLabHub(AppLocalizations l10n) {
    final palette = NeuroPalette.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
      children: [
        // Signature Adaptive Cortex Trace — Live 28dp Micro-EEG Header Strip
        _AdaptiveCortexTraceStrip(
          key: const Key('adaptive_cortex_trace'),
          palette: palette,
          dailyCompleted: widget.gameState.isDailyCompletedToday,
          streakDays: widget.gameState.dailyStreak,
          themeLabel: l10n.tr(
            switch (widget.gameState.themeMode) {
              NeuroThemeMode.icuDark => 'theme_icu_dark',
              NeuroThemeMode.daylightClinic => 'theme_daylight',
              NeuroThemeMode.nightWatchAmber => 'theme_night_amber',
            },
          ),
        ),
        const SizedBox(height: 10),

        // Technician Status, Clinical League & Active Boosters Card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: palette.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.tr('home_welcome'),
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.teal,
                            letterSpacing: 0.6,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          l10n.tr(widget.gameState.rankTitleKey),
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(5),
                          child: LinearProgressIndicator(
                            value: widget.gameState.rankProgress,
                            minHeight: 6,
                            backgroundColor: AppColors.bg,
                            valueColor: const AlwaysStoppedAnimation<Color>(
                                AppColors.phosphorGreen),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: AppColors.bg,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      children: [
                        Text(
                          l10n.tr('home_xp_label',
                              {'xp': '${widget.gameState.totalXp}'}),
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: AppColors.teal,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          l10n.tr('home_streak_label',
                              {'streak': '${widget.gameState.bestStreak}'}),
                          style: const TextStyle(
                            fontSize: 10.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              // Competitive League Tier + Streak Freeze + 2x XP Booster micro-strip
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.gold.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                          color: AppColors.gold.withValues(alpha: 0.45)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.shield_rounded,
                            size: 13, color: AppColors.gold),
                        const SizedBox(width: 4),
                        Text(
                          l10n.tr(widget.gameState.leagueTitleKey),
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.gold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (widget.gameState.streakFreezes > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.cyan.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.ac_unit_rounded,
                              size: 12, color: AppColors.cyan),
                          const SizedBox(width: 3),
                          Text(
                            '${widget.gameState.streakFreezes}',
                            style: const TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.cyan,
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (widget.gameState.hasActiveXpBooster)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.phosphorGreen.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '2× XP (${widget.gameState.xpBoostShiftsLeft})',
                        style: const TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 10.5,
                          fontWeight: FontWeight.w900,
                          color: AppColors.phosphorGreen,
                        ),
                      ),
                    ),
                  InkWell(
                    onTap: () => LabShopSheet.open(context, widget.gameState),
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceElevated,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.storefront_rounded,
                              size: 12, color: AppColors.teal),
                          const SizedBox(width: 4),
                          Text(
                            l10n.tr('shop_open_btn'),
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.teal,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  InkWell(
                    key: const Key('home_pro_pill'),
                    onTap: () => ProStoreSheet.open(context, widget.gameState),
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.gold.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: AppColors.gold.withValues(alpha: 0.7),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.workspace_premium_rounded,
                              size: 12, color: AppColors.gold),
                          const SizedBox(width: 4),
                          Text(
                            widget.gameState.isProSubscriber
                                ? 'PRO VIP'
                                : l10n.tr('iap_home_pill'),
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w900,
                              color: AppColors.gold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Interactive ENP Training Academy Card (8 Structured Clinical Lessons)
        InkWell(
          key: const Key('home_academy_card'),
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) =>
                    TrainingAcademyScreen(gameState: widget.gameState),
              ),
            );
          },
          borderRadius: BorderRadius.circular(18),
          child: Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppColors.teal.withValues(alpha: 0.16),
                  AppColors.surfaceElevated,
                ],
                begin: AlignmentDirectional.topStart,
                end: AlignmentDirectional.bottomEnd,
              ),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: AppColors.teal.withValues(alpha: 0.65),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppColors.teal.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.school_rounded,
                        color: AppColors.teal,
                        size: 25,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                l10n.tr('edu_academy_title'),
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 7, vertical: 2),
                                decoration: BoxDecoration(
                                  color: AppColors.teal.withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  '${widget.gameState.completedLessonsCount}/${widget.gameState.totalTrainingLessons}',
                                  style: const TextStyle(
                                    fontFamily: 'monospace',
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.teal,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            l10n.tr('edu_home_card_sub'),
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                              height: 1.32,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Icon(Icons.chevron_right_rounded,
                        color: AppColors.teal, size: 24),
                  ],
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: widget.gameState.totalTrainingLessons == 0
                        ? 0
                        : widget.gameState.completedLessonsCount /
                            widget.gameState.totalTrainingLessons,
                    minHeight: 5,
                    backgroundColor: AppColors.bg,
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      AppColors.teal,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        // Daily Clinical Shift & Streak Card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surfaceElevated,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: widget.gameState.isDailyCompletedToday
                  ? AppColors.phosphorGreen.withValues(alpha: 0.6)
                  : AppColors.amber.withValues(alpha: 0.6),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.amber.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.local_fire_department_rounded,
                  color: AppColors.amber,
                  size: 26,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          l10n.tr('daily_title'),
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        if (widget.gameState.dailyStreak > 0)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.amber.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              l10n.tr('daily_streak_days', {
                                'days': '${widget.gameState.dailyStreak}',
                              }),
                              style: const TextStyle(
                                fontFamily: 'monospace',
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                color: AppColors.amber,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      l10n.tr('daily_desc'),
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              widget.gameState.isDailyCompletedToday
                  ? const Icon(Icons.verified,
                      color: AppColors.phosphorGreen, size: 26)
                  : ElevatedButton(
                      onPressed: () =>
                          _launchModule(GameModuleId.dailyChallenge),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.amber,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 10),
                        textStyle: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      child: Text(l10n.tr('daily_start')),
                    ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Adaptive Cortex Studio — Clean 2-CTA Clinical Exam Hero Card
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                palette.surface,
                palette.primary.withValues(alpha: palette.isLight ? 0.08 : 0.14),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: palette.primary.withValues(alpha: 0.55),
              width: 1.2,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: palette.primary.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.monitor_heart_outlined,
                      color: palette.primary,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      l10n.tr('home_exam_banner_title'),
                      style: TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                        color: palette.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                l10n.tr('home_exam_banner_desc'),
                style: TextStyle(
                  fontSize: 13,
                  color: palette.textSecondary,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _launchModule(GameModuleId.examShift),
                      icon: const Icon(Icons.play_arrow_rounded, size: 19),
                      label: Text(
                        l10n.tr('home_start_exam'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      key: const Key('home_board_exam_btn'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: palette.accent,
                        foregroundColor: palette.onPrimary,
                      ),
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                BoardExamScreen(gameState: widget.gameState),
                          ),
                        );
                      },
                      icon: const Icon(Icons.assignment_turned_in_rounded,
                          size: 18),
                      label: Text(
                        l10n.tr('board_open_btn'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Adaptive Cortex Studio — Segmented Clinical Workbench (2-Column Instrument Grid)
        Builder(
          builder: (context) {
            final labTiles = <Widget>[
              _WorkbenchInstrumentTile(
                key: const Key('home_artifact_hunter_btn'),
                palette: palette,
                icon: Icons.cleaning_services_rounded,
                accent: AppColors.phosphorGreen,
                label: l10n.tr('art_lab_open_btn'),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) =>
                        ArtifactHunterScreen(gameState: widget.gameState),
                  ),
                ),
              ),
              _WorkbenchInstrumentTile(
                key: const Key('home_qeeg_lab_btn'),
                palette: palette,
                icon: Icons.blur_circular_rounded,
                accent: AppColors.cyan,
                label: l10n.tr('qeeg_open_btn'),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) =>
                        TopomapFftLabScreen(gameState: widget.gameState),
                  ),
                ),
              ),
              _WorkbenchInstrumentTile(
                palette: palette,
                icon: Icons.tune_rounded,
                accent: AppColors.cyan,
                label: l10n.tr('sandbox_open_btn'),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const FilterSandboxScreen(),
                  ),
                ),
              ),
              _WorkbenchInstrumentTile(
                palette: palette,
                icon: Icons.swap_vert_rounded,
                accent: AppColors.amber,
                label: l10n.tr('montage_open_btn'),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) =>
                        MontageLabScreen(gameState: widget.gameState),
                  ),
                ),
              ),
              _WorkbenchInstrumentTile(
                palette: palette,
                icon: Icons.calculate_outlined,
                accent: AppColors.phosphorGreen,
                label: l10n.tr('ncs_lab_open_btn'),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => NcsLabScreen(gameState: widget.gameState),
                  ),
                ),
              ),
              _WorkbenchInstrumentTile(
                palette: palette,
                icon: Icons.nights_stay_outlined,
                accent: AppColors.cyan,
                label: l10n.tr('psg_lab_open_btn'),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) =>
                        PsgStagingLabScreen(gameState: widget.gameState),
                  ),
                ),
              ),
              _WorkbenchInstrumentTile(
                palette: palette,
                icon: Icons.monitor_heart_rounded,
                accent: AppColors.coral,
                label: l10n.tr('ionm_lab_open_btn'),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) =>
                        IonmAlarmLabScreen(gameState: widget.gameState),
                  ),
                ),
              ),
              _WorkbenchInstrumentTile(
                key: const Key('home_edf_btn'),
                palette: palette,
                icon: Icons.multiline_chart_rounded,
                accent: AppColors.phosphorGreen,
                label: l10n.tr('edf_open_btn'),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) =>
                        EdfWorkstationScreen(gameState: widget.gameState),
                  ),
                ),
              ),
            ];

            final reviewTiles = <Widget>[
              _WorkbenchInstrumentTile(
                palette: palette,
                icon: Icons.local_hospital_rounded,
                accent: AppColors.gold,
                label: l10n.tr('casesim_open_btn'),
                badge: '${widget.gameState.totalCaseStars}★',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) =>
                        PatientCaseSimScreen(gameState: widget.gameState),
                  ),
                ),
              ),
              _WorkbenchInstrumentTile(
                key: const Key('home_srs_btn'),
                palette: palette,
                icon: Icons.style_rounded,
                accent: AppColors.cyan,
                label: l10n.tr('srs_open_btn'),
                badge: '${widget.gameState.srsDueCount()}',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) =>
                        SrsFlashcardScreen(gameState: widget.gameState),
                  ),
                ),
              ),
              _WorkbenchInstrumentTile(
                palette: palette,
                icon: Icons.auto_fix_high_rounded,
                accent: AppColors.coral,
                label: l10n.tr('mistakes_open_btn'),
                badge: widget.gameState.mistakeQuestionIds.isEmpty
                    ? null
                    : '${widget.gameState.mistakeQuestionIds.length}',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) =>
                        MistakeReviewScreen(gameState: widget.gameState),
                  ),
                ),
              ),
              _WorkbenchInstrumentTile(
                palette: palette,
                icon: Icons.emoji_events_outlined,
                accent: AppColors.gold,
                label: l10n.tr('leaderboard_open_btn'),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) =>
                        LeaderboardScreen(gameState: widget.gameState),
                  ),
                ),
              ),
            ];

            final visibleTiles = switch (_workbenchSegment) {
              1 => labTiles,
              2 => reviewTiles,
              _ => [...labTiles, ...reviewTiles],
            };

            return Container(
              key: const Key('home_workbench_card'),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: palette.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: palette.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.dashboard_customize_rounded,
                          size: 18, color: palette.primary),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          l10n.tr('workbench_title'),
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                            color: palette.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _WorkbenchSegPill(
                          key: const Key('workbench_seg_all'),
                          label: l10n.tr('workbench_seg_all'),
                          selected: _workbenchSegment == 0,
                          palette: palette,
                          onTap: () => setState(() => _workbenchSegment = 0),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: _WorkbenchSegPill(
                          key: const Key('workbench_seg_labs'),
                          label: l10n.tr('workbench_seg_labs'),
                          selected: _workbenchSegment == 1,
                          palette: palette,
                          onTap: () => setState(() => _workbenchSegment = 1),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: _WorkbenchSegPill(
                          key: const Key('workbench_seg_review'),
                          label: l10n.tr('workbench_seg_review'),
                          selected: _workbenchSegment == 2,
                          palette: palette,
                          onTap: () => setState(() => _workbenchSegment = 2),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                    childAspectRatio: 2.55,
                    children: visibleTiles,
                  ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 12),

        // 7-Day Clinical Login Reward Calendar Banner
        InkWell(
          key: const Key('home_login_calendar_card'),
          borderRadius: BorderRadius.circular(18),
          onTap: () {
            showModalBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              backgroundColor: Colors.transparent,
              builder: (_) => DailyLoginSheet(gameState: widget.gameState),
            );
          },
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppColors.surface,
                  AppColors.gold.withValues(alpha: 0.14),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: widget.gameState.canClaimDailyLoginReward
                    ? AppColors.gold
                    : AppColors.border,
                width: widget.gameState.canClaimDailyLoginReward ? 1.4 : 1,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: AppColors.gold.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(12),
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
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        widget.gameState.canClaimDailyLoginReward
                            ? l10n.tr('login_cal_ready_banner', {
                                'day':
                                    '${widget.gameState.nextLoginRewardDayIndex + 1}',
                              })
                            : l10n.tr('login_cal_claimed_today'),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: widget.gameState.canClaimDailyLoginReward
                              ? AppColors.gold
                              : AppColors.phosphorGreen,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.gold.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '${widget.gameState.claimedLoginDaysCount}/7',
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.gold,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Daily Clinical Quests Card (3/3 -> +100 XP or 2x Watch Ad)
        _DailyQuestsCard(gameState: widget.gameState),
        const SizedBox(height: 12),

        // Smart Next-Shift Recommendation Banner
        _buildSmartRecommendationCard(l10n),
        const SizedBox(height: 12),

        // 90-Second ICU Stat Blitz Arcade Card
        Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.coral.withValues(alpha: 0.55)),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.coral.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.flash_on_rounded,
                  color: AppColors.coral,
                  size: 26,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          l10n.tr('blitz_title'),
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if (widget.gameState.bestBlitzScore > 0)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.coral.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              l10n.tr('blitz_best', {
                                'score': '${widget.gameState.bestBlitzScore}',
                              }),
                              style: const TextStyle(
                                fontFamily: 'monospace',
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                color: AppColors.coral,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      l10n.tr('blitz_desc'),
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          BlitzShiftScreen(gameState: widget.gameState),
                    ),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.coral,
                  foregroundColor: Colors.white,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  textStyle: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                child: Text(l10n.tr('blitz_start')),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Daily Clinical Bonus Wheel (1 Free Spin + 3 Opt-In Rewarded Ad Spins/day)
        Container(
          key: const Key('home_spin_card'),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surfaceElevated,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: widget.gameState.canFreeSpinToday
                  ? AppColors.gold.withValues(alpha: 0.7)
                  : AppColors.teal.withValues(alpha: 0.4),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.gold.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.casino_rounded,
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
                      l10n.tr('spin_title'),
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      widget.gameState.canFreeSpinToday
                          ? l10n.tr('spin_home_free_desc')
                          : l10n.tr('spin_home_ad_desc', {
                              'left':
                                  '${widget.gameState.adSpinsRemainingToday}',
                            }),
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                key: const Key('home_spin_btn'),
                onPressed: () => DailySpinSheet.open(context, widget.gameState),
                style: ElevatedButton.styleFrom(
                  backgroundColor: widget.gameState.canFreeSpinToday
                      ? AppColors.gold
                      : AppColors.teal,
                  foregroundColor: Colors.black,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  textStyle: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                child: Text(
                  widget.gameState.canFreeSpinToday
                      ? l10n.tr('spin_open_free')
                      : l10n.tr('spin_open_btn'),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Policy-Safe Opt-In Rewarded Ad: Clinical Supply Drop (+100 XP & Full Hearts)
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surfaceElevated,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: widget.gameState.canClaimSupplyDrop
                  ? AppColors.phosphorGreen.withValues(alpha: 0.55)
                  : AppColors.border,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.phosphorGreen.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.card_giftcard_rounded,
                  color: AppColors.phosphorGreen,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.tr('supply_drop_title'),
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      widget.gameState.canClaimSupplyDrop
                          ? l10n.tr('supply_drop_desc')
                          : l10n.tr('supply_drop_cooldown'),
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed:
                    widget.gameState.canClaimSupplyDrop ? _claimSupplyDrop : null,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.phosphorGreen,
                  side: BorderSide(
                    color: widget.gameState.canClaimSupplyDrop
                        ? AppColors.phosphorGreen
                        : AppColors.border,
                  ),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  textStyle: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                icon: const Icon(Icons.play_circle_outline, size: 15),
                label: Text(l10n.tr('supply_drop_btn')),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        Text(
          l10n.tr('home_modules_title'),
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 10),

        _ModuleCard(
          title: l10n.tr('mod_ten_twenty_title'),
          description: l10n.tr('mod_ten_twenty_desc'),
          icon: Icons.hub_outlined,
          accent: AppColors.teal,
          masteryPct: widget.gameState.masteryFor(GameModuleId.tenTwenty),
          masteryLabel: l10n.tr('home_mastery'),
          actionLabel: l10n.tr('home_quick_play'),
          onTap: () => _launchModule(GameModuleId.tenTwenty),
        ),
        _ModuleCard(
          title: l10n.tr('mod_eeg_title'),
          description: l10n.tr('mod_eeg_desc'),
          icon: Icons.show_chart_rounded,
          accent: AppColors.phosphorGreen,
          masteryPct: widget.gameState.masteryFor(GameModuleId.eegLab),
          masteryLabel: l10n.tr('home_mastery'),
          actionLabel: l10n.tr('home_quick_play'),
          onTap: () => _launchModule(GameModuleId.eegLab),
        ),
        _ModuleCard(
          title: l10n.tr('mod_emg_title'),
          description: l10n.tr('mod_emg_desc'),
          icon: Icons.bolt_rounded,
          accent: AppColors.cyan,
          masteryPct: widget.gameState.masteryFor(GameModuleId.emgNcs),
          masteryLabel: l10n.tr('home_mastery'),
          actionLabel: l10n.tr('home_quick_play'),
          onTap: () => _launchModule(GameModuleId.emgNcs),
        ),
        _ModuleCard(
          title: l10n.tr('mod_psg_title'),
          description: l10n.tr('mod_psg_desc'),
          icon: Icons.bedtime_outlined,
          accent: AppColors.amber,
          masteryPct: widget.gameState.masteryFor(GameModuleId.psgSafety),
          masteryLabel: l10n.tr('home_mastery'),
          actionLabel: l10n.tr('home_quick_play'),
          onTap: () => _launchModule(GameModuleId.psgSafety),
        ),
        _ModuleCard(
          title: l10n.tr('mod_ep_title'),
          description: l10n.tr('mod_ep_desc'),
          icon: Icons.waves_rounded,
          accent: AppColors.gold,
          masteryPct: widget.gameState.masteryFor(GameModuleId.epIonm),
          masteryLabel: l10n.tr('home_mastery'),
          actionLabel: l10n.tr('home_quick_play'),
          onTap: () => _launchModule(GameModuleId.epIonm),
        ),

        const SizedBox(height: 12),
        Center(
          child: Text(
            l10n.tr('developed_by'),
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.textMuted,
              letterSpacing: 0.3,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSmartRecommendationCard(AppLocalizations l10n) {
    final hasMistakes = widget.gameState.mistakeQuestionIds.isNotEmpty;
    final weakest = widget.gameState.weakestModule;
    final weakestPct = widget.gameState.masteryFor(weakest);

    String moduleNameKey(GameModuleId id) {
      switch (id) {
        case GameModuleId.tenTwenty:
          return 'mod_ten_twenty_short';
        case GameModuleId.eegLab:
          return 'mod_eeg_short';
        case GameModuleId.emgNcs:
          return 'mod_emg_short';
        case GameModuleId.psgSafety:
          return 'mod_psg_short';
        case GameModuleId.epIonm:
          return 'mod_ep_short';
        default:
          return 'mod_eeg_short';
      }
    }

    final accent = hasMistakes ? AppColors.coral : AppColors.cyan;
    final desc = hasMistakes
        ? l10n.tr('smart_rec_mistakes_desc', {
            'count': '${widget.gameState.mistakeQuestionIds.length}',
          })
        : l10n.tr('smart_rec_module_desc', {
            'module': l10n.tr(moduleNameKey(weakest)),
            'pct': '$weakestPct',
          });

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accent.withValues(alpha: 0.5)),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              hasMistakes ? Icons.auto_fix_high_rounded : Icons.auto_awesome,
              color: accent,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.tr('smart_rec_title'),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: accent,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  desc,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textPrimary,
                    height: 1.32,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          OutlinedButton(
            onPressed: () {
              if (hasMistakes) {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) =>
                        MistakeReviewScreen(gameState: widget.gameState),
                  ),
                );
              } else {
                _launchModule(weakest);
              }
            },
            style: OutlinedButton.styleFrom(
              foregroundColor: accent,
              side: BorderSide(color: accent),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              textStyle: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
              ),
            ),
            child: Text(l10n.tr('smart_rec_go_btn')),
          ),
        ],
      ),
    );
  }
}

class _ModuleCard extends StatelessWidget {
  final String title;
  final String description;
  final IconData icon;
  final Color accent;
  final int masteryPct;
  final String masteryLabel;
  final String actionLabel;
  final VoidCallback onTap;

  const _ModuleCard({
    required this.title,
    required this.description,
    required this.icon,
    required this.accent,
    required this.masteryPct,
    required this.masteryLabel,
    required this.actionLabel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(icon, color: accent, size: 24),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          description,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppColors.textSecondary,
                            height: 1.32,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  Icon(Icons.chevron_right_rounded, color: accent),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Text(
                    '$masteryLabel: $masteryPct%',
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: accent,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: masteryPct / 100.0,
                        minHeight: 5,
                        backgroundColor: AppColors.bg,
                        valueColor: AlwaysStoppedAnimation<Color>(accent),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DailyQuestsCard extends StatefulWidget {
  final GameState gameState;

  const _DailyQuestsCard({required this.gameState});

  @override
  State<_DailyQuestsCard> createState() => _DailyQuestsCardState();
}

class _DailyQuestsCardState extends State<_DailyQuestsCard> {
  bool _busy = false;

  Future<void> _claim({required bool doubled}) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      if (doubled) {
        final ok = await AdService.instance.showRewardedAd(context);
        if (!ok || !mounted) return;
      }
      final xp = await widget.gameState.claimDailyQuestBonus(doubled: doubled);
      if (xp > 0 && mounted) {
        final l10n = AppLocalizations.of(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(l10n.tr('quests_claimed_toast', {'xp': '$xp'}))),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final gameState = widget.gameState;
    final doneCount = gameState.dailyQuestsCompletedCount;

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: gameState.canClaimDailyQuestBonus
              ? AppColors.gold.withValues(alpha: 0.7)
              : AppColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.checklist_rounded,
                  color: AppColors.teal, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.tr('quests_title'),
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: (doneCount == 3
                          ? AppColors.phosphorGreen
                          : AppColors.teal)
                      .withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '$doneCount/3',
                  style: TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: doneCount == 3
                        ? AppColors.phosphorGreen
                        : AppColors.teal,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: doneCount / 3.0,
              minHeight: 5,
              backgroundColor: AppColors.bg,
              valueColor: AlwaysStoppedAnimation<Color>(
                doneCount == 3 ? AppColors.gold : AppColors.teal,
              ),
            ),
          ),
          const SizedBox(height: 10),
          _QuestRow(
            label: l10n.tr('quest_shift_label'),
            done: gameState.questShiftDone,
          ),
          const SizedBox(height: 6),
          _QuestRow(
            label: l10n.tr('quest_acc_label'),
            done: gameState.questHighAccDone,
          ),
          const SizedBox(height: 6),
          _QuestRow(
            label: l10n.tr('quest_lab_label'),
            done: gameState.questLabDone,
          ),
          if (gameState.canClaimDailyQuestBonus) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ElevatedButton.icon(
                  onPressed: _busy ? null : () => _claim(doubled: false),
                  icon: const Icon(Icons.card_giftcard_rounded, size: 16),
                  label: Text(l10n.tr('quests_claim_btn')),
                ),
                OutlinedButton.icon(
                  onPressed: _busy ? null : () => _claim(doubled: true),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.gold,
                    side: const BorderSide(color: AppColors.gold),
                  ),
                  icon: const Icon(Icons.play_circle_outline, size: 16),
                  label: Text(l10n.tr('quests_claim_2x_btn')),
                ),
              ],
            ),
          ] else if (gameState.questBonusClaimed) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(Icons.verified,
                    size: 16, color: AppColors.phosphorGreen),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    l10n.tr('quests_all_claimed'),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.phosphorGreen,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _QuestRow extends StatelessWidget {
  final String label;
  final bool done;

  const _QuestRow({required this.label, required this.done});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(
          done ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
          size: 17,
          color: done ? AppColors.phosphorGreen : AppColors.textMuted,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: done ? FontWeight.w700 : FontWeight.w500,
              color: done ? AppColors.textPrimary : AppColors.textSecondary,
              decoration: done ? TextDecoration.lineThrough : null,
            ),
          ),
        ),
      ],
    );
  }
}

/// Design Competition #10 Winner Signature Element ("Adaptive Cortex Trace"):
/// A 30dp live micro-EEG bezel strip across the Home Hub header whose waveform
/// sweep & reticle morph smoothly between Deep ICU Dark, Daylight Clinic, and
/// Night-Watch Amber — re-pulsing smoothly on theme switch or shift completion.
class _AdaptiveCortexTraceStrip extends StatefulWidget {
  final NeuroPalette palette;
  final bool dailyCompleted;
  final int streakDays;
  final String themeLabel;

  const _AdaptiveCortexTraceStrip({
    super.key,
    required this.palette,
    required this.dailyCompleted,
    required this.streakDays,
    required this.themeLabel,
  });

  @override
  State<_AdaptiveCortexTraceStrip> createState() =>
      _AdaptiveCortexTraceStripState();
}

class _AdaptiveCortexTraceStripState extends State<_AdaptiveCortexTraceStrip>
    with SingleTickerProviderStateMixin {
  late final AnimationController _sweepCtrl;

  @override
  void initState() {
    super.initState();
    _sweepCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..forward();
  }

  @override
  void didUpdateWidget(covariant _AdaptiveCortexTraceStrip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.palette.mode != widget.palette.mode ||
        oldWidget.dailyCompleted != widget.dailyCompleted ||
        oldWidget.streakDays != widget.streakDays) {
      _sweepCtrl.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _sweepCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    return Container(
      height: 30,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: p.border),
      ),
      child: Row(
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: widget.dailyCompleted ? AppColors.phosphorGreen : p.primary,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 7),
          Text(
            widget.themeLabel.toUpperCase(),
            style: TextStyle(
              fontFamily: 'monospace',
              fontSize: 9.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.5,
              color: p.textSecondary,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: AnimatedBuilder(
              animation: _sweepCtrl,
              builder: (_, _) => CustomPaint(
                size: const Size(double.infinity, 22),
                painter: _AdaptiveCortexTracePainter(
                  traceColor: p.traceColor,
                  reticleColor: p.border,
                  progress: _sweepCtrl.value,
                  excited: widget.dailyCompleted || widget.streakDays > 0,
                ),
              ),
            ),
          ),
          const SizedBox(width: 6),
          Text(
            '10 Hz',
            style: TextStyle(
              fontFamily: 'monospace',
              fontSize: 9.5,
              fontWeight: FontWeight.w800,
              color: p.primary,
            ),
          ),
        ],
      ),
    );
  }
}

class _AdaptiveCortexTracePainter extends CustomPainter {
  final Color traceColor;
  final Color reticleColor;
  final double progress;
  final bool excited;

  const _AdaptiveCortexTracePainter({
    required this.traceColor,
    required this.reticleColor,
    required this.progress,
    required this.excited,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final midY = size.height / 2;
    // Subtle chart-paper / oscilloscope reticle baseline
    canvas.drawLine(
      Offset(0, midY),
      Offset(size.width, midY),
      Paint()
        ..color = reticleColor.withValues(alpha: 0.55)
        ..strokeWidth = 0.7,
    );

    final path = Path();
    const samples = 90;
    final maxX = size.width * progress.clamp(0.15, 1.0);
    for (int i = 0; i <= samples; i++) {
      final t = i / samples;
      final x = t * maxX;
      final env = sin(t * pi);
      final freq = excited ? 12.0 : 9.0;
      final amp = (size.height * 0.38) * (0.45 + 0.55 * env);
      final y = midY +
          sin(t * freq * pi + progress * 4.0) * amp * 0.75 +
          sin(t * freq * 2.1 * pi) * amp * 0.25;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }

    canvas.drawPath(
      path,
      Paint()
        ..color = traceColor.withValues(alpha: 0.30)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.2
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.0),
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = traceColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _AdaptiveCortexTracePainter old) =>
      old.progress != progress ||
      old.traceColor != traceColor ||
      old.excited != excited;
}

class _WorkbenchSegPill extends StatelessWidget {
  final String label;
  final bool selected;
  final NeuroPalette palette;
  final VoidCallback onTap;

  const _WorkbenchSegPill({
    super.key,
    required this.label,
    required this.selected,
    required this.palette,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 8),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected
              ? palette.primary.withValues(alpha: palette.isLight ? 0.14 : 0.20)
              : palette.bg,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? palette.primary : palette.border,
            width: selected ? 1.4 : 1.0,
          ),
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w800,
            color: selected ? palette.primary : palette.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _WorkbenchInstrumentTile extends StatelessWidget {
  final NeuroPalette palette;
  final IconData icon;
  final Color accent;
  final String label;
  final String? badge;
  final VoidCallback onTap;

  const _WorkbenchInstrumentTile({
    super.key,
    required this.palette,
    required this.icon,
    required this.accent,
    required this.label,
    this.badge,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: palette.elevated,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(13),
        side: BorderSide(color: palette.border),
      ),
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            border: Border(
              top: BorderSide(color: palette.specularRim, width: 1.0),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 17, color: accent),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.8,
                    fontWeight: FontWeight.w700,
                    color: palette.textPrimary,
                    height: 1.15,
                  ),
                ),
              ),
              if (badge != null) ...[
                const SizedBox(width: 4),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    badge!,
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: accent,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
