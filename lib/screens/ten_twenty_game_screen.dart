import 'dart:math';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../l10n/app_localizations.dart';
import '../models/clinical_models.dart';
import '../services/ad_service.dart';
import '../services/sound_service.dart';
import '../state/game_state.dart';
import '../theme/app_theme.dart';
import '../widgets/ten_twenty_head_canvas.dart';
import 'shift_summary_screen.dart';

/// Interactive Module 1: International 10-20 Scalp Electrode Placement Lab.
class TenTwentyGameScreen extends StatefulWidget {
  final GameState gameState;

  const TenTwentyGameScreen({super.key, required this.gameState});

  @override
  State<TenTwentyGameScreen> createState() => _TenTwentyGameScreenState();
}

class _TenTwentyGameScreenState extends State<TenTwentyGameScreen> {
  late final List<ElectrodeNode> _targets;
  final List<ShiftReviewItem> _reviewItems = [];
  int _index = 0;
  int _correct = 0;
  int _streak = 0;
  int _bestStreak = 0;
  int _xpEarned = 0;
  String? _selectedId;
  bool _answered = false;
  bool _showLabels = true;
  bool _showClueMode = false;

  @override
  void initState() {
    super.initState();
    _targets = ClinicalDataBank.build1020Shift(count: 10);
    _showLabels = !widget.gameState.hide1020Labels;
  }

  ElectrodeNode get _currentTarget => _targets[_index];

  double get _comboMultiplier {
    if (_streak >= 6) return 2.5;
    if (_streak >= 4) return 2.0;
    if (_streak >= 2) return 1.5;
    return 1.0;
  }

  Future<void> _onTapElectrode(ElectrodeNode tapped) async {
    if (_answered) return;
    final isHit = tapped.id == _currentTarget.id;

    if (isHit) {
      SoundService.instance.playCorrect(fever: _streak + 1 >= 3);
    } else {
      SoundService.instance.playWrong();
    }

    if (widget.gameState.hapticsEnabled) {
      if (isHit) {
        HapticFeedback.lightImpact();
      } else {
        HapticFeedback.heavyImpact();
      }
    }

    final l10n = AppLocalizations.of(context);
    _reviewItems.add(
      ShiftReviewItem(
        title: '${_currentTarget.label} — ${l10n.tr(_currentTarget.clueKey)}',
        userAnswer: tapped.label,
        correctAnswer: _currentTarget.label,
        explanation: l10n.tr(_currentTarget.pearlKey),
        isCorrect: isHit,
      ),
    );

    setState(() {
      _selectedId = tapped.id;
      _answered = true;
      if (isHit) {
        _correct++;
        _streak++;
        _bestStreak = max(_bestStreak, _streak);
        final proBonus = _showLabels ? 0 : 8;
        _xpEarned += ((20 + proBonus) * _comboMultiplier).round();
      } else {
        _streak = 0;
      }
    });

    if (!isHit) {
      await widget.gameState.spendHeart();
      if (mounted && widget.gameState.hearts == 0) {
        await _promptOutOfHearts();
      }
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

  Future<void> _nextStep() async {
    if (!_answered) return;
    if (_index + 1 >= _targets.length) {
      await _finishShift();
      return;
    }
    setState(() {
      _index++;
      _selectedId = null;
      _answered = false;
      // Alternate between direct target & clinical anatomical clue on higher indices
      _showClueMode = _index >= 4 && _index.isEven;
    });
  }

  bool _finishing = false;

  Future<void> _finishShift() async {
    if (_finishing) return;
    _finishing = true;
    final answeredCount = _answered ? _index + 1 : _index;
    final total = max(1, answeredCount);
    final shouldShowInterstitial = await widget.gameState.recordShiftResult(
      module: GameModuleId.tenTwenty,
      totalQuestions: total,
      correctAnswers: _correct,
      earnedXp: _xpEarned,
      sessionBestStreak: _bestStreak,
    );

    if (shouldShowInterstitial) {
      await AdService.instance.showInterstitialIfEligible();
    }

    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => ShiftSummaryScreen(
          gameState: widget.gameState,
          module: GameModuleId.tenTwenty,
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
    final target = _currentTarget;
    final isHit = _selectedId == target.id;

    return ListenableBuilder(
      listenable: widget.gameState,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(
            title: Text(l10n.tr('mod_ten_twenty_short')),
            actions: [
              // Hearts indicator
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 12),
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
                        fontWeight: FontWeight.w800,
                        fontFamily: 'monospace',
                        color: widget.gameState.hasUnlimitedHearts
                            ? AppColors.gold
                            : null,
                      ),
                    ),
                  ],
                ),
              ),
              TextButton.icon(
                onPressed: () => setState(() => _showLabels = !_showLabels),
                icon: Icon(
                  _showLabels ? Icons.visibility : Icons.visibility_off,
                  size: 16,
                  color: _showLabels ? AppColors.cyan : AppColors.amber,
                ),
                label: Text(
                  _showLabels
                      ? l10n.tr('game_labels_visible')
                      : l10n.tr('game_labels_hidden'),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: _showLabels ? AppColors.cyan : AppColors.amber,
                  ),
                ),
              ),
            ],
          ),
          body: SafeArea(
            child: Column(
              children: [
                // Progress & Combo header
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  child: Column(
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            l10n.tr('game_question_progress', {
                              'current': '${_index + 1}',
                              'total': '${_targets.length}',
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
                                color: AppColors.amber.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                l10n.tr('game_streak', {
                                  'mult': _comboMultiplier.toStringAsFixed(1),
                                }),
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.amber,
                                ),
                              ),
                            ),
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
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: (_index + (_answered ? 1 : 0)) /
                              _targets.length,
                          backgroundColor: AppColors.surfaceElevated,
                          valueColor: const AlwaysStoppedAnimation<Color>(
                              AppColors.teal),
                          minHeight: 6,
                        ),
                      ),
                    ],
                  ),
                ),

                // Target prompt card
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: _answered
                            ? (isHit ? AppColors.phosphorGreen : AppColors.coral)
                            : AppColors.border,
                        width: 1.3,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                _showClueMode
                                    ? l10n.tr('game_target_clue')
                                    : l10n.tr('game_target_electrode'),
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            if (!_showClueMode) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 4),
                                decoration: BoxDecoration(
                                  color: AppColors.teal.withValues(alpha: 0.18),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  target.altLabel != null
                                      ? '${target.label} (${target.altLabel})'
                                      : target.label,
                                  textDirection: TextDirection.ltr,
                                  style: const TextStyle(
                                    fontFamily: 'monospace',
                                    fontSize: 18,
                                    fontWeight: FontWeight.w900,
                                    color: AppColors.teal,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _showClueMode
                              ? l10n.tr(target.clueKey)
                              : l10n.tr('game_tap_electrode'),
                          style: const TextStyle(
                            fontSize: 13.5,
                            color: AppColors.textPrimary,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Compact Cortical Lobe & Odd/Even Hemisphere Legend
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 10,
                    runSpacing: 4,
                    children: [
                      _LobeLegendChip(
                        color: AppColors.teal,
                        label: l10n.tr('lobe_frontal'),
                      ),
                      _LobeLegendChip(
                        color: AppColors.cyan,
                        label: l10n.tr('lobe_temporal'),
                      ),
                      _LobeLegendChip(
                        color: AppColors.phosphorGreen,
                        label: l10n.tr('lobe_occipital'),
                      ),
                      _LobeLegendChip(
                        color: const Color(0xFF60A5FA),
                        label: l10n.tr('lobe_hemisphere_rule'),
                      ),
                    ],
                  ),
                ),

                // Interactive 10-20 Head Canvas
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: TenTwentyHeadMap(
                      electrodes: ClinicalDataBank.electrodes1020,
                      showLabels: _showLabels,
                      selectedId: _selectedId,
                      revealedTargetId: _answered ? target.id : null,
                      locked: _answered,
                      onElectrodeTap: _onTapElectrode,
                    ),
                  ),
                ),

                // Feedback & Clinical Pearl drawer (scrollable on compact/XL displays)
                if (_answered)
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 220),
                    child: Container(
                      width: double.infinity,
                      margin: const EdgeInsets.fromLTRB(16, 4, 16, 14),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceElevated,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color:
                              isHit ? AppColors.phosphorGreen : AppColors.coral,
                        ),
                      ),
                      child: SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  isHit ? Icons.check_circle : Icons.cancel,
                                  color: isHit
                                      ? AppColors.phosphorGreen
                                      : AppColors.coral,
                                  size: 20,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    isHit
                                        ? l10n.tr('game_exact_hit',
                                            {'target': target.label})
                                        : l10n.tr('game_you_tapped', {
                                            'selected': ClinicalDataBank
                                                .electrodes1020
                                                .firstWhere(
                                                    (e) => e.id == _selectedId)
                                                .label,
                                            'target': target.label,
                                          }),
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13.5,
                                      color: isHit
                                          ? AppColors.phosphorGreen
                                          : AppColors.coral,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              l10n.tr(target.pearlKey),
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: AppColors.textSecondary,
                                height: 1.38,
                              ),
                            ),
                            const SizedBox(height: 10),
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton(
                                onPressed: _nextStep,
                                child: Text(
                                  _index + 1 >= _targets.length
                                      ? l10n.tr('game_finish_shift')
                                      : l10n.tr('game_next_case'),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _LobeLegendChip extends StatelessWidget {
  final Color color;
  final String label;

  const _LobeLegendChip({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}
