import 'dart:math';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../l10n/app_localizations.dart';
import '../models/clinical_models.dart';
import '../services/ad_service.dart';
import '../services/sound_service.dart';
import '../state/game_state.dart';
import '../theme/app_theme.dart';
import '../widgets/ad_banner_slot.dart';
import 'shift_summary_screen.dart';

/// Pure ACNS bipolar polarity engine for the Left Parasagittal Double Banana chain.
class BipolarChainPolarity {
  static const List<String> electrodes = ['Fp1', 'F3', 'C3', 'P3', 'O1'];
  static const List<String> channels = ['Fp1-F3', 'F3-C3', 'C3-P3', 'P3-O1'];
  static const List<String> explanationKeys = [
    'montage_exp_fp1',
    'montage_exp_f3',
    'montage_exp_c3',
    'montage_exp_p3',
    'montage_exp_o1',
  ];

  /// Computes normalized pen deflection (+1.0 = UPWARD, -1.0 = DOWNWARD, 0.0 = flat)
  /// for channel [channelIndex] when a NEGATIVE spike peaks at [focusElectrodeIndex].
  /// Follows ACNS rule: Input 1 negative -> UPWARD; Input 2 negative -> DOWNWARD.
  static double channelDeflection({
    required int channelIndex,
    required int focusElectrodeIndex,
  }) {
    final vG1 = channelIndex == focusElectrodeIndex ? -1.0 : 0.0;
    final vG2 = (channelIndex + 1) == focusElectrodeIndex ? -1.0 : 0.0;
    return -(vG1 - vG2);
  }
}

/// Interactive Bipolar Phase Reversal & Polarity Localization Lab.
class MontageLabScreen extends StatefulWidget {
  final GameState gameState;

  const MontageLabScreen({super.key, required this.gameState});

  @override
  State<MontageLabScreen> createState() => _MontageLabScreenState();
}

class _MontageLabScreenState extends State<MontageLabScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final List<int> _rounds;
  final List<ShiftReviewItem> _reviewItems = [];

  int _roundIndex = 0;
  int _correct = 0;
  int _streak = 0;
  int _bestStreak = 0;
  int _xpEarned = 0;
  int? _selectedElectrodeIdx;
  bool _answered = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();

    // 8 randomized spikes covering all 5 electrodes including end-of-chain cases
    final rng = Random();
    final base = [0, 1, 2, 3, 4, 1, 2, 3]..shuffle(rng);
    _rounds = base;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  int get _currentFocusIdx => _rounds[_roundIndex];

  void _selectElectrode(int idx) {
    if (_answered) return;
    final isCorrect = idx == _currentFocusIdx;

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
    final selectedName = BipolarChainPolarity.electrodes[idx];
    final correctName = BipolarChainPolarity.electrodes[_currentFocusIdx];

    _reviewItems.add(
      ShiftReviewItem(
        title:
            '${l10n.tr('montage_round', {'current': '${_roundIndex + 1}', 'total': '${_rounds.length}'})} — $correctName',
        userAnswer: selectedName,
        correctAnswer: correctName,
        explanation:
            l10n.tr(BipolarChainPolarity.explanationKeys[_currentFocusIdx]),
        isCorrect: isCorrect,
      ),
    );

    setState(() {
      _selectedElectrodeIdx = idx;
      _answered = true;
      if (isCorrect) {
        _correct++;
        _streak++;
        _bestStreak = max(_bestStreak, _streak);
        _xpEarned += 25 + (_streak >= 3 ? 10 : 0);
      } else {
        _streak = 0;
      }
    });
  }

  bool _finishing = false;

  Future<void> _nextOrFinish() async {
    if (!_answered) return;
    if (_roundIndex + 1 < _rounds.length) {
      SoundService.instance.playClick();
      setState(() {
        _roundIndex++;
        _selectedElectrodeIdx = null;
        _answered = false;
      });
      return;
    }

    if (_finishing) return;
    _finishing = true;
    final shouldShowInterstitial = await widget.gameState.recordShiftResult(
      module: GameModuleId.eegLab,
      totalQuestions: _rounds.length,
      correctAnswers: _correct,
      earnedXp: _xpEarned,
      sessionBestStreak: _bestStreak,
    );
    await widget.gameState.markLabSessionCompleted();
    if (shouldShowInterstitial) {
      await AdService.instance.showInterstitialIfEligible();
    }

    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => ShiftSummaryScreen(
          gameState: widget.gameState,
          module: GameModuleId.eegLab,
          totalQuestions: _rounds.length,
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
    final focusName = BipolarChainPolarity.electrodes[_currentFocusIdx];
    final isHit = _selectedElectrodeIdx == _currentFocusIdx;

    return Scaffold(
      bottomNavigationBar: const SafeArea(top: false, child: AdBannerSlot()),
      appBar: AppBar(
        title: Text(l10n.tr('montage_title')),
        actions: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 14),
            child: Center(
              child: Text(
                '+$_xpEarned XP',
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontWeight: FontWeight.w800,
                  color: AppColors.teal,
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            // Progress header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  l10n.tr('montage_round', {
                    'current': '${_roundIndex + 1}',
                    'total': '${_rounds.length}',
                  }),
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textSecondary,
                  ),
                ),
                Text(
                  '$_correct / ${_roundIndex + (_answered ? 1 : 0)}',
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.phosphorGreen,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: (_roundIndex + (_answered ? 1 : 0)) / _rounds.length,
                minHeight: 6,
                backgroundColor: AppColors.surfaceElevated,
                valueColor: const AlwaysStoppedAnimation<Color>(AppColors.cyan),
              ),
            ),
            const SizedBox(height: 12),

            // Polarity reference banner
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.cyan.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
                border:
                    Border.all(color: AppColors.cyan.withValues(alpha: 0.45)),
              ),
              child: Text(
                l10n.tr('montage_rule_chip'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.cyan,
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Live 4-channel Double Banana oscilloscope
            Container(
              height: 224,
              decoration: BoxDecoration(
                color: const Color(0xFF070E18),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border, width: 1.2),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(15),
                child: AnimatedBuilder(
                  animation: _controller,
                  builder: (context, _) {
                    return CustomPaint(
                      size: Size.infinite,
                      painter: _BipolarChainPainter(
                        phase: _controller.value,
                        focusElectrodeIdx: _currentFocusIdx,
                        revealFocus: _answered,
                      ),
                    );
                  },
                ),
              ),
            ),
            const SizedBox(height: 14),

            Text(
              l10n.tr('montage_prompt'),
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 14),

            // 5 Electrode selector buttons (Fp1, F3, C3, P3, O1)
            Row(
              children: List.generate(BipolarChainPolarity.electrodes.length,
                  (idx) {
                final label = BipolarChainPolarity.electrodes[idx];
                final isSelected = _selectedElectrodeIdx == idx;
                final isCorrectTarget = idx == _currentFocusIdx;

                Color bg = AppColors.surface;
                Color border = AppColors.border;
                Color fg = AppColors.textPrimary;

                if (_answered) {
                  if (isCorrectTarget) {
                    bg = AppColors.phosphorGreen.withValues(alpha: 0.2);
                    border = AppColors.phosphorGreen;
                    fg = AppColors.phosphorGreen;
                  } else if (isSelected) {
                    bg = AppColors.coral.withValues(alpha: 0.2);
                    border = AppColors.coral;
                    fg = AppColors.coral;
                  } else {
                    fg = AppColors.textMuted;
                  }
                }

                return Expanded(
                  child: Padding(
                    padding: EdgeInsetsDirectional.only(end: idx < 4 ? 8 : 0),
                    child: InkWell(
                      onTap: _answered ? null : () => _selectElectrode(idx),
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 15),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: bg,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: border,
                            width: _answered && (isCorrectTarget || isSelected)
                                ? 2.0
                                : 1.2,
                          ),
                        ),
                        child: Text(
                          label,
                          style: TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                            color: fg,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),

            if (_answered) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.surfaceElevated,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isHit ? AppColors.phosphorGreen : AppColors.coral,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          isHit ? Icons.check_circle : Icons.cancel,
                          color:
                              isHit ? AppColors.phosphorGreen : AppColors.coral,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            isHit
                                ? l10n.tr('montage_hit',
                                    {'electrode': focusName})
                                : l10n.tr('montage_miss', {
                                    'selected': BipolarChainPolarity
                                        .electrodes[_selectedElectrodeIdx!],
                                    'electrode': focusName,
                                  }),
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                              color: isHit
                                  ? AppColors.phosphorGreen
                                  : AppColors.coral,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      l10n.tr(BipolarChainPolarity
                          .explanationKeys[_currentFocusIdx]),
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _nextOrFinish,
                        child: Text(
                          _roundIndex + 1 >= _rounds.length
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
  }
}

class _BipolarChainPainter extends CustomPainter {
  final double phase;
  final int focusElectrodeIdx;
  final bool revealFocus;

  _BipolarChainPainter({
    required this.phase,
    required this.focusElectrodeIdx,
    required this.revealFocus,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = const Color(0xFF14263B)
      ..strokeWidth = 0.8;
    for (int i = 0; i <= 12; i++) {
      final x = (size.width / 12) * i;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }

    const leftPad = 60.0;
    final traceWidth = size.width - leftPad - 12;
    const chCount = 4;
    final rowH = (size.height - 20) / chCount;
    const twoPi = 2 * pi;

    for (int ch = 0; ch < chCount; ch++) {
      final cy = 10 + rowH * (ch + 0.5);
      final deflection = BipolarChainPolarity.channelDeflection(
        channelIndex: ch,
        focusElectrodeIndex: focusElectrodeIdx,
      );

      final isActive = deflection != 0.0;
      final color = (revealFocus && isActive)
          ? AppColors.amber
          : (ch.isEven ? AppColors.phosphorGreen : AppColors.teal);

      // Channel badge pill with colored accent stripe
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(leftPad / 2 - 1, cy),
            width: leftPad - 6,
            height: 16,
          ),
          const Radius.circular(4),
        ),
        Paint()..color = const Color(0xB30B1626),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(3, cy - 6.5, 2.5, 13),
          const Radius.circular(2),
        ),
        Paint()..color = color,
      );

      // Channel label + direction arrow hint when revealed
      final dirTag = revealFocus && isActive
          ? (deflection > 0 ? ' ↑' : ' ↓')
          : '';
      final tp = TextPainter(
        text: TextSpan(
          text: '${BipolarChainPolarity.channels[ch]}$dirTag',
          style: TextStyle(
            fontFamily: 'monospace',
            fontSize: 9.2,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(8, cy - tp.height / 2));

      // Baseline
      canvas.drawLine(
        Offset(leftPad, cy),
        Offset(size.width - 8, cy),
        Paint()
          ..color = const Color(0xFF1A2A3F)
          ..strokeWidth = 0.7,
      );

      // Signal path
      final path = Path();
      const samples = 220;
      for (int i = 0; i <= samples; i++) {
        final u = i / samples;
        final t = (u + phase) * 3.0;
        final x = leftPad + u * traceWidth;
        final local = t % 1.25;
        final spike = exp(-pow((local - 0.55) / 0.032, 2)) * 0.92 * deflection;
        final bg = 0.14 * sin(twoPi * 9.0 * t + ch * 0.8);
        final y = cy - (spike + bg) * (rowH * 0.42);
        if (i == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }

      // Phosphor glow pass
      canvas.drawPath(
        path,
        Paint()
          ..color = color.withValues(alpha: (revealFocus && isActive) ? 0.45 : 0.30)
          ..style = PaintingStyle.stroke
          ..strokeWidth = (revealFocus && isActive) ? 5.2 : 4.0
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.8),
      );
      // Crisp trace core
      canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = (revealFocus && isActive) ? 2.2 : 1.75,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _BipolarChainPainter old) =>
      old.phase != phase ||
      old.focusElectrodeIdx != focusElectrodeIdx ||
      old.revealFocus != revealFocus;
}
