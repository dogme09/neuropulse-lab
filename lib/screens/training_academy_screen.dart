import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../l10n/app_localizations.dart';
import '../models/clinical_models.dart';
import '../models/training_curriculum.dart';
import '../services/ad_service.dart';
import '../services/sound_service.dart';
import '../state/game_state.dart';
import '../theme/app_theme.dart';
import '../widgets/ad_banner_slot.dart';
import '../widgets/neuro_waveform_canvas.dart';
import 'clinical_quiz_screen.dart';
import 'edf_workstation_screen.dart';
import 'filter_sandbox_screen.dart';
import 'ionm_alarm_lab_screen.dart';
import 'montage_lab_screen.dart';
import 'ncs_lab_screen.dart';
import 'psg_staging_lab_screen.dart';
import 'ten_twenty_game_screen.dart';

/// Structured 8-lesson Electroneurophysiology (ENP / ENF / MT-F) Training Academy.
/// Teaches live waveform reading, 10-20 placement, filters/montage, EDF+, EMG/NCS,
/// PSG sleep staging, and EP/IONM safety step-by-step before hands-on simulation.
class TrainingAcademyScreen extends StatelessWidget {
  final GameState gameState;

  const TrainingAcademyScreen({super.key, required this.gameState});

  void _openLesson(BuildContext context, TrainingLesson lesson) {
    SoundService.instance.playClick();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => TrainingLessonScreen(
          gameState: gameState,
          lesson: lesson,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: gameState,
      builder: (context, _) {
        final done = gameState.completedLessonsCount;
        final total = gameState.totalTrainingLessons;
        final progress = total == 0 ? 0.0 : (done / total).clamp(0.0, 1.0);
        final nextLesson = gameState.nextRecommendedLesson;
        final graduated = done >= total && total > 0;

        return Scaffold(
          appBar: AppBar(
            title: Text(l10n.tr('edu_academy_title')),
            actions: [
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 14),
                child: Center(
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: (graduated
                              ? AppColors.phosphorGreen
                              : AppColors.teal)
                          .withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '$done/$total',
                      style: TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: graduated
                            ? AppColors.phosphorGreen
                            : AppColors.teal,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          bottomNavigationBar: const AdBannerSlot(),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
            children: [
              // Hero Progress & Quick Resume Card
              Container(
                key: const Key('academy_hero_card'),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppColors.teal.withValues(alpha: 0.18),
                      AppColors.surface,
                    ],
                    begin: AlignmentDirectional.topStart,
                    end: AlignmentDirectional.bottomEnd,
                  ),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: (graduated ? AppColors.gold : AppColors.teal)
                        .withValues(alpha: 0.55),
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
                            color: (graduated ? AppColors.gold : AppColors.teal)
                                .withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            graduated
                                ? Icons.workspace_premium_rounded
                                : Icons.school_rounded,
                            color: graduated ? AppColors.gold : AppColors.teal,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.tr(graduated
                                    ? 'edu_graduated_title'
                                    : 'edu_hero_title'),
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                l10n.tr('edu_hero_sub'),
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: AppColors.textSecondary,
                                  height: 1.35,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            l10n.tr('edu_progress_label', {
                              'done': '$done',
                              'total': '$total',
                            }),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        Text(
                          '${(progress * 100).round()}%',
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: AppColors.teal,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 7,
                        backgroundColor: AppColors.bg,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          graduated ? AppColors.gold : AppColors.teal,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        ElevatedButton.icon(
                          key: const Key('academy_continue_btn'),
                          onPressed: () => _openLesson(context, nextLesson),
                          icon: Icon(
                            done == 0
                                ? Icons.play_arrow_rounded
                                : Icons.fast_forward_rounded,
                            size: 18,
                          ),
                          label: Text(
                            l10n.tr(
                              done == 0
                                  ? 'edu_start_btn'
                                  : graduated
                                      ? 'edu_review_btn'
                                      : 'edu_continue_btn',
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: AppColors.phosphorGreen
                                .withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.favorite_rounded,
                                  color: AppColors.phosphorGreen, size: 14),
                              const SizedBox(width: 5),
                              Text(
                                l10n.tr('edu_zero_heart_pill'),
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.phosphorGreen,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Text(
                l10n.tr('edu_curriculum_section'),
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textSecondary,
                  letterSpacing: 0.6,
                ),
              ),
              const SizedBox(height: 10),
              for (final lesson in TrainingCurriculum.lessons)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _LessonCard(
                    lesson: lesson,
                    completed: gameState.isLessonCompleted(lesson.id),
                    isRecommended:
                        !graduated && nextLesson.id == lesson.id,
                    onTap: () => _openLesson(context, lesson),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _LessonCard extends StatelessWidget {
  final TrainingLesson lesson;
  final bool completed;
  final bool isRecommended;
  final VoidCallback onTap;

  const _LessonCard({
    required this.lesson,
    required this.completed,
    required this.isRecommended,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final borderColor = completed
        ? AppColors.phosphorGreen.withValues(alpha: 0.55)
        : isRecommended
            ? AppColors.teal
            : AppColors.border;

    return InkWell(
      key: Key('academy_lesson_${lesson.id}'),
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: borderColor,
            width: isRecommended ? 1.6 : 1,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: (completed ? AppColors.phosphorGreen : lesson.accent)
                    .withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Icon(
                    completed ? Icons.check_circle_rounded : lesson.icon,
                    color: completed ? AppColors.phosphorGreen : lesson.accent,
                    size: 23,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: lesson.accent.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          l10n.tr('edu_lesson_num', {'n': '${lesson.number}'}),
                          style: TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            color: lesson.accent,
                          ),
                        ),
                      ),
                      Text(
                        l10n.tr(lesson.categoryKey),
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textMuted,
                        ),
                      ),
                      if (isRecommended)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.teal.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            l10n.tr('edu_next_badge'),
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: AppColors.teal,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    l10n.tr(lesson.titleKey),
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    l10n.tr(lesson.subtitleKey),
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                      height: 1.32,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      _MetaChip(
                        icon: Icons.schedule_rounded,
                        label: l10n.tr('edu_min_label', {'m': '${lesson.minutes}'}),
                        color: AppColors.textSecondary,
                      ),
                      _MetaChip(
                        icon: Icons.bolt_rounded,
                        label: '+${lesson.xpReward} XP',
                        color: AppColors.gold,
                      ),
                      _MetaChip(
                        icon: Icons.monetization_on_outlined,
                        label: '+${lesson.coinReward} NP',
                        color: AppColors.amber,
                      ),
                      if (completed)
                        _MetaChip(
                          icon: Icons.verified_rounded,
                          label: l10n.tr('edu_done_badge'),
                          color: AppColors.phosphorGreen,
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            const Icon(Icons.chevron_right_rounded,
                color: AppColors.textMuted, size: 22),
          ],
        ),
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _MetaChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: color),
        const SizedBox(width: 3),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      ],
    );
  }
}

/// Interactive 3-step clinical lesson player with live EEG/NCS/PSG/IONM waveform,
/// bedside technician protocol, stress-free checkpoint quiz, and direct Practice Lab launch.
class TrainingLessonScreen extends StatefulWidget {
  final GameState gameState;
  final TrainingLesson lesson;

  const TrainingLessonScreen({
    super.key,
    required this.gameState,
    required this.lesson,
  });

  @override
  State<TrainingLessonScreen> createState() => _TrainingLessonScreenState();
}

class _TrainingLessonScreenState extends State<TrainingLessonScreen> {
  // 0 = Concept, 1 = Protocol & Pearl, 2 = Checkpoint Quiz, 3 = Completed Summary
  int _step = 0;
  int? _selectedOption;
  bool _checkpointPassed = false;
  bool _busyComplete = false;
  bool _loadingAd = false;
  bool _wasFirstCompletion = false;
  bool _doubledClaimed = false;
  int _xpEarned = 0;
  int _coinsEarned = 0;

  void _selectOption(int index) {
    if (_checkpointPassed) return;
    final correct = index == widget.lesson.quizCorrectIndex;
    setState(() {
      _selectedOption = index;
      if (correct) _checkpointPassed = true;
    });
    if (widget.gameState.hapticsEnabled) {
      if (correct) {
        HapticFeedback.lightImpact();
      } else {
        HapticFeedback.heavyImpact();
      }
    }
    if (correct) {
      SoundService.instance.playCorrect();
    } else {
      SoundService.instance.playWrong();
    }
  }

  Future<void> _finishLesson() async {
    if (_busyComplete || !_checkpointPassed) return;
    setState(() => _busyComplete = true);
    try {
      final result = await widget.gameState.completeTrainingLesson(
        lessonId: widget.lesson.id,
        xpReward: widget.lesson.xpReward,
        coinReward: widget.lesson.coinReward,
      );
      if (!mounted) return;
      SoundService.instance.playVictory();
      setState(() {
        _wasFirstCompletion = result.isFirstCompletion;
        _xpEarned = result.xpAwarded;
        _coinsEarned = result.coinsAwarded;
        _step = 3;
      });
    } finally {
      if (mounted) setState(() => _busyComplete = false);
    }
  }

  Future<void> _claimDoubleReward() async {
    if (_loadingAd || _doubledClaimed || !_wasFirstCompletion) return;
    setState(() => _loadingAd = true);
    try {
      final ok = await AdService.instance.showRewardedAd(context);
      if (!ok || !mounted) return;
      final bonus = await widget.gameState.completeTrainingLesson(
        lessonId: widget.lesson.id,
        xpReward: widget.lesson.xpReward,
        coinReward: widget.lesson.coinReward,
        doubled: true,
      );
      if (!mounted) return;
      SoundService.instance.playCoin();
      setState(() {
        _doubledClaimed = true;
        _xpEarned += bonus.xpAwarded;
        _coinsEarned += bonus.coinsAwarded;
      });
    } finally {
      if (mounted) setState(() => _loadingAd = false);
    }
  }

  void _launchPracticeLab() {
    SoundService.instance.playClick();
    final gs = widget.gameState;
    if (widget.lesson.practiceTarget == TrainingPracticeTarget.eegQuiz &&
        !gs.hasUnlimitedHearts &&
        gs.hearts <= 0) {
      final l10n = AppLocalizations.of(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.tr('no_hearts_title'))),
      );
      return;
    }

    final Widget screen;
    switch (widget.lesson.practiceTarget) {
      case TrainingPracticeTarget.filterSandbox:
        screen = const FilterSandboxScreen();
      case TrainingPracticeTarget.tenTwentyLab:
        screen = TenTwentyGameScreen(gameState: gs);
      case TrainingPracticeTarget.eegQuiz:
        screen = ClinicalQuizScreen(
          gameState: gs,
          module: GameModuleId.eegLab,
        );
      case TrainingPracticeTarget.montageLab:
        screen = MontageLabScreen(gameState: gs);
      case TrainingPracticeTarget.edfWorkstation:
        screen = EdfWorkstationScreen(gameState: gs);
      case TrainingPracticeTarget.ncsLab:
        screen = NcsLabScreen(gameState: gs);
      case TrainingPracticeTarget.psgLab:
        screen = PsgStagingLabScreen(gameState: gs);
      case TrainingPracticeTarget.ionmLab:
        screen = IonmAlarmLabScreen(gameState: gs);
    }

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => screen),
    );
  }

  void _openNextLesson() {
    final idx = TrainingCurriculum.lessons
        .indexWhere((l) => l.id == widget.lesson.id);
    if (idx < 0 || idx + 1 >= TrainingCurriculum.lessons.length) {
      Navigator.of(context).pop();
      return;
    }
    SoundService.instance.playClick();
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => TrainingLessonScreen(
          gameState: widget.gameState,
          lesson: TrainingCurriculum.lessons[idx + 1],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final lesson = widget.lesson;
    final progressVal = _step >= 3 ? 1.0 : (_step + 1) / 3.0;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          '${l10n.tr('edu_lesson_num', {'n': '${lesson.number}'})} • ${l10n.tr(lesson.categoryKey)}',
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 14),
            child: Center(
              child: Text(
                _step >= 3 ? '3/3' : '${_step + 1}/3',
                style: TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: lesson.accent,
                ),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: const AdBannerSlot(),
      body: Column(
        children: [
          LinearProgressIndicator(
            value: progressVal,
            minHeight: 4,
            backgroundColor: AppColors.surface,
            valueColor: AlwaysStoppedAnimation<Color>(
              _step >= 3 ? AppColors.phosphorGreen : lesson.accent,
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
              children: [
                if (_step == 0) _buildConceptStep(l10n, lesson),
                if (_step == 1) _buildProtocolStep(l10n, lesson),
                if (_step == 2) _buildCheckpointStep(l10n, lesson),
                if (_step == 3) _buildCompletionStep(l10n, lesson),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildConceptStep(AppLocalizations l10n, TrainingLesson lesson) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _StepBadge(
          stepLabel: l10n.tr('edu_step_concept'),
          color: lesson.accent,
          icon: Icons.auto_stories_rounded,
        ),
        const SizedBox(height: 10),
        Text(
          l10n.tr(lesson.titleKey),
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 12),
        if (lesson.waveformVisual != null) ...[
          NeuroWaveformMonitor(
            visual: lesson.waveformVisual!,
            height: 175,
            readoutTag: lesson.waveformReadout,
          ),
          const SizedBox(height: 14),
        ],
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
                l10n.tr(lesson.conceptTitleKey),
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: lesson.accent,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                l10n.tr(lesson.conceptBodyKey),
                style: const TextStyle(
                  fontSize: 13.5,
                  color: AppColors.textPrimary,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: lesson.accent.withValues(alpha: 0.35)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.tr('edu_key_facts_title'),
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 10),
              for (final key in lesson.keyFactKeys)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.check_circle_outline_rounded,
                          size: 18, color: lesson.accent),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          l10n.tr(key),
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textPrimary,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            key: const Key('lesson_next_to_protocol'),
            onPressed: () {
              SoundService.instance.playClick();
              setState(() => _step = 1);
            },
            icon: const Icon(Icons.arrow_forward_rounded),
            label: Text(l10n.tr('edu_next_step_btn')),
          ),
        ),
      ],
    );
  }

  Widget _buildProtocolStep(AppLocalizations l10n, TrainingLesson lesson) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _StepBadge(
          stepLabel: l10n.tr('edu_step_protocol'),
          color: AppColors.cyan,
          icon: Icons.medical_services_outlined,
        ),
        const SizedBox(height: 10),
        Text(
          l10n.tr(lesson.protocolTitleKey),
          style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 14),
        for (var i = 0; i < lesson.protocolStepKeys.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: lesson.accent.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '${i + 1}',
                      style: TextStyle(
                        fontFamily: 'monospace',
                        fontWeight: FontWeight.w900,
                        color: lesson.accent,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      l10n.tr(lesson.protocolStepKeys[i]),
                      style: const TextStyle(
                        fontSize: 13.5,
                        color: AppColors.textPrimary,
                        height: 1.45,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: AppColors.gold.withValues(alpha: 0.11),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.gold.withValues(alpha: 0.5)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.lightbulb_rounded,
                  color: AppColors.gold, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.tr('edu_clinical_pearl'),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: AppColors.gold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      l10n.tr(lesson.pearlKey),
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textPrimary,
                        height: 1.42,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            OutlinedButton.icon(
              onPressed: () {
                SoundService.instance.playClick();
                setState(() => _step = 0);
              },
              icon: const Icon(Icons.arrow_back_rounded, size: 18),
              label: Text(l10n.tr('edu_back_btn')),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: ElevatedButton.icon(
                key: const Key('lesson_next_to_quiz'),
                onPressed: () {
                  SoundService.instance.playClick();
                  setState(() => _step = 2);
                },
                icon: const Icon(Icons.quiz_outlined, size: 18),
                label: Text(l10n.tr('edu_start_checkpoint_btn')),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildCheckpointStep(AppLocalizations l10n, TrainingLesson lesson) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _StepBadge(
          stepLabel: l10n.tr('edu_step_checkpoint'),
          color: AppColors.phosphorGreen,
          icon: Icons.verified_outlined,
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Text(
            l10n.tr(lesson.quizPromptKey),
            style: const TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w800,
              height: 1.4,
            ),
          ),
        ),
        const SizedBox(height: 12),
        for (var i = 0; i < lesson.quizOptionKeys.length; i++) ...[
          _buildCheckpointOption(l10n, lesson, i),
          const SizedBox(height: 8),
        ],
        if (_selectedOption != null) ...[
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: (_checkpointPassed
                      ? AppColors.phosphorGreen
                      : AppColors.coral)
                  .withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: (_checkpointPassed
                        ? AppColors.phosphorGreen
                        : AppColors.coral)
                    .withValues(alpha: 0.55),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.tr(_checkpointPassed
                      ? 'edu_checkpoint_correct'
                      : 'edu_checkpoint_retry'),
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: _checkpointPassed
                        ? AppColors.phosphorGreen
                        : AppColors.coral,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  l10n.tr(lesson.quizExplanationKey),
                  style: const TextStyle(
                    fontSize: 12.8,
                    color: AppColors.textPrimary,
                    height: 1.42,
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 18),
        Row(
          children: [
            OutlinedButton.icon(
              onPressed: _busyComplete
                  ? null
                  : () {
                      SoundService.instance.playClick();
                      setState(() => _step = 1);
                    },
              icon: const Icon(Icons.arrow_back_rounded, size: 18),
              label: Text(l10n.tr('edu_back_btn')),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: ElevatedButton.icon(
                key: const Key('lesson_complete_btn'),
                onPressed:
                    (_checkpointPassed && !_busyComplete) ? _finishLesson : null,
                icon: const Icon(Icons.check_circle_rounded, size: 18),
                label: Text(l10n.tr('edu_complete_lesson_btn')),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildCheckpointOption(
      AppLocalizations l10n, TrainingLesson lesson, int index) {
    final isSelected = _selectedOption == index;
    final isCorrect = index == lesson.quizCorrectIndex;
    Color borderColor = AppColors.border;
    Color bgColor = AppColors.surface;
    IconData leading = Icons.radio_button_unchecked;
    Color leadingColor = AppColors.textMuted;

    if (isSelected && isCorrect) {
      borderColor = AppColors.phosphorGreen;
      bgColor = AppColors.phosphorGreen.withValues(alpha: 0.14);
      leading = Icons.check_circle_rounded;
      leadingColor = AppColors.phosphorGreen;
    } else if (isSelected && !isCorrect) {
      borderColor = AppColors.coral;
      bgColor = AppColors.coral.withValues(alpha: 0.14);
      leading = Icons.cancel_rounded;
      leadingColor = AppColors.coral;
    }

    return InkWell(
      key: Key('lesson_option_$index'),
      onTap: _checkpointPassed ? null : () => _selectOption(index),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: borderColor, width: isSelected ? 1.6 : 1),
        ),
        child: Row(
          children: [
            Icon(leading, color: leadingColor, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                l10n.tr(lesson.quizOptionKeys[index]),
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCompletionStep(AppLocalizations l10n, TrainingLesson lesson) {
    final hasNext =
        lesson.number < TrainingCurriculum.lessons.length;
    final allDone =
        widget.gameState.completedLessonsCount >= widget.gameState.totalTrainingLessons;

    return Container(
      key: const Key('lesson_completed_card'),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: (allDone ? AppColors.gold : AppColors.phosphorGreen)
              .withValues(alpha: 0.65),
        ),
      ),
      child: Column(
        children: [
          Icon(
            allDone
                ? Icons.workspace_premium_rounded
                : Icons.verified_rounded,
            size: 56,
            color: allDone ? AppColors.gold : AppColors.phosphorGreen,
          ),
          const SizedBox(height: 10),
          Text(
            l10n.tr(allDone ? 'edu_graduated_title' : 'edu_lesson_done_title'),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 6),
          Text(
            l10n.tr(lesson.titleKey),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 14,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 16),
          if (_xpEarned > 0 || _coinsEarned > 0)
            Wrap(
              spacing: 10,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                _RewardPill(
                  icon: Icons.bolt_rounded,
                  label: '+$_xpEarned XP',
                  color: AppColors.gold,
                ),
                _RewardPill(
                  icon: Icons.monetization_on_rounded,
                  label: '+$_coinsEarned NP',
                  color: AppColors.amber,
                ),
              ],
            )
          else
            Text(
              l10n.tr('edu_replay_note'),
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.textMuted,
              ),
            ),
          if (_wasFirstCompletion && !_doubledClaimed) ...[
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _loadingAd ? null : _claimDoubleReward,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.gold,
                  side: const BorderSide(color: AppColors.gold),
                ),
                icon: const Icon(Icons.play_circle_outline_rounded),
                label: Text(l10n.tr('edu_double_reward_btn')),
              ),
            ),
          ],
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              key: const Key('lesson_practice_lab_btn'),
              onPressed: _launchPracticeLab,
              icon: const Icon(Icons.science_rounded),
              label: Text(l10n.tr(lesson.practiceBtnKey)),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _openNextLesson,
              icon: Icon(
                  hasNext ? Icons.arrow_forward_rounded : Icons.school_rounded),
              label: Text(
                l10n.tr(hasNext ? 'edu_next_lesson_btn' : 'edu_back_academy_btn'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StepBadge extends StatelessWidget {
  final String stepLabel;
  final Color color;
  final IconData icon;

  const _StepBadge({
    required this.stepLabel,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: color),
          const SizedBox(width: 6),
          Text(
            stepLabel,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _RewardPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _RewardPill({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 16),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontFamily: 'monospace',
              fontSize: 13,
              fontWeight: FontWeight.w900,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
