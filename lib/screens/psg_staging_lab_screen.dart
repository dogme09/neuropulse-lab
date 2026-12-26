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

enum PsgSleepStage {
  wake('W', 0, AppColors.amber),
  rem('R', 1, AppColors.coral),
  n1('N1', 2, AppColors.cyan),
  n2('N2', 3, AppColors.teal),
  n3('N3', 4, AppColors.phosphorGreen);

  final String code;
  /// Standard AASM Hypnogram Y-level (0 = top Wake, 1 = REM, 2 = N1, 3 = N2, 4 = N3)
  final int hypnoRow;
  final Color color;

  const PsgSleepStage(this.code, this.hypnoRow, this.color);
}

class PsgEpochCase {
  final int epochNumber;
  final String clockTime;
  final PsgSleepStage stage;
  final String clueKey;
  final String explainKey;

  const PsgEpochCase({
    required this.epochNumber,
    required this.clockTime,
    required this.stage,
    required this.clueKey,
    required this.explainKey,
  });
}

class PsgSleepStudyData {
  /// Physiologically accurate overnight AASM sleep cycle (8 key 30-second epochs).
  static const List<PsgEpochCase> overnightEpochs = [
    PsgEpochCase(
      epochNumber: 1,
      clockTime: '22:30',
      stage: PsgSleepStage.wake,
      clueKey: 'psg_lab_clue_w',
      explainKey: 'psg_lab_exp_w',
    ),
    PsgEpochCase(
      epochNumber: 2,
      clockTime: '22:48',
      stage: PsgSleepStage.n1,
      clueKey: 'psg_lab_clue_n1',
      explainKey: 'psg_lab_exp_n1',
    ),
    PsgEpochCase(
      epochNumber: 3,
      clockTime: '23:05',
      stage: PsgSleepStage.n2,
      clueKey: 'psg_lab_clue_n2',
      explainKey: 'psg_lab_exp_n2',
    ),
    PsgEpochCase(
      epochNumber: 4,
      clockTime: '23:32',
      stage: PsgSleepStage.n3,
      clueKey: 'psg_lab_clue_n3',
      explainKey: 'psg_lab_exp_n3',
    ),
    PsgEpochCase(
      epochNumber: 5,
      clockTime: '00:15',
      stage: PsgSleepStage.n2,
      clueKey: 'psg_lab_clue_n2',
      explainKey: 'psg_lab_exp_n2',
    ),
    PsgEpochCase(
      epochNumber: 6,
      clockTime: '00:48',
      stage: PsgSleepStage.rem,
      clueKey: 'psg_lab_clue_rem',
      explainKey: 'psg_lab_exp_rem',
    ),
    PsgEpochCase(
      epochNumber: 7,
      clockTime: '02:10',
      stage: PsgSleepStage.n3,
      clueKey: 'psg_lab_clue_n3',
      explainKey: 'psg_lab_exp_n3',
    ),
    PsgEpochCase(
      epochNumber: 8,
      clockTime: '04:30',
      stage: PsgSleepStage.rem,
      clueKey: 'psg_lab_clue_rem',
      explainKey: 'psg_lab_exp_rem',
    ),
  ];
}

/// Interactive 3-Channel PSG Sleep Staging & Live Overnight Hypnogram Lab.
/// Technicians score 8 overnight 30s epochs (W, N1, N2, N3, REM) using simultaneous
/// EEG (C4-M1), EOG (LOC/ROC), and Chin EMG traces per AASM Scoring Manual rules.
class PsgStagingLabScreen extends StatefulWidget {
  final GameState gameState;

  const PsgStagingLabScreen({super.key, required this.gameState});

  @override
  State<PsgStagingLabScreen> createState() => _PsgStagingLabScreenState();
}

class _PsgStagingLabScreenState extends State<PsgStagingLabScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animController;
  final List<PsgSleepStage> _scoredStages = [];
  final List<bool> _scoredCorrect = [];
  final List<ShiftReviewItem> _reviewItems = [];

  int _index = 0;
  int _correct = 0;
  int _streak = 0;
  int _bestStreak = 0;
  int _earnedXp = 0;
  PsgSleepStage? _selectedStage;
  bool _answered = false;
  bool _hintUnlocked = false;
  bool _loadingAd = false;

  PsgEpochCase get _current => PsgSleepStudyData.overnightEpochs[_index];

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  Future<void> _unlockHintWithAd() async {
    if (_hintUnlocked || _answered || _loadingAd) return;
    setState(() => _loadingAd = true);
    final startIdx = _index;
    try {
      final ok = await AdService.instance.showRewardedAd(context);
      if (ok && mounted && _index == startIdx && !_answered) {
        SoundService.instance.playLifeline();
        setState(() => _hintUnlocked = true);
      }
    } finally {
      if (mounted) {
        setState(() => _loadingAd = false);
      } else {
        _loadingAd = false;
      }
    }
  }

  void _selectStage(PsgSleepStage picked, AppLocalizations l10n) {
    if (_answered) return;
    final isCorrect = picked == _current.stage;

    if (isCorrect) {
      SoundService.instance.playCorrect(fever: _streak + 1 >= 3);
    } else {
      SoundService.instance.playWrong();
    }

    if (widget.gameState.hapticsEnabled) {
      isCorrect ? HapticFeedback.lightImpact() : HapticFeedback.heavyImpact();
    }

    setState(() {
      _selectedStage = picked;
      _answered = true;
      _scoredStages.add(_current.stage);
      _scoredCorrect.add(isCorrect);

      if (isCorrect) {
        _correct++;
        _streak++;
        _bestStreak = max(_bestStreak, _streak);
        _earnedXp += 30 + min(_streak * 5, 25);
      } else {
        _streak = 0;
      }

      _reviewItems.add(
        ShiftReviewItem(
          title: 'Epoch #${_current.epochNumber} (${_current.clockTime})',
          userAnswer: 'Stage ${picked.code}',
          correctAnswer: 'Stage ${_current.stage.code}',
          explanation: l10n.tr(_current.explainKey),
          isCorrect: isCorrect,
        ),
      );
    });
  }

  bool _finishing = false;

  Future<void> _next() async {
    if (!_answered) return;
    if (_index + 1 < PsgSleepStudyData.overnightEpochs.length) {
      SoundService.instance.playClick();
      setState(() {
        _index++;
        _selectedStage = null;
        _answered = false;
        _hintUnlocked = false;
      });
      return;
    }

    if (_finishing) return;
    _finishing = true;
    final total = PsgSleepStudyData.overnightEpochs.length;
    final showInterstitial = await widget.gameState.recordShiftResult(
      module: GameModuleId.psgSafety,
      totalQuestions: total,
      correctAnswers: _correct,
      earnedXp: _earnedXp,
      sessionBestStreak: _bestStreak,
    );
    await widget.gameState.markLabSessionCompleted();
    if (_correct >= 6) {
      await widget.gameState.unlockBadge('badge_psg_scorer');
    }

    if (showInterstitial && mounted) {
      await AdService.instance.showInterstitialIfEligible();
    }

    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => ShiftSummaryScreen(
          gameState: widget.gameState,
          module: GameModuleId.psgSafety,
          totalQuestions: total,
          correctAnswers: _correct,
          earnedXp: _earnedXp,
          bestStreak: _bestStreak,
          reviewItems: _reviewItems,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final total = PsgSleepStudyData.overnightEpochs.length;

    return Scaffold(
      bottomNavigationBar: const SafeArea(top: false, child: AdBannerSlot()),
      appBar: AppBar(
        title: Text(l10n.tr('psg_lab_title')),
        actions: [
          Center(
            child: Padding(
              padding: const EdgeInsetsDirectional.only(end: 14),
              child: Text(
                '${_index + 1}/$total',
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: AppColors.cyan,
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
            // Live Overnight Hypnogram Chart
            Container(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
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
                          l10n.tr('psg_lab_hypnogram_title'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: AppColors.teal,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${l10n.tr('psg_lab_epoch_time', {'time': _current.clockTime})} • 30s',
                        style: const TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 82,
                    width: double.infinity,
                    child: CustomPaint(
                      painter: _HypnogramPainter(
                        totalEpochs: total,
                        currentIndex: _index,
                        scoredStages:
                            List<PsgSleepStage>.unmodifiable(_scoredStages),
                        scoredCorrect: List<bool>.unmodifiable(_scoredCorrect),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Live 3-Channel PSG Monitor (EEG C4-M1 + EOG + Chin EMG)
            Container(
              height: 196,
              decoration: BoxDecoration(
                color: const Color(0xFF060C14),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border, width: 1.3),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(15),
                child: AnimatedBuilder(
                  animation: _animController,
                  builder: (_, _) => CustomPaint(
                    painter: _PsgEpochWaveformPainter(
                      stage: _current.stage,
                      phase: _animController.value,
                    ),
                    size: Size.infinite,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Prompt & Optional AASM Cue (Rewarded Ad)
            Wrap(
              spacing: 8,
              runSpacing: 4,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  l10n.tr('psg_lab_prompt'),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (!_answered && !_hintUnlocked)
                  TextButton.icon(
                    onPressed: _loadingAd ? null : _unlockHintWithAd,
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    icon: const Icon(Icons.lightbulb_outline,
                        size: 16, color: AppColors.amber),
                    label: Text(
                      l10n.tr('psg_lab_hint_ad'),
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.amber,
                      ),
                    ),
                  ),
              ],
            ),

            if (_hintUnlocked)
              Container(
                margin: const EdgeInsets.only(top: 6, bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.amber.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                  border:
                      Border.all(color: AppColors.amber.withValues(alpha: 0.5)),
                ),
                child: Text(
                  l10n.tr(_current.clueKey),
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.amber,
                    fontWeight: FontWeight.w600,
                    height: 1.35,
                  ),
                ),
              ),

            const SizedBox(height: 8),

            // 5 AASM Sleep Stage Scoring Buttons (W, N1, N2, N3, REM)
            LayoutBuilder(
              builder: (context, constraints) {
                final tileW =
                    ((constraints.maxWidth - 16) / 3).floorToDouble().clamp(88.0, 220.0);
                return Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: PsgSleepStage.values.map((st) {
                    final isPicked = _selectedStage == st;
                    final isTrue = _current.stage == st;
                    Color border = AppColors.border;
                    Color bg = AppColors.surface;
                    if (_answered) {
                      if (isTrue) {
                        border = AppColors.phosphorGreen;
                        bg = AppColors.phosphorGreen.withValues(alpha: 0.16);
                      } else if (isPicked) {
                        border = AppColors.coral;
                        bg = AppColors.coral.withValues(alpha: 0.16);
                      }
                    } else {
                      border = st.color.withValues(alpha: 0.5);
                    }

                    return SizedBox(
                      width: tileW,
                      child: InkWell(
                        onTap: _answered ? null : () => _selectStage(st, l10n),
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 13),
                          decoration: BoxDecoration(
                            color: bg,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: border, width: 1.3),
                          ),
                          child: Column(
                            children: [
                              Text(
                                st.code,
                                style: TextStyle(
                                  fontFamily: 'monospace',
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                  color: _answered && isTrue
                                      ? AppColors.phosphorGreen
                                      : st.color,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                l10n.tr('psg_stage_${st.name}'),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                );
              },
            ),

            // Feedback Pearl Card
            if (_answered) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: (_selectedStage == _current.stage
                          ? AppColors.phosphorGreen
                          : AppColors.coral)
                      .withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: _selectedStage == _current.stage
                        ? AppColors.phosphorGreen
                        : AppColors.coral,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _selectedStage == _current.stage
                          ? l10n.tr('game_correct')
                          : '${l10n.tr('game_wrong')} (${_current.stage.code})',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: _selectedStage == _current.stage
                            ? AppColors.phosphorGreen
                            : AppColors.coral,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      l10n.tr(_current.explainKey),
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textPrimary,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _next,
                  icon: const Icon(Icons.arrow_forward_rounded),
                  label: Text(
                    _index + 1 < total
                        ? l10n.tr('game_next_case')
                        : l10n.tr('game_finish_shift'),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _HypnogramPainter extends CustomPainter {
  final int totalEpochs;
  final int currentIndex;
  final List<PsgSleepStage> scoredStages;
  final List<bool> scoredCorrect;

  const _HypnogramPainter({
    required this.totalEpochs,
    required this.currentIndex,
    required this.scoredStages,
    required this.scoredCorrect,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const labels = ['W', 'R', 'N1', 'N2', 'N3'];
    const rowColors = [
      AppColors.amber,
      AppColors.coral,
      AppColors.cyan,
      AppColors.teal,
      AppColors.phosphorGreen,
    ];
    const leftPad = 26.0;
    const topPad = 6.0;
    const bottomPad = 6.0;
    final chartW = size.width - leftPad - 6;
    final chartH = size.height - topPad - bottomPad;
    final rowStep = chartH / 4.0;
    final epochW = chartW / totalEpochs;

    final gridPaint = Paint()
      ..color = AppColors.border.withValues(alpha: 0.4)
      ..strokeWidth = 0.75;

    for (int r = 0; r < 5; r++) {
      final y = topPad + r * rowStep;
      canvas.drawLine(Offset(leftPad, y), Offset(size.width - 4, y), gridPaint);
      final tp = TextPainter(
        text: TextSpan(
          text: labels[r],
          style: TextStyle(
            fontFamily: 'monospace',
            fontSize: 9.5,
            fontWeight: FontWeight.w800,
            color: rowColors[r].withValues(alpha: r == 1 ? 1.0 : 0.8),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(2, y - tp.height / 2));
    }

    // Active epoch glowing cursor column
    final curX = leftPad + currentIndex * epochW;
    canvas.drawRect(
      Rect.fromLTWH(curX, topPad - 2, epochW, chartH + 4),
      Paint()..color = AppColors.teal.withValues(alpha: 0.14),
    );
    canvas.drawLine(
      Offset(curX, topPad - 2),
      Offset(curX, topPad + chartH + 2),
      Paint()
        ..color = AppColors.teal.withValues(alpha: 0.65)
        ..strokeWidth = 1.2,
    );

    if (scoredStages.isEmpty) return;

    final bottomY = topPad + chartH;
    final path = Path();
    for (int i = 0; i < scoredStages.length; i++) {
      final st = scoredStages[i];
      final x0 = leftPad + i * epochW;
      final x1 = x0 + epochW;
      final y = topPad + st.hypnoRow * rowStep;

      // Visbrain-style stage-colored area fill beneath each scored epoch
      final areaRect = Rect.fromLTRB(x0, y, x1, bottomY);
      canvas.drawRect(
        areaRect,
        Paint()
          ..shader = LinearGradient(
            colors: [
              st.color.withValues(alpha: 0.24),
              st.color.withValues(alpha: 0.03),
            ],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ).createShader(areaRect),
      );

      if (i == 0) {
        path.moveTo(x0, y);
      } else {
        path.lineTo(x0, y);
      }
      path.lineTo(x1, y);

      // Highlight REM blocks with glowing thick coral bar (AASM / Visbrain style)
      if (st == PsgSleepStage.rem) {
        canvas.drawLine(
          Offset(x0 + 1, y),
          Offset(x1 - 1, y),
          Paint()
            ..color = AppColors.coral.withValues(alpha: 0.45)
            ..strokeWidth = 8.0
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.0),
        );
        canvas.drawLine(
          Offset(x0 + 1, y),
          Offset(x1 - 1, y),
          Paint()
            ..color = AppColors.coral
            ..strokeWidth = 4.2,
        );
      }

      // Accuracy indicator dot
      canvas.drawCircle(
        Offset((x0 + x1) / 2, y),
        3.2,
        Paint()
          ..color = scoredCorrect[i] ? AppColors.phosphorGreen : AppColors.coral,
      );
    }

    // Phosphor glow + crisp hypnogram step trace
    canvas.drawPath(
      path,
      Paint()
        ..color = AppColors.cyan.withValues(alpha: 0.35)
        ..strokeWidth = 4.5
        ..style = PaintingStyle.stroke
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5),
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = AppColors.cyan
        ..strokeWidth = 2.0
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(covariant _HypnogramPainter oldDelegate) =>
      oldDelegate.scoredStages.length != scoredStages.length ||
      oldDelegate.currentIndex != currentIndex;
}

class _PsgEpochWaveformPainter extends CustomPainter {
  final PsgSleepStage stage;
  final double phase;

  const _PsgEpochWaveformPainter({
    required this.stage,
    required this.phase,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final minorPaint = Paint()
      ..color = const Color(0xFF0E1D30)
      ..strokeWidth = 0.55;
    final majorPaint = Paint()
      ..color = const Color(0xFF19324F)
      ..strokeWidth = 0.95;

    for (int i = 0; i <= 20; i++) {
      final x = (size.width / 20) * i;
      canvas.drawLine(
        Offset(x, 0),
        Offset(x, size.height),
        i % 5 == 0 ? majorPaint : minorPaint,
      );
    }

    const labels = ['EEG C4-M1', 'EOG LOC/R', 'CHIN EMG'];
    const colors = [AppColors.phosphorGreen, AppColors.cyan, AppColors.amber];
    final bandH = size.height / 3.0;
    const labelW = 74.0;
    final drawW = size.width - labelW - 10;

    for (int ch = 0; ch < 3; ch++) {
      final centerY = bandH * (ch + 0.5);
      final amp = bandH * 0.37;

      if (ch > 0) {
        canvas.drawLine(
          Offset(0, bandH * ch),
          Offset(size.width, bandH * ch),
          majorPaint,
        );
      }

      // OpenBCI-style channel badge pill
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(labelW / 2 - 1, centerY),
            width: labelW - 8,
            height: 17,
          ),
          const Radius.circular(4),
        ),
        Paint()..color = const Color(0xB30B1626),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(4, centerY - 7, 2.6, 14),
          const Radius.circular(2),
        ),
        Paint()..color = colors[ch],
      );

      final tp = TextPainter(
        text: TextSpan(
          text: labels[ch],
          style: TextStyle(
            fontFamily: 'monospace',
            fontSize: 8.8,
            fontWeight: FontWeight.w800,
            color: colors[ch],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(9, centerY - tp.height / 2));

      final path = Path();
      const samples = 240;
      for (int i = 0; i <= samples; i++) {
        final u = i / samples;
        final x = labelW + u * drawW;
        final y = centerY - _sample(ch, u) * amp;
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
          ..color = colors[ch].withValues(alpha: 0.34)
          ..strokeWidth = 4.0
          ..style = PaintingStyle.stroke
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5),
      );
      // Crisp trace pass
      canvas.drawPath(
        path,
        Paint()
          ..color = colors[ch]
          ..strokeWidth = 1.75
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..style = PaintingStyle.stroke
          ..isAntiAlias = true,
      );
    }

    // Clinical 75 µV • 1s PSG calibration bracket (AASM N3 threshold reference)
    final bx = size.width - 12;
    final by = size.height - 9;
    final calPaint = Paint()
      ..color = AppColors.textMuted.withValues(alpha: 0.78)
      ..strokeWidth = 1.2;
    canvas.drawLine(Offset(bx - 26, by), Offset(bx, by), calPaint);
    canvas.drawLine(Offset(bx, by), Offset(bx, by - 12), calPaint);
    final ctp = TextPainter(
      text: TextSpan(
        text: '75 µV • 1s',
        style: TextStyle(
          fontFamily: 'monospace',
          fontSize: 8.2,
          fontWeight: FontWeight.w700,
          color: AppColors.textMuted.withValues(alpha: 0.85),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    ctp.paint(canvas, Offset(bx - 30 - ctp.width, by - ctp.height + 2));
  }

  double _sample(int ch, double u) {
    final t = (u + phase) * 4.0;
    const twoPi = 2 * pi;

    switch (stage) {
      case PsgSleepStage.wake:
        if (ch == 0) {
          // 10 Hz Posterior Dominant Alpha Rhythm with waxing/waning spindles
          final env = 0.65 + 0.35 * sin(twoPi * 0.5 * t);
          return env * 0.88 * sin(twoPi * 10.0 * t);
        }
        if (ch == 1) {
          // Brisk eye blinks
          final b = t % 1.4;
          return -exp(-pow((b - 0.65) / 0.09, 2)) * 0.95;
        }
        // High tonic chin EMG tone
        return 0.78 * sin(twoPi * 52.0 * t) * (0.65 + 0.35 * sin(twoPi * 17.0 * t));

      case PsgSleepStage.n1:
        if (ch == 0) {
          // Low-voltage mixed 4-7 Hz Theta + subtle vertex sharp transient
          final vPos = t % 2.1;
          final vertex = exp(-pow((vPos - 1.1) / 0.045, 2)) * 0.68;
          return 0.42 * sin(twoPi * 5.2 * t) + 0.16 * sin(twoPi * 7.8 * t) + vertex;
        }
        if (ch == 1) {
          // Slow Rolling Eye Movements (SEMs, ~0.35 Hz sinusoidal)
          return 0.85 * sin(twoPi * 0.35 * t);
        }
        // Slightly reduced chin tone compared to Wake
        return 0.46 * sin(twoPi * 48.0 * t);

      case PsgSleepStage.n2:
        if (ch == 0) {
          // Classic biphasic K-Complex + 13 Hz Sleep Spindle burst
          final local = t % 2.2;
          final kc = exp(-pow((local - 0.5) / 0.07, 2)) * 1.05 -
              exp(-pow((local - 0.72) / 0.11, 2)) * 0.85;
          final spEnv = exp(-pow((local - 1.45) / 0.25, 2));
          final spindle = spEnv * 0.78 * sin(twoPi * 13.0 * t);
          return (kc + spindle + 0.18 * sin(twoPi * 4.8 * t)).clamp(-1.1, 1.1);
        }
        if (ch == 1) {
          // Quiet eyes (minimal EOG)
          return 0.08 * sin(twoPi * 0.5 * t);
        }
        // Moderate-low chin EMG
        return 0.34 * sin(twoPi * 44.0 * t);

      case PsgSleepStage.n3:
        if (ch == 0) {
          // High-amplitude (>75 uV) 1.1 Hz Slow-Wave Delta
          return 1.02 * sin(twoPi * 1.15 * t) + 0.18 * sin(twoPi * 2.0 * t);
        }
        if (ch == 1) {
          // Quiet EOG with slight frontal delta reflection
          return 0.24 * sin(twoPi * 1.15 * t);
        }
        // Low chin EMG
        return 0.22 * sin(twoPi * 40.0 * t);

      case PsgSleepStage.rem:
        if (ch == 0) {
          // Low-voltage mixed-frequency EEG + notched 3.5 Hz sawtooth waves
          return 0.44 * (((t * 3.5) % 1.0) - 0.5) * 1.5 +
              0.18 * sin(twoPi * 6.5 * t);
        }
        if (ch == 1) {
          // Sharp conjugate Rapid Eye Movements (REMs)
          final r = t % 1.05;
          return exp(-pow((r - 0.32) / 0.05, 2)) * 0.98 -
              exp(-pow((r - 0.66) / 0.05, 2)) * 0.92;
        }
        // Classic REM Chin EMG ATONIA (lowest tone of the night)
        return 0.045 * sin(twoPi * 36.0 * t);
    }
  }

  @override
  bool shouldRepaint(covariant _PsgEpochWaveformPainter oldDelegate) =>
      oldDelegate.phase != phase || oldDelegate.stage != stage;
}
