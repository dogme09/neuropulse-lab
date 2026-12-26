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
import 'shift_summary_screen.dart';

enum _IonmScenarioPattern {
  cordDistraction,
  hypotensionFade,
  volatileParalytic,
  pedicleBreach,
  facialATrain,
  armPositioning,
}

class _IonmScenario {
  final String id;
  final _IonmScenarioPattern pattern;
  final String titleKey;
  final String promptKey;
  final String hintKey;
  final String expKey;
  final List<String> optionKeys;
  final String mapText;
  final bool mapAlert;
  final String tempText;
  final String anesthText;
  final bool anesthAlert;
  final String tofText;
  final bool tofAlert;
  final String ssepDeltaText;
  final String mepDeltaText;
  final bool redAlarm;

  const _IonmScenario({
    required this.id,
    required this.pattern,
    required this.titleKey,
    required this.promptKey,
    required this.hintKey,
    required this.expKey,
    required this.optionKeys,
    required this.mapText,
    this.mapAlert = false,
    required this.tempText,
    required this.anesthText,
    this.anesthAlert = false,
    required this.tofText,
    this.tofAlert = false,
    required this.ssepDeltaText,
    required this.mepDeltaText,
    this.redAlarm = true,
  });
}

/// Interactive Operating Room IONM Monitor & Alarm Triage Lab.
/// Displays ghost-dashed Baseline vs Live Current SSEP, TcMEP & Free/tEMG traces
/// alongside real-time OR vitals (MAP, Temp, Anesthesia TIVA/MAC, TOF 4/4).
class IonmAlarmLabScreen extends StatefulWidget {
  final GameState gameState;

  const IonmAlarmLabScreen({super.key, required this.gameState});

  @override
  State<IonmAlarmLabScreen> createState() => _IonmAlarmLabScreenState();
}

class _IonmAlarmLabScreenState extends State<IonmAlarmLabScreen>
    with SingleTickerProviderStateMixin {
  static const List<_IonmScenario> _scenarios = [
    _IonmScenario(
      id: 'ionm_s1',
      pattern: _IonmScenarioPattern.cordDistraction,
      titleKey: 'ionm_s1_t',
      promptKey: 'ionm_s1_p',
      hintKey: 'ionm_s1_h',
      expKey: 'ionm_s1_e',
      optionKeys: ['ionm_s1_o1', 'ionm_s1_o2', 'ionm_s1_o3', 'ionm_s1_o4'],
      mapText: '86 mmHg',
      tempText: '36.7 °C',
      anesthText: 'TIVA',
      tofText: 'TOF 4/4',
      ssepDeltaText: 'P37 -64% • +14% LAT',
      mepDeltaText: 'LE TcMEP LOST',
    ),
    _IonmScenario(
      id: 'ionm_s2',
      pattern: _IonmScenarioPattern.hypotensionFade,
      titleKey: 'ionm_s2_t',
      promptKey: 'ionm_s2_p',
      hintKey: 'ionm_s2_h',
      expKey: 'ionm_s2_e',
      optionKeys: ['ionm_s2_o1', 'ionm_s2_o2', 'ionm_s2_o3', 'ionm_s2_o4'],
      mapText: '52 mmHg !',
      mapAlert: true,
      tempText: '36.5 °C',
      anesthText: 'TIVA',
      tofText: 'TOF 4/4',
      ssepDeltaText: 'GLOBAL -54%',
      mepDeltaText: 'GLOBAL -58%',
    ),
    _IonmScenario(
      id: 'ionm_s3',
      pattern: _IonmScenarioPattern.volatileParalytic,
      titleKey: 'ionm_s3_t',
      promptKey: 'ionm_s3_p',
      hintKey: 'ionm_s3_h',
      expKey: 'ionm_s3_e',
      optionKeys: ['ionm_s3_o1', 'ionm_s3_o2', 'ionm_s3_o3', 'ionm_s3_o4'],
      mapText: '82 mmHg',
      tempText: '36.6 °C',
      anesthText: 'SEVO 1.2 MAC',
      anesthAlert: true,
      tofText: 'TOF 0/4 !',
      tofAlert: true,
      ssepDeltaText: 'SUBCORT OK',
      mepDeltaText: 'TcMEP ABSENT',
    ),
    _IonmScenario(
      id: 'ionm_s4',
      pattern: _IonmScenarioPattern.pedicleBreach,
      titleKey: 'ionm_s4_t',
      promptKey: 'ionm_s4_p',
      hintKey: 'ionm_s4_h',
      expKey: 'ionm_s4_e',
      optionKeys: ['ionm_s4_o1', 'ionm_s4_o2', 'ionm_s4_o3', 'ionm_s4_o4'],
      mapText: '84 mmHg',
      tempText: '36.8 °C',
      anesthText: 'TIVA',
      tofText: 'TOF 4/4',
      ssepDeltaText: 'SSEP BASELINE',
      mepDeltaText: 'tEMG @ 5.0 mA!',
    ),
    _IonmScenario(
      id: 'ionm_s5',
      pattern: _IonmScenarioPattern.facialATrain,
      titleKey: 'ionm_s5_t',
      promptKey: 'ionm_s5_p',
      hintKey: 'ionm_s5_h',
      expKey: 'ionm_s5_e',
      optionKeys: ['ionm_s5_o1', 'ionm_s5_o2', 'ionm_s5_o3', 'ionm_s5_o4'],
      mapText: '80 mmHg',
      tempText: '36.5 °C',
      anesthText: 'TIVA',
      tofText: 'TOF 4/4',
      ssepDeltaText: 'BAEP WAVE V OK',
      mepDeltaText: 'CN VII A-TRAIN!',
    ),
    _IonmScenario(
      id: 'ionm_s6',
      pattern: _IonmScenarioPattern.armPositioning,
      titleKey: 'ionm_s6_t',
      promptKey: 'ionm_s6_p',
      hintKey: 'ionm_s6_h',
      expKey: 'ionm_s6_e',
      optionKeys: ['ionm_s6_o1', 'ionm_s6_o2', 'ionm_s6_o3', 'ionm_s6_o4'],
      mapText: '85 mmHg',
      tempText: '36.6 °C',
      anesthText: 'TIVA',
      tofText: 'TOF 4/4',
      ssepDeltaText: 'R ERB+N20 -68%',
      mepDeltaText: 'L ARM & LE OK',
      redAlarm: false,
    ),
  ];

  late final AnimationController _controller;
  late final List<List<int>> _shuffledOrders;
  final List<ShiftReviewItem> _reviewItems = [];

  int _index = 0;
  int _correct = 0;
  int _streak = 0;
  int _bestStreak = 0;
  int _xpEarned = 0;
  int? _selectedIdx;
  bool _answered = false;
  bool _hintShown = false;
  bool _loadingAd = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();
    final rng = Random();
    _shuffledOrders = _scenarios.map((s) {
      final order = List<int>.generate(s.optionKeys.length, (i) => i);
      order.shuffle(rng);
      return order;
    }).toList();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  _IonmScenario get _current => _scenarios[_index];
  List<int> get _currentOrder => _shuffledOrders[_index];
  int get _correctShuffledIdx => _currentOrder.indexOf(0);

  void _selectOption(int shuffledIdx) {
    if (_answered) return;
    final isCorrect = shuffledIdx == _correctShuffledIdx;
    final l10n = AppLocalizations.of(context);

    if (isCorrect) {
      SoundService.instance.playCorrect(fever: _streak + 1 >= 3);
    } else {
      SoundService.instance.playAlarm();
    }

    if (widget.gameState.hapticsEnabled) {
      if (isCorrect) {
        HapticFeedback.lightImpact();
      } else {
        HapticFeedback.heavyImpact();
      }
    }

    _reviewItems.add(
      ShiftReviewItem(
        title: l10n.tr(_current.titleKey),
        userAnswer: l10n.tr(_current.optionKeys[_currentOrder[shuffledIdx]]),
        correctAnswer: l10n.tr(_current.optionKeys[0]),
        explanation: l10n.tr(_current.expKey),
        isCorrect: isCorrect,
      ),
    );

    setState(() {
      _selectedIdx = shuffledIdx;
      _answered = true;
      if (isCorrect) {
        _correct++;
        _streak++;
        _bestStreak = max(_bestStreak, _streak);
        _xpEarned += 35 + (_streak >= 3 ? 10 : 0);
      } else {
        _streak = 0;
      }
    });
  }

  Future<void> _unlockHintWithAd() async {
    if (_hintShown || _answered || _loadingAd) return;
    setState(() => _loadingAd = true);
    final startIdx = _index;
    try {
      final earned = await AdService.instance.showRewardedAd(context);
      if (earned && mounted && _index == startIdx && !_answered) {
        SoundService.instance.playLifeline();
        setState(() => _hintShown = true);
      }
    } finally {
      if (mounted) {
        setState(() => _loadingAd = false);
      } else {
        _loadingAd = false;
      }
    }
  }

  Future<void> _nextScenario() async {
    if (!_answered) return;
    if (_index + 1 >= _scenarios.length) {
      await _finishLab();
      return;
    }
    setState(() {
      _index++;
      _selectedIdx = null;
      _answered = false;
      _hintShown = false;
    });
    if (_current.redAlarm) {
      SoundService.instance.playAlarm();
    } else {
      SoundService.instance.playClick();
    }
  }

  bool _finishing = false;

  Future<void> _finishLab() async {
    if (_finishing) return;
    _finishing = true;
    await widget.gameState.markLabSessionCompleted();
    final accuracyPct = ((_correct / _scenarios.length) * 100).round();
    if (accuracyPct >= 80) {
      await widget.gameState.unlockBadge('badge_or_guardian');
    }
    final shouldShowInterstitial = await widget.gameState.recordShiftResult(
      module: GameModuleId.epIonm,
      totalQuestions: _scenarios.length,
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
          module: GameModuleId.epIonm,
          totalQuestions: _scenarios.length,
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
    final scenario = _current;
    final isHit = _selectedIdx == _correctShuffledIdx;

    return Scaffold(
      bottomNavigationBar: const SafeArea(top: false, child: AdBannerSlot()),
      appBar: AppBar(
        title: Text(l10n.tr('ionm_lab_title')),
        actions: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 14),
            child: Center(
              child: Text(
                '${_index + 1}/${_scenarios.length}',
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
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 26),
          children: [
            // Operating Room Vitals & Alarm Banner
            Container(
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: const Color(0xFF07111F),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: (scenario.redAlarm ? AppColors.coral : AppColors.amber)
                      .withValues(alpha: 0.6),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.warning_amber_rounded,
                        size: 16,
                        color: scenario.redAlarm
                            ? AppColors.coral
                            : AppColors.amber,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          l10n.tr(scenario.titleKey),
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: (scenario.redAlarm
                                  ? AppColors.coral
                                  : AppColors.amber)
                              .withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          scenario.redAlarm ? 'ALARM' : 'WARN',
                          style: TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            color: scenario.redAlarm
                                ? AppColors.coral
                                : AppColors.amber,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      _VitalPill(
                        label: 'MAP',
                        value: scenario.mapText,
                        alert: scenario.mapAlert,
                      ),
                      _VitalPill(
                        label: 'TEMP',
                        value: scenario.tempText,
                      ),
                      _VitalPill(
                        label: 'ANES',
                        value: scenario.anesthText,
                        alert: scenario.anesthAlert,
                      ),
                      _VitalPill(
                        label: 'NMB',
                        value: scenario.tofText,
                        alert: scenario.tofAlert,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),

            // Live 3-Channel OR Baseline vs Current Overlay Monitor
            Container(
              key: const Key('ionm_or_monitor'),
              height: 214,
              decoration: BoxDecoration(
                color: const Color(0xFF050B14),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border, width: 1.25),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(15),
                child: AnimatedBuilder(
                  animation: _controller,
                  builder: (_, _) {
                    return CustomPaint(
                      size: Size.infinite,
                      painter: _IonmOrMonitorPainter(
                        pattern: scenario.pattern,
                        phase: _controller.value,
                        ssepTag: scenario.ssepDeltaText,
                        mepTag: scenario.mepDeltaText,
                      ),
                    );
                  },
                ),
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 14,
              runSpacing: 4,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 16,
                      height: 2,
                      color: AppColors.cyan.withValues(alpha: 0.55),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      l10n.tr('ionm_lab_legend_baseline'),
                      style: const TextStyle(
                        fontSize: 10.5,
                        color: AppColors.textMuted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 16,
                      height: 2.2,
                      color: AppColors.coral,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      l10n.tr('ionm_lab_legend_live'),
                      style: const TextStyle(
                        fontSize: 10.5,
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Clinical Prompt + Optional Rewarded Hint
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.tr(scenario.promptKey),
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      height: 1.4,
                    ),
                  ),
                  if (_hintShown) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.amber.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                            color: AppColors.amber.withValues(alpha: 0.5)),
                      ),
                      child: Text(
                        l10n.tr(scenario.hintKey),
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.amber,
                          height: 1.38,
                        ),
                      ),
                    ),
                  ] else if (!_answered) ...[
                    const SizedBox(height: 8),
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
                        l10n.tr('ionm_lab_hint_ad'),
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.amber,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 10),

            // 4 Triage Action Options
            ...List.generate(_currentOrder.length, (i) {
              final optKey = scenario.optionKeys[_currentOrder[i]];
              final isSelected = _selectedIdx == i;
              final isCorrectOpt = i == _correctShuffledIdx;

              Color borderColor = AppColors.border;
              Color bgColor = AppColors.surface;
              if (_answered) {
                if (isCorrectOpt) {
                  borderColor = AppColors.phosphorGreen;
                  bgColor = AppColors.phosphorGreen.withValues(alpha: 0.14);
                } else if (isSelected) {
                  borderColor = AppColors.coral;
                  bgColor = AppColors.coral.withValues(alpha: 0.14);
                }
              }

              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Material(
                  color: bgColor,
                  clipBehavior: Clip.antiAlias,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(13),
                    side: BorderSide(color: borderColor, width: 1.2),
                  ),
                  child: InkWell(
                    onTap: _answered ? null : () => _selectOption(i),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 12),
                      child: Row(
                        children: [
                          Container(
                            width: 24,
                            height: 24,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: AppColors.bg,
                              borderRadius: BorderRadius.circular(7),
                              border: Border.all(color: borderColor),
                            ),
                            child: Text(
                              String.fromCharCode(65 + i),
                              style: const TextStyle(
                                fontFamily: 'monospace',
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              l10n.tr(optKey),
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                height: 1.32,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),

            // Feedback Drawer
            if (_answered) ...[
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.surfaceElevated,
                  borderRadius: BorderRadius.circular(14),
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
                                ? l10n.tr('game_correct')
                                : l10n.tr('game_wrong'),
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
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
                      l10n.tr(scenario.expKey),
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textSecondary,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _nextScenario,
                        child: Text(
                          _index + 1 >= _scenarios.length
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

class _VitalPill extends StatelessWidget {
  final String label;
  final String value;
  final bool alert;

  const _VitalPill({
    required this.label,
    required this.value,
    this.alert = false,
  });

  @override
  Widget build(BuildContext context) {
    final accent = alert ? AppColors.coral : AppColors.phosphorGreen;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: accent.withValues(alpha: 0.45)),
      ),
      child: Text(
        '$label: $value',
        style: TextStyle(
          fontFamily: 'monospace',
          fontSize: 10,
          fontWeight: FontWeight.w800,
          color: accent,
        ),
      ),
    );
  }
}

class _IonmOrMonitorPainter extends CustomPainter {
  final _IonmScenarioPattern pattern;
  final double phase;
  final String ssepTag;
  final String mepTag;

  const _IonmOrMonitorPainter({
    required this.pattern,
    required this.phase,
    required this.ssepTag,
    required this.mepTag,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // 200ms / 1s OR grid
    final minorPaint = Paint()
      ..color = const Color(0xFF0E1D30)
      ..strokeWidth = 0.55;
    final majorPaint = Paint()
      ..color = const Color(0xFF19324F)
      ..strokeWidth = 0.9;
    for (int i = 0; i <= 20; i++) {
      final x = (size.width / 20) * i;
      canvas.drawLine(
          Offset(x, 0), Offset(x, size.height), i % 5 == 0 ? majorPaint : minorPaint);
    }
    for (int j = 0; j <= 6; j++) {
      final y = (size.height / 6) * j;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), minorPaint);
    }

    const leftW = 58.0;
    final traceW = size.width - leftW - 10;
    final rowH = (size.height - 16) / 3;
    const labels = ['SSEP', 'TcMEP', 'EMG'];

    for (int ch = 0; ch < 3; ch++) {
      final cy = 10 + rowH * (ch + 0.5);
      final amp = rowH * 0.36;

      // Channel label
      _drawText(
        canvas,
        labels[ch],
        Offset(8, cy - 6),
        ch == 0
            ? AppColors.teal
            : (ch == 1 ? AppColors.phosphorGreen : AppColors.amber),
      );

      // Ghost Baseline Trace (dashed cyan reference)
      if (ch < 2) {
        final basePath = Path();
        for (int i = 0; i <= 140; i++) {
          final u = i / 140.0;
          final x = leftW + u * traceW;
          final y = cy - _baselineSample(ch, u) * amp;
          if (i == 0) {
            basePath.moveTo(x, y);
          } else {
            basePath.lineTo(x, y);
          }
        }
        canvas.drawPath(
          basePath,
          Paint()
            ..color = AppColors.cyan.withValues(alpha: 0.32)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.25,
        );
      }

      // Current Live Trace (phosphor glow)
      final liveColor = _liveColor(ch);
      final livePath = Path();
      for (int i = 0; i <= 180; i++) {
        final u = i / 180.0;
        final x = leftW + u * traceW;
        final y = cy - _liveSample(ch, u) * amp;
        if (i == 0) {
          livePath.moveTo(x, y);
        } else {
          livePath.lineTo(x, y);
        }
      }
      canvas.drawPath(
        livePath,
        Paint()
          ..color = liveColor.withValues(alpha: 0.34)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4.0
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5),
      );
      canvas.drawPath(
        livePath,
        Paint()
          ..color = liveColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.75,
      );
    }

    // Top-right telemetry callout tags aligned to their respective channels
    final isEmgAlert = pattern == _IonmScenarioPattern.pedicleBreach ||
        pattern == _IonmScenarioPattern.facialATrain;
    _drawBadge(canvas, ssepTag, Offset(size.width - 8, 8), _liveColor(0));
    _drawBadge(
      canvas,
      mepTag,
      Offset(size.width - 8, (isEmgAlert ? rowH * 2 : rowH) + 10),
      _liveColor(isEmgAlert ? 2 : 1),
    );
  }

  Color _liveColor(int ch) {
    switch (pattern) {
      case _IonmScenarioPattern.cordDistraction:
      case _IonmScenarioPattern.hypotensionFade:
        return ch < 2 ? AppColors.coral : AppColors.phosphorGreen;
      case _IonmScenarioPattern.volatileParalytic:
        return ch == 1 ? AppColors.coral : AppColors.phosphorGreen;
      case _IonmScenarioPattern.pedicleBreach:
      case _IonmScenarioPattern.facialATrain:
        return ch == 2 ? AppColors.coral : AppColors.phosphorGreen;
      case _IonmScenarioPattern.armPositioning:
        return ch == 0 ? AppColors.amber : AppColors.phosphorGreen;
    }
  }

  double _baselineSample(int ch, double u) {
    if (ch == 0) {
      // Baseline cortical SSEP peak at u=0.45
      return exp(-pow((u - 0.45) / 0.045, 2)) * 0.96 -
          exp(-pow((u - 0.56) / 0.06, 2)) * 0.52;
    }
    // Baseline polyphasic TcMEP
    final env = exp(-pow((u - 0.48) / 0.11, 2));
    return env * (0.95 * sin(2 * pi * 16.0 * u) + 0.4 * sin(2 * pi * 28.0 * u));
  }

  double _liveSample(int ch, double u) {
    final t = (u + phase) * 4.0;
    const twoPi = 2 * pi;

    if (ch == 0) {
      // SSEP Live Trace
      switch (pattern) {
        case _IonmScenarioPattern.cordDistraction:
          // -64% drop & +14% latency shift
          return (exp(-pow((u - 0.54) / 0.052, 2)) * 0.34 -
              exp(-pow((u - 0.65) / 0.065, 2)) * 0.18);
        case _IonmScenarioPattern.hypotensionFade:
          return (exp(-pow((u - 0.49) / 0.05, 2)) * 0.44 -
              exp(-pow((u - 0.60) / 0.06, 2)) * 0.24);
        case _IonmScenarioPattern.armPositioning:
          return (exp(-pow((u - 0.51) / 0.05, 2)) * 0.30 -
              exp(-pow((u - 0.61) / 0.06, 2)) * 0.16);
        default:
          return _baselineSample(0, u) * 0.96;
      }
    }

    if (ch == 1) {
      // TcMEP Live Trace
      switch (pattern) {
        case _IonmScenarioPattern.cordDistraction:
        case _IonmScenarioPattern.volatileParalytic:
          return 0.05 * sin(twoPi * 14.0 * u);
        case _IonmScenarioPattern.hypotensionFade:
          return _baselineSample(1, u) * 0.42;
        default:
          return _baselineSample(1, u) * 0.95;
      }
    }

    // Channel 2: Free-Run / Triggered EMG
    switch (pattern) {
      case _IonmScenarioPattern.pedicleBreach:
        final neg = exp(-pow((u - 0.36) / 0.032, 2)) * 1.02;
        final pos = -exp(-pow((u - 0.43) / 0.045, 2)) * 0.52;
        final stim = exp(-pow((u - 0.08) / 0.01, 2)) * 0.55;
        return stim + neg + pos;
      case _IonmScenarioPattern.facialATrain:
        final env = (u > 0.18 && u < 0.84) ? 0.96 : 0.06;
        return env *
            (0.70 * sin(twoPi * 64.0 * u * 3.0 + phase * 45) +
                0.30 * sin(twoPi * 104.0 * u * 2.0));
      default:
        return 0.06 * sin(twoPi * 24.0 * t);
    }
  }

  void _drawText(Canvas canvas, String text, Offset pos, Color color) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: 'monospace',
          fontSize: 9.5,
          fontWeight: FontWeight.w800,
          color: color,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, pos);
  }

  void _drawBadge(Canvas canvas, String text, Offset rightTop, Color color) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: 'monospace',
          fontSize: 8.8,
          fontWeight: FontWeight.w800,
          color: color,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final rect = RRect.fromRectAndRadius(
      Rect.fromLTWH(rightTop.dx - tp.width - 10, rightTop.dy, tp.width + 10,
          tp.height + 5),
      const Radius.circular(5),
    );
    canvas.drawRRect(rect, Paint()..color = const Color(0xDC081322));
    canvas.drawRRect(
      rect,
      Paint()
        ..color = color.withValues(alpha: 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9,
    );
    tp.paint(canvas, Offset(rightTop.dx - tp.width - 5, rightTop.dy + 2.5));
  }

  @override
  bool shouldRepaint(covariant _IonmOrMonitorPainter oldDelegate) =>
      oldDelegate.phase != phase || oldDelegate.pattern != pattern;
}
