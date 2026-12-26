import 'dart:math';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../l10n/app_localizations.dart';
import '../models/clinical_models.dart';
import '../services/ad_service.dart';
import '../services/sound_service.dart';
import '../state/game_state.dart';
import '../theme/app_theme.dart';
import '../widgets/ad_banner_slot.dart';
import '../widgets/neuro_waveform_canvas.dart';
import 'shift_summary_screen.dart';

/// Interactive clinical gameplay screen for Modules 2 (Live EEG), 3 (EMG/NCS/EP),
/// 4 (PSG & Lab Safety), and Mixed Board Exam Shift.
class ClinicalQuizScreen extends StatefulWidget {
  final GameState gameState;
  final GameModuleId module;

  const ClinicalQuizScreen({
    super.key,
    required this.gameState,
    required this.module,
  });

  @override
  State<ClinicalQuizScreen> createState() => _ClinicalQuizScreenState();
}

class _ClinicalQuizScreenState extends State<ClinicalQuizScreen> {
  late final List<ShuffledQuestion> _questions;
  final List<ShiftReviewItem> _reviewItems = [];
  int _index = 0;
  int _correct = 0;
  int _streak = 0;
  int _bestStreak = 0;
  int _xpEarned = 0;
  int _freeHintsLeft = 1;
  bool _hintRevealed = false;
  final Set<int> _eliminatedOptions = {};
  int? _selectedOptionIndex;
  bool _answered = false;
  bool _lifelineBusy = false;

  @override
  void initState() {
    super.initState();
    if (widget.module == GameModuleId.dailyChallenge) {
      _questions = ClinicalDataBank.buildDailyShift();
    } else {
      final count = widget.module == GameModuleId.examShift ? 10 : 8;
      _questions = ClinicalDataBank.buildShift(widget.module, count: count);
    }
  }

  ShuffledQuestion get _current => _questions[_index];

  double get _comboMultiplier {
    if (_streak >= 5) return 2.5;
    if (_streak >= 3) return 2.0;
    if (_streak >= 2) return 1.5;
    return 1.0;
  }

  String _titleKeyFor(GameModuleId id) {
    switch (id) {
      case GameModuleId.eegLab:
        return 'mod_eeg_short';
      case GameModuleId.emgNcs:
        return 'mod_emg_short';
      case GameModuleId.psgSafety:
        return 'mod_psg_short';
      case GameModuleId.epIonm:
        return 'mod_ep_short';
      case GameModuleId.examShift:
        return 'home_exam_banner_title';
      case GameModuleId.dailyChallenge:
        return 'daily_title';
      case GameModuleId.tenTwenty:
        return 'mod_ten_twenty_short';
    }
  }

  Future<void> _unlockHint() async {
    if (_hintRevealed || _answered || _lifelineBusy) return;
    if (_freeHintsLeft > 0) {
      SoundService.instance.playClick();
      setState(() {
        _freeHintsLeft--;
        _hintRevealed = true;
      });
      return;
    }

    setState(() => _lifelineBusy = true);
    final startIndex = _index;
    try {
      final rewarded = await AdService.instance.showRewardedAd(context);
      if (rewarded && mounted && _index == startIndex && !_answered) {
        SoundService.instance.playLifeline();
        setState(() => _hintRevealed = true);
      }
    } finally {
      if (mounted) {
        setState(() => _lifelineBusy = false);
      } else {
        _lifelineBusy = false;
      }
    }
  }

  /// Clinical 50:50 Lifeline: consumes 1 stored kit or 25 NP Coins first,
  /// with optional policy-safe Rewarded Ad fallback when depleted.
  Future<void> _useFiftyFifty() async {
    if (_answered || _eliminatedOptions.isNotEmpty || _lifelineBusy) return;
    setState(() => _lifelineBusy = true);
    final startIndex = _index;
    try {
      bool granted = await widget.gameState.consumeFiftyFifty();
      if (!granted && mounted && _index == startIndex && !_answered) {
        granted = await AdService.instance.showRewardedAd(context);
      }
      if (granted && mounted && _index == startIndex && !_answered) {
        SoundService.instance.playLifeline();
        final wrongIndices = List<int>.generate(
          _current.shuffledOptionKeys.length,
          (i) => i,
        )..remove(_current.correctShuffledIndex);
        wrongIndices.shuffle(Random());
        setState(() {
          _eliminatedOptions.addAll(wrongIndices.take(2));
        });
      }
    } finally {
      if (mounted) {
        setState(() => _lifelineBusy = false);
      } else {
        _lifelineBusy = false;
      }
    }
  }

  Future<void> _selectOption(int idx) async {
    if (_answered) return;
    final isCorrect = idx == _current.correctShuffledIndex;

    if (isCorrect) {
      SoundService.instance.playCorrect(fever: _streak + 1 >= 3);
    } else {
      SoundService.instance.playWrong();
    }

    if (widget.gameState.hapticsEnabled) {
      if (isCorrect) {
        HapticFeedback.lightImpact();
      } else {
        HapticFeedback.heavyImpact();
      }
    }

    final l10n = AppLocalizations.of(context);
    _reviewItems.add(
      ShiftReviewItem(
        title: _current.question.resolveText(l10n, _current.question.promptKey),
        userAnswer: _current.question
            .resolveText(l10n, _current.shuffledOptionKeys[idx]),
        correctAnswer: _current.question.resolveText(
            l10n, _current.shuffledOptionKeys[_current.correctShuffledIndex]),
        explanation: _current.question
            .resolveText(l10n, _current.question.explanationKey),
        isCorrect: isCorrect,
      ),
    );

    setState(() {
      _selectedOptionIndex = idx;
      _answered = true;
      if (isCorrect) {
        _correct++;
        _streak++;
        _bestStreak = max(_bestStreak, _streak);
        final baseXp = widget.module == GameModuleId.examShift ? 30 : 25;
        _xpEarned += (baseXp * _comboMultiplier).round();
      } else {
        _streak = 0;
      }
    });

    if (!isCorrect) {
      await widget.gameState.recordMissedQuestion(_current.question.id);
      await widget.gameState.spendHeart();
      if (mounted &&
          !widget.gameState.hasUnlimitedHearts &&
          widget.gameState.hearts == 0) {
        await _promptOutOfHearts();
      }
    } else if (widget.gameState.mistakeQuestionIds
        .contains(_current.question.id)) {
      await widget.gameState.clearMissedQuestion(_current.question.id);
    }
  }

  Future<void> _promptOutOfHearts() async {
    final l10n = AppLocalizations.of(context);
    final watchAd = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.border),
        ),
        title: Row(
          children: [
            const Icon(Icons.favorite_border, color: AppColors.coral),
            const SizedBox(width: 8),
            Expanded(child: Text(l10n.tr('game_out_of_hearts_title'))),
          ],
        ),
        content: Text(
          l10n.tr('game_out_of_hearts_desc'),
          style: const TextStyle(color: AppColors.textSecondary, height: 1.45),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.tr('game_end_shift_now')),
          ),
          ElevatedButton.icon(
            onPressed: () => Navigator.of(ctx).pop(true),
            icon: const Icon(Icons.play_circle_fill, size: 18),
            label: Text(l10n.tr('game_watch_ad_refill')),
          ),
        ],
      ),
    );

    if (watchAd == true && mounted) {
      final earned = await AdService.instance.showRewardedAd(context);
      if (earned) {
        await widget.gameState.refillHearts();
      } else if (mounted) {
        await _finishShift();
      }
    } else if (mounted) {
      await _finishShift();
    }
  }

  Future<void> _nextCase() async {
    if (!_answered) return;
    if (_index + 1 >= _questions.length) {
      await _finishShift();
      return;
    }
    SoundService.instance.playClick();
    setState(() {
      _index++;
      _selectedOptionIndex = null;
      _answered = false;
      _hintRevealed = false;
      _eliminatedOptions.clear();
    });
  }

  bool _finishing = false;

  Future<void> _finishShift() async {
    if (_finishing) return;
    _finishing = true;
    final answeredCount = _answered ? _index + 1 : _index;
    final total = max(1, answeredCount);
    final shouldShowInterstitial = await widget.gameState.recordShiftResult(
      module: widget.module,
      totalQuestions: total,
      correctAnswers: _correct,
      earnedXp: _xpEarned,
      sessionBestStreak: _bestStreak,
    );

    if (shouldShowInterstitial && mounted) {
      await AdService.instance.showInterstitialIfEligible();
    }

    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => ShiftSummaryScreen(
          gameState: widget.gameState,
          module: widget.module,
          totalQuestions: total,
          correctAnswers: _correct,
          earnedXp: _xpEarned,
          bestStreak: _bestStreak,
          reviewItems: _reviewItems,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final q = _current.question;
    final isCorrect = _selectedOptionIndex == _current.correctShuffledIndex;

    return ListenableBuilder(
      listenable: widget.gameState,
      builder: (context, _) {
        return Scaffold(
          bottomNavigationBar: const SafeArea(top: false, child: AdBannerSlot()),
          appBar: AppBar(
            title: Text(l10n.tr(_titleKeyFor(widget.module))),
            actions: [
              // NP Coins counter
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 10),
                child: Row(
                  children: [
                    const Icon(Icons.monetization_on_rounded,
                        color: AppColors.gold, size: 17),
                    const SizedBox(width: 3),
                    Text(
                      '${widget.gameState.clinicalCoins}',
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontWeight: FontWeight.w800,
                        color: AppColors.gold,
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 14),
                child: Row(
                  children: [
                    Icon(
                      Icons.favorite,
                      color: widget.gameState.hasUnlimitedHearts
                          ? AppColors.gold
                          : AppColors.coral,
                      size: 18,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      widget.gameState.hasUnlimitedHearts
                          ? '∞'
                          : '${widget.gameState.hearts}',
                      style: TextStyle(
                        fontFamily: 'monospace',
                        fontWeight: FontWeight.w800,
                        color: widget.gameState.hasUnlimitedHearts
                            ? AppColors.gold
                            : null,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 20),
              children: [
                // Shift progress bar + Combo Fever & Active 2x XP Booster
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      l10n.tr('game_question_progress', {
                        'current': '${_index + 1}',
                        'total': '${_questions.length}',
                      }),
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (_streak >= 2)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: (_streak >= 3
                                  ? AppColors.coral
                                  : AppColors.amber)
                              .withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(8),
                          border: _streak >= 3
                              ? Border.all(
                                  color: AppColors.coral.withValues(alpha: 0.7),
                                )
                              : null,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (_streak >= 3) ...[
                              const Icon(Icons.local_fire_department_rounded,
                                  size: 13, color: AppColors.coral),
                              const SizedBox(width: 3),
                            ],
                            Text(
                              _streak >= 3
                                  ? l10n.tr('game_fever_streak', {
                                      'mult':
                                          _comboMultiplier.toStringAsFixed(1),
                                    })
                                  : l10n.tr('game_streak', {
                                      'mult':
                                          _comboMultiplier.toStringAsFixed(1),
                                    }),
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: _streak >= 3
                                    ? AppColors.coral
                                    : AppColors.amber,
                              ),
                            ),
                          ],
                        ),
                      ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (widget.gameState.hasActiveXpBooster) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.phosphorGreen
                                  .withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Text(
                              '2× XP',
                              style: TextStyle(
                                fontFamily: 'monospace',
                                fontSize: 10,
                                fontWeight: FontWeight.w900,
                                color: AppColors.phosphorGreen,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                        ],
                        Text(
                          '+$_xpEarned XP',
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            fontWeight: FontWeight.w700,
                            color: AppColors.teal,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: (_index + (_answered ? 1 : 0)) / _questions.length,
                    backgroundColor: AppColors.surfaceElevated,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      _streak >= 3 ? AppColors.coral : AppColors.teal,
                    ),
                    minHeight: 6,
                  ),
                ),
                const SizedBox(height: 12),

                // Live animated neurodiagnostic monitor
                NeuroWaveformMonitor(
                  visual: q.visual,
                  readoutTag: q.readoutTag,
                  height: 186,
                ),
                const SizedBox(height: 12),

                // Clinical prompt card
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        q.resolveText(l10n, q.promptKey),
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                          height: 1.42,
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (_hintRevealed)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.amber.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: AppColors.amber.withValues(alpha: 0.45),
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(Icons.lightbulb_outline,
                                  color: AppColors.amber, size: 17),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  q.resolveText(l10n, q.hintKey),
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    color: AppColors.amber,
                                    height: 1.35,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        )
                      else if (!_answered)
                        Align(
                          alignment: AlignmentDirectional.centerEnd,
                          child: Wrap(
                            alignment: WrapAlignment.end,
                            spacing: 4,
                            runSpacing: 2,
                            children: [
                              if (_eliminatedOptions.isEmpty)
                                TextButton.icon(
                                  key: const Key('quiz_fifty_fifty_btn'),
                                  onPressed:
                                      _lifelineBusy ? null : _useFiftyFifty,
                                  icon: const Icon(Icons.filter_2_rounded,
                                      size: 16, color: AppColors.cyan),
                                  label: Text(
                                    widget.gameState.fiftyFiftyCount > 0
                                        ? '50:50 (${widget.gameState.fiftyFiftyCount})'
                                        : (widget.gameState.clinicalCoins >=
                                                GameState.costDirectFiftyFifty
                                            ? '50:50 (${GameState.costDirectFiftyFifty})'
                                            : l10n.tr('game_fifty_fifty_ad')),
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.cyan,
                                    ),
                                  ),
                                ),
                              TextButton.icon(
                                onPressed: _lifelineBusy ? null : _unlockHint,
                                icon: Icon(
                                  _freeHintsLeft > 0
                                      ? Icons.lightbulb_outline
                                      : Icons.play_circle_outline,
                                  size: 16,
                                  color: AppColors.amber,
                                ),
                                label: Text(
                                  _freeHintsLeft > 0
                                      ? '${l10n.tr('game_hint_free')} ($_freeHintsLeft)'
                                      : l10n.tr('game_hint_ad'),
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.amber,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // Options list
                ...List.generate(_current.shuffledOptionKeys.length, (i) {
                  final optKey = _current.shuffledOptionKeys[i];
                  final isSelected = _selectedOptionIndex == i;
                  final isRightOption = i == _current.correctShuffledIndex;
                  final isEliminated = _eliminatedOptions.contains(i);

                  Color border = AppColors.border;
                  Color bg = AppColors.surface;
                  Color badgeColor = AppColors.surfaceElevated;
                  Color textColor =
                      isEliminated ? AppColors.textMuted : AppColors.textPrimary;

                  if (_answered) {
                    if (isRightOption) {
                      border = AppColors.phosphorGreen;
                      bg = AppColors.phosphorGreen.withValues(alpha: 0.14);
                      badgeColor = AppColors.phosphorGreen;
                    } else if (isSelected) {
                      border = AppColors.coral;
                      bg = AppColors.coral.withValues(alpha: 0.14);
                      badgeColor = AppColors.coral;
                    } else {
                      textColor = AppColors.textMuted;
                    }
                  } else if (isEliminated) {
                    bg = AppColors.bg;
                  }

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: InkWell(
                      onTap: (_answered || isEliminated)
                          ? null
                          : () => _selectOption(i),
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 13),
                        decoration: BoxDecoration(
                          color: bg,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: border,
                            width: (_answered && (isRightOption || isSelected))
                                ? 1.8
                                : 1.1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 26,
                              height: 26,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: badgeColor,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                String.fromCharCode(65 + i),
                                style: TextStyle(
                                  fontFamily: 'monospace',
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12,
                                  color: _answered &&
                                          (isRightOption || isSelected)
                                      ? const Color(0xFF041418)
                                      : AppColors.textSecondary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                q.resolveText(l10n, optKey),
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: textColor,
                                  decoration: isEliminated
                                      ? TextDecoration.lineThrough
                                      : TextDecoration.none,
                                  height: 1.32,
                                ),
                              ),
                            ),
                            if (_answered && isRightOption)
                              const Icon(Icons.check_circle,
                                  color: AppColors.phosphorGreen, size: 20),
                            if (_answered && isSelected && !isRightOption)
                              const Icon(Icons.cancel,
                                  color: AppColors.coral, size: 20),
                          ],
                        ),
                      ),
                    ),
                  );
                }),

                // Clinical explanation card after answering
                if (_answered) ...[
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceElevated,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isCorrect
                            ? AppColors.phosphorGreen
                            : AppColors.coral,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              isCorrect ? Icons.verified : Icons.info_outline,
                              color: isCorrect
                                  ? AppColors.phosphorGreen
                                  : AppColors.coral,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              isCorrect
                                  ? l10n.tr('game_correct')
                                  : l10n.tr('game_wrong'),
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 14,
                                color: isCorrect
                                    ? AppColors.phosphorGreen
                                    : AppColors.coral,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          q.resolveText(l10n, q.explanationKey),
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                            height: 1.45,
                          ),
                        ),
                        const SizedBox(height: 14),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: _nextCase,
                            child: Text(
                              _index + 1 >= _questions.length
                                  ? l10n.tr('game_finish_shift')
                                  : l10n.tr('game_next_case'),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
