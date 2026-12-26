import 'dart:async';
import 'dart:math';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../l10n/app_localizations.dart';
import '../models/clinical_models.dart';
import '../services/ad_service.dart';
import '../services/sound_service.dart';
import '../state/game_state.dart';
import '../theme/app_theme.dart';
import '../widgets/neuro_waveform_canvas.dart';
import 'shift_summary_screen.dart';

/// 90-second rapid-fire ICU Stat Blitz arcade mode with +5s/-5s time feedback
/// and opt-in Rewarded Ad (+30s Overtime) monetization.
class BlitzShiftScreen extends StatefulWidget {
  final GameState gameState;

  const BlitzShiftScreen({super.key, required this.gameState});

  @override
  State<BlitzShiftScreen> createState() => _BlitzShiftScreenState();
}

class _BlitzShiftScreenState extends State<BlitzShiftScreen> {
  static const int initialSeconds = 90;

  late List<ShuffledQuestion> _deck;
  final List<ShiftReviewItem> _reviewItems = [];
  Timer? _timer;
  Timer? _advanceTimer;

  int _secondsLeft = initialSeconds;
  int _index = 0;
  int _score = 0;
  int _solved = 0;
  int _correct = 0;
  int _streak = 0;
  int _bestStreak = 0;
  bool _overtimeUsed = false;
  bool _alarmPlayed = false;
  bool _finished = false;
  int? _flashChoiceIdx;
  bool? _flashWasCorrect;

  @override
  void initState() {
    super.initState();
    _deck = ClinicalDataBank.buildShift(
      GameModuleId.examShift,
      count: ClinicalDataBank.allQuestions.length,
    );
    _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _advanceTimer?.cancel();
    super.dispose();
  }

  void _advanceQuestionIndex() {
    _index++;
    if (_index >= _deck.length) {
      _deck = ClinicalDataBank.buildShift(
        GameModuleId.examShift,
        count: ClinicalDataBank.allQuestions.length,
      );
      _index = 0;
    }
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        if (_secondsLeft > 0) _secondsLeft--;
      });
      if (_secondsLeft <= 10 && _secondsLeft > 0 && !_alarmPlayed) {
        _alarmPlayed = true;
        SoundService.instance.playAlarm();
      }
      if (_secondsLeft <= 0) {
        timer.cancel();
        _onTimeUp();
      }
    });
  }

  double get _multiplier {
    if (_streak >= 6) return 3.0;
    if (_streak >= 4) return 2.0;
    if (_streak >= 2) return 1.5;
    return 1.0;
  }

  ShuffledQuestion get _current => _deck[_index % _deck.length];

  void _answer(int idx) {
    if (_finished || _flashChoiceIdx != null) return;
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
      _flashChoiceIdx = idx;
      _flashWasCorrect = isCorrect;
      _solved++;
      if (isCorrect) {
        _correct++;
        _streak++;
        _bestStreak = max(_bestStreak, _streak);
        _score += (25 * _multiplier).round();
        _secondsLeft = min(120, _secondsLeft + 5);
        if (_secondsLeft > 10) _alarmPlayed = false;
        if (widget.gameState.mistakeQuestionIds
            .contains(_current.question.id)) {
          widget.gameState.clearMissedQuestion(_current.question.id);
        }
      } else {
        _streak = 0;
        _secondsLeft = max(0, _secondsLeft - 5);
        if (_secondsLeft <= 10 && _secondsLeft > 0 && !_alarmPlayed) {
          _alarmPlayed = true;
          SoundService.instance.playAlarm();
        }
        widget.gameState.recordMissedQuestion(_current.question.id);
      }
    });

    _advanceTimer?.cancel();
    _advanceTimer = Timer(const Duration(milliseconds: 420), () {
      if (!mounted || _finished) return;
      if (_secondsLeft <= 0) {
        _timer?.cancel();
        _onTimeUp();
        return;
      }
      setState(() {
        _flashChoiceIdx = null;
        _flashWasCorrect = null;
        _advanceQuestionIndex();
      });
    });
  }

  bool _overtimePromptOpen = false;

  Future<void> _onTimeUp() async {
    if (_finished || _overtimePromptOpen) return;
    _timer?.cancel();
    _advanceTimer?.cancel();
    if (!_overtimeUsed && mounted) {
      _overtimePromptOpen = true;
      try {
        final l10n = AppLocalizations.of(context);
        final wantOvertime = await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => AlertDialog(
            backgroundColor: AppColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: const BorderSide(color: AppColors.amber),
            ),
            title: Row(
              children: [
                const Icon(Icons.timer_off_outlined, color: AppColors.amber),
                const SizedBox(width: 8),
                Expanded(child: Text(l10n.tr('blitz_time_up_title'))),
              ],
            ),
            content: Text(
              l10n.tr('blitz_time_up_desc'),
              style:
                  const TextStyle(color: AppColors.textSecondary, height: 1.45),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: Text(l10n.tr('blitz_finish_btn')),
              ),
              ElevatedButton.icon(
                onPressed: () => Navigator.of(ctx).pop(true),
                icon: const Icon(Icons.play_circle_filled, size: 18),
                label: Text(l10n.tr('blitz_overtime_btn')),
              ),
            ],
          ),
        );

        if (wantOvertime == true && mounted) {
          final rewarded = await AdService.instance.showRewardedAd(context);
          if (rewarded && mounted) {
            setState(() {
              _overtimeUsed = true;
              _alarmPlayed = false;
              _secondsLeft = 30;
              if (_flashChoiceIdx != null) {
                _advanceQuestionIndex();
              }
              _flashChoiceIdx = null;
              _flashWasCorrect = null;
            });
            _startTimer();
            return;
          }
        }
      } finally {
        _overtimePromptOpen = false;
      }
    }

    await _finishBlitz();
  }

  Future<void> _finishBlitz() async {
    if (_finished) return;
    _finished = true;
    _timer?.cancel();
    _advanceTimer?.cancel();

    final xpEarned = max(20, _score ~/ 2);
    final shouldShowInterstitial = await widget.gameState.recordBlitzResult(
      score: _score,
      solved: max(1, _solved),
      correct: _correct,
      bestSessionStreak: _bestStreak,
    );
    if (shouldShowInterstitial && mounted) {
      await AdService.instance.showInterstitialIfEligible();
    }

    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => ShiftSummaryScreen(
          gameState: widget.gameState,
          module: GameModuleId.examShift,
          totalQuestions: max(1, _solved),
          correctAnswers: _correct,
          earnedXp: xpEarned,
          bestStreak: _bestStreak,
          reviewItems: _reviewItems,
          requiresHearts: false,
          replayBuilder: (_) => BlitzShiftScreen(gameState: widget.gameState),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final q = _current.question;
    final urgent = _secondsLeft <= 15;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.tr('blitz_title')),
        actions: [
          Container(
            margin: const EdgeInsetsDirectional.only(end: 14, top: 10, bottom: 10),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: (urgent ? AppColors.coral : AppColors.amber)
                  .withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: urgent ? AppColors.coral : AppColors.amber,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.timer_outlined,
                  size: 15,
                  color: urgent ? AppColors.coral : AppColors.amber,
                ),
                const SizedBox(width: 4),
                Text(
                  '${_secondsLeft}s',
                  style: TextStyle(
                    fontFamily: 'monospace',
                    fontWeight: FontWeight.w900,
                    color: urgent ? AppColors.coral : AppColors.amber,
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
            // Score & combo bar (Wrap prevents overflow on 320-360px in TR/DE)
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 4,
              children: [
                Text(
                  '${l10n.tr('blitz_score_label')}: $_score',
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.teal,
                  ),
                ),
                if (_streak >= 2)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.amber.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      l10n.tr('game_streak',
                          {'mult': _multiplier.toStringAsFixed(1)}),
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: AppColors.amber,
                      ),
                    ),
                  ),
                Text(
                  '${l10n.tr('blitz_solved_label')}: $_correct/$_solved',
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: (_secondsLeft / initialSeconds).clamp(0.0, 1.0),
                minHeight: 7,
                backgroundColor: AppColors.surfaceElevated,
                valueColor: AlwaysStoppedAnimation<Color>(
                  urgent ? AppColors.coral : AppColors.amber,
                ),
              ),
            ),
            const SizedBox(height: 12),

            NeuroWaveformMonitor(
              visual: q.visual,
              readoutTag: q.readoutTag,
              height: 174,
            ),
            const SizedBox(height: 12),

            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: Text(
                q.resolveText(l10n, q.promptKey),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  height: 1.4,
                ),
              ),
            ),
            const SizedBox(height: 12),

            ...List.generate(_current.shuffledOptionKeys.length, (i) {
              final isFlashed = _flashChoiceIdx == i;
              final isRight = i == _current.correctShuffledIndex;

              Color bg = AppColors.surface;
              Color border = AppColors.border;
              if (_flashChoiceIdx != null) {
                if (isRight) {
                  bg = AppColors.phosphorGreen.withValues(alpha: 0.18);
                  border = AppColors.phosphorGreen;
                } else if (isFlashed && _flashWasCorrect == false) {
                  bg = AppColors.coral.withValues(alpha: 0.18);
                  border = AppColors.coral;
                }
              }

              return Padding(
                padding: const EdgeInsets.only(bottom: 9),
                child: InkWell(
                  onTap: () => _answer(i),
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 13),
                    decoration: BoxDecoration(
                      color: bg,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: border, width: 1.3),
                    ),
                    child: Text(
                      q.resolveText(l10n, _current.shuffledOptionKeys[i]),
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}
