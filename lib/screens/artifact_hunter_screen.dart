import 'dart:math';
import 'package:material_ui/material_ui.dart';
import '../l10n/app_localizations.dart';
import '../services/sound_service.dart';
import '../state/game_state.dart';
import '../theme/app_theme.dart';

enum _ArtifactType {
  mains60Hz,
  electrodePop,
  ecgArtifact,
  eyeBlink,
  muscleEmg,
  sweatSway,
}

class _ArtifactCaseDef {
  final String id;
  final _ArtifactType type;
  final String titleKey;
  final String clueKey;
  final String readout;
  final List<String> actionKeys;
  final int correctIndex;
  final String pearlKey;

  const _ArtifactCaseDef({
    required this.id,
    required this.type,
    required this.titleKey,
    required this.clueKey,
    required this.readout,
    required this.actionKeys,
    required this.correctIndex,
    required this.pearlKey,
  });
}

/// Interactive 4-channel EEG Artifact Hunter Troubleshooting Lab.
/// Displays live physiological + artifact EEG traces; picking the proper
/// clinical intervention smoothly removes the artifact in real time.
class ArtifactHunterScreen extends StatefulWidget {
  final GameState gameState;

  const ArtifactHunterScreen({super.key, required this.gameState});

  @override
  State<ArtifactHunterScreen> createState() => _ArtifactHunterScreenState();
}

class _ArtifactHunterScreenState extends State<ArtifactHunterScreen>
    with TickerProviderStateMixin {
  static const List<_ArtifactCaseDef> _cases = [
    _ArtifactCaseDef(
      id: 'art_1',
      type: _ArtifactType.mains60Hz,
      titleKey: 'art_c1_t',
      clueKey: 'art_c1_clue',
      readout: 'ALL CH • 50/60 Hz SINUSOID • F4 Z=28 kΩ',
      actionKeys: ['art_c1_a0', 'art_c1_a1', 'art_c1_a2', 'art_c1_a3'],
      correctIndex: 0,
      pearlKey: 'art_c1_pearl',
    ),
    _ArtifactCaseDef(
      id: 'art_2',
      type: _ArtifactType.electrodePop,
      titleKey: 'art_c2_t',
      clueKey: 'art_c2_clue',
      readout: 'F4-C4 ONLY • SHARP VERTICAL POP • Z=42 kΩ',
      actionKeys: ['art_c2_a0', 'art_c2_a1', 'art_c2_a2', 'art_c2_a3'],
      correctIndex: 1,
      pearlKey: 'art_c2_pearl',
    ),
    _ArtifactCaseDef(
      id: 'art_3',
      type: _ArtifactType.ecgArtifact,
      titleKey: 'art_c3_t',
      clueKey: 'art_c3_clue',
      readout: 'T4-A2 • 1.2 Hz REGULAR QRS • SHORT NECK',
      actionKeys: ['art_c3_a0', 'art_c3_a1', 'art_c3_a2', 'art_c3_a3'],
      correctIndex: 2,
      pearlKey: 'art_c3_pearl',
    ),
    _ArtifactCaseDef(
      id: 'art_4',
      type: _ArtifactType.eyeBlink,
      titleKey: 'art_c4_t',
      clueKey: 'art_c4_clue',
      readout: 'Fp1-F3 • HIGH-AMP FRONTAL DOWNWARD DIP',
      actionKeys: ['art_c4_a0', 'art_c4_a1', 'art_c4_a2', 'art_c4_a3'],
      correctIndex: 0,
      pearlKey: 'art_c4_pearl',
    ),
    _ArtifactCaseDef(
      id: 'art_5',
      type: _ArtifactType.muscleEmg,
      titleKey: 'art_c5_t',
      clueKey: 'art_c5_clue',
      readout: 'T4-A2 • >50 Hz DENSE TEMPORAL SPIKING',
      actionKeys: ['art_c5_a0', 'art_c5_a1', 'art_c5_a2', 'art_c5_a3'],
      correctIndex: 1,
      pearlKey: 'art_c5_pearl',
    ),
    _ArtifactCaseDef(
      id: 'art_6',
      type: _ArtifactType.sweatSway,
      titleKey: 'art_c6_t',
      clueKey: 'art_c6_clue',
      readout: 'FRONTAL/CENTRAL • <0.5 Hz BASELINE SWAY',
      actionKeys: ['art_c6_a0', 'art_c6_a1', 'art_c6_a2', 'art_c6_a3'],
      correctIndex: 3,
      pearlKey: 'art_c6_pearl',
    ),
  ];

  late final AnimationController _waveCtrl;
  late final AnimationController _cleanCtrl;

  int _caseIndex = 0;
  int? _selectedOption;
  int _cleanedScore = 0;
  bool _completed = false;
  int _xpAwarded = 0;
  int _coinsAwarded = 0;

  @override
  void initState() {
    super.initState();
    _waveCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();
    _cleanCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );
  }

  @override
  void dispose() {
    _waveCtrl.dispose();
    _cleanCtrl.dispose();
    super.dispose();
  }

  void _selectAction(int idx) {
    if (_selectedOption != null) return;
    final current = _cases[_caseIndex];
    final isRight = idx == current.correctIndex;
    setState(() {
      _selectedOption = idx;
      if (isRight) {
        _cleanedScore++;
      }
    });
    if (isRight) {
      SoundService.instance.playCorrect();
      _cleanCtrl.forward(from: 0.0);
    } else {
      SoundService.instance.playWrong();
      // Gently show cleaned signal after brief pause so learner sees what clean looks like
      _cleanCtrl.animateTo(0.85, duration: const Duration(milliseconds: 800));
    }
  }

  Future<void> _nextCase() async {
    if (_caseIndex < _cases.length - 1) {
      _cleanCtrl.reset();
      setState(() {
        _caseIndex++;
        _selectedOption = null;
      });
      return;
    }

    final res = await widget.gameState.recordArtifactLabResult(
      cleanedCount: _cleanedScore,
      totalCases: _cases.length,
    );
    SoundService.instance.playVictory();
    if (!mounted) return;
    setState(() {
      _xpAwarded = res.xpAwarded;
      _coinsAwarded = res.coinsAwarded;
      _completed = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    if (_completed) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.tr('art_lab_title'))),
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: Container(
                key: const Key('artifact_lab_summary_card'),
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: AppColors.phosphorGreen, width: 1.5),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.cleaning_services_rounded,
                      color: AppColors.phosphorGreen,
                      size: 48,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      l10n.tr('art_lab_complete_t'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '$_cleanedScore / ${_cases.length}  •  +$_xpAwarded XP  •  +$_coinsAwarded NP',
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: AppColors.phosphorGreen,
                      ),
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: Text(l10n.tr('summary_back_home')),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    final current = _cases[_caseIndex];
    final answered = _selectedOption != null;
    final isRight = answered && _selectedOption == current.correctIndex;
    final monitorColor = answered && isRight
        ? AppColors.phosphorGreen
        : AppColors.coral;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.tr('art_lab_title')),
        actions: [
          Center(
            child: Padding(
              padding: const EdgeInsets.only(right: 14),
              child: Text(
                '${_caseIndex + 1}/${_cases.length}',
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
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 26),
          children: [
            // Live 4-channel EEG Polygraph Monitor
            Container(
              key: const Key('artifact_hunter_monitor'),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF060C16),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: monitorColor.withValues(alpha: 0.75),
                  width: 1.4,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: monitorColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          answered && isRight
                              ? l10n.tr('art_signal_cleaned')
                              : current.readout,
                          style: TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: monitorColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 175,
                    width: double.infinity,
                    child: AnimatedBuilder(
                      animation: Listenable.merge([_waveCtrl, _cleanCtrl]),
                      builder: (_, _) => CustomPaint(
                        painter: _ArtifactMonitorPainter(
                          type: current.type,
                          phase: _waveCtrl.value * 2 * pi,
                          artifactIntensity: 1.0 - _cleanCtrl.value,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            Text(
              l10n.tr(current.titleKey),
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              l10n.tr(current.clueKey),
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 14),

            for (int i = 0; i < current.actionKeys.length; i++)
              Builder(
                builder: (context) {
                  final isPicked = _selectedOption == i;
                  final isCorrectOpt = i == current.correctIndex;
                  Color border = AppColors.border;
                  Color bg = AppColors.surface;
                  if (answered) {
                    if (isCorrectOpt) {
                      border = AppColors.phosphorGreen;
                      bg = AppColors.phosphorGreen.withValues(alpha: 0.14);
                    } else if (isPicked) {
                      border = AppColors.coral;
                      bg = AppColors.coral.withValues(alpha: 0.14);
                    }
                  }
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: InkWell(
                      key: Key('art_action_$i'),
                      borderRadius: BorderRadius.circular(14),
                      onTap: answered ? null : () => _selectAction(i),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 13,
                        ),
                        decoration: BoxDecoration(
                          color: bg,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: border,
                            width: (answered && (isCorrectOpt || isPicked))
                                ? 1.6
                                : 1,
                          ),
                        ),
                        child: Text(
                          l10n.tr(current.actionKeys[i]),
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),

            if (answered) ...[
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.surfaceElevated,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: (isRight ? AppColors.phosphorGreen : AppColors.amber)
                        .withValues(alpha: 0.6),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isRight
                          ? l10n.tr('game_correct')
                          : l10n.tr('game_wrong'),
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13.5,
                        color: isRight
                            ? AppColors.phosphorGreen
                            : AppColors.coral,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      l10n.tr(current.pearlKey),
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textSecondary,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              ElevatedButton.icon(
                key: const Key('art_next_btn'),
                onPressed: _nextCase,
                icon: const Icon(Icons.arrow_forward_rounded),
                label: Text(
                  _caseIndex < _cases.length - 1
                      ? l10n.tr('game_next_case')
                      : l10n.tr('game_finish_shift'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ArtifactMonitorPainter extends CustomPainter {
  final _ArtifactType type;
  final double phase;
  final double artifactIntensity; // 1.0 = full artifact, 0.0 = clean EEG

  const _ArtifactMonitorPainter({
    required this.type,
    required this.phase,
    required this.artifactIntensity,
  });

  static const List<String> _channels = [
    'Fp1-F3',
    'F3-C3',
    'F4-C4',
    'T4-A2',
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = AppColors.border.withValues(alpha: 0.28)
      ..strokeWidth = 0.7;

    // 1-second vertical time grid
    const cols = 10;
    for (int i = 1; i < cols; i++) {
      final x = (size.width / cols) * i;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }

    final laneH = size.height / _channels.length;
    const labelW = 48.0;

    for (int ch = 0; ch < _channels.length; ch++) {
      final baseY = laneH * (ch + 0.52);
      canvas.drawLine(
        Offset(labelW, baseY),
        Offset(size.width, baseY),
        gridPaint,
      );

      final tp = TextPainter(
        text: TextSpan(
          text: _channels[ch],
          style: const TextStyle(
            fontFamily: 'monospace',
            fontSize: 9.5,
            fontWeight: FontWeight.w700,
            color: AppColors.textMuted,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(2, baseY - tp.height / 2));

      final affected = _channelAffected(ch);
      final traceColor = (affected && artifactIntensity > 0.25)
          ? AppColors.coral
          : AppColors.phosphorGreen;

      final tracePaint = Paint()
        ..color = traceColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.45
        ..strokeJoin = StrokeJoin.round;

      final path = Path();
      const samples = 180;
      for (int s = 0; s <= samples; s++) {
        final t = s / samples;
        final x = labelW + t * (size.width - labelW);
        final u = t * 10.0 * pi + phase;

        // Clean background physiological alpha/beta mixture
        double y = sin(u * 2.0 + ch) * 3.8 + sin(u * 3.7 + ch * 1.3) * 1.6;

        if (affected && artifactIntensity > 0.001) {
          y += _artifactSample(ch, t, u) * artifactIntensity;
        }

        final py = (baseY + y).clamp(4.0, size.height - 4.0);
        if (s == 0) {
          path.moveTo(x, py);
        } else {
          path.lineTo(x, py);
        }
      }
      canvas.drawPath(path, tracePaint);
    }
  }

  bool _channelAffected(int ch) {
    switch (type) {
      case _ArtifactType.mains60Hz:
        return true;
      case _ArtifactType.electrodePop:
        return ch == 2; // F4-C4
      case _ArtifactType.ecgArtifact:
        return ch == 3; // T4-A2
      case _ArtifactType.eyeBlink:
        return ch == 0; // Fp1-F3
      case _ArtifactType.muscleEmg:
        return ch == 3; // T4-A2
      case _ArtifactType.sweatSway:
        return ch == 0 || ch == 1 || ch == 2;
    }
  }

  double _artifactSample(int ch, double t, double u) {
    switch (type) {
      case _ArtifactType.mains60Hz:
        final gain = ch == 2 ? 12.0 : 6.5;
        return sin(t * 210.0 + phase * 6.0) * gain;
      case _ArtifactType.electrodePop:
        final cyc = (t * 2.2 + phase / (2 * pi)) % 1.0;
        if (cyc < 0.04) return -17.0 * (1.0 - cyc / 0.04);
        if (cyc < 0.25) return -17.0 * exp(-(cyc - 0.04) * 16.0);
        return 0.0;
      case _ArtifactType.ecgArtifact:
        final beat = (t * 3.5 + phase / (2 * pi)) % 1.0;
        if (beat > 0.10 && beat < 0.14) return -15.0;
        if (beat >= 0.14 && beat < 0.17) return 6.0;
        return 0.0;
      case _ArtifactType.eyeBlink:
        final blink = (t * 1.8 + phase / (2 * pi)) % 1.0;
        if (blink > 0.15 && blink < 0.42) {
          final norm = (blink - 0.15) / 0.27;
          return sin(norm * pi) * 15.5;
        }
        return 0.0;
      case _ArtifactType.muscleEmg:
        return (sin(t * 170 + phase * 5) +
                sin(t * 263 - phase * 4) * 0.7 +
                sin(t * 331 + phase * 7) * 0.5) *
            6.0;
      case _ArtifactType.sweatSway:
        return sin(t * 2.2 * pi + phase * 0.4 + ch * 0.6) * 13.5;
    }
  }

  @override
  bool shouldRepaint(covariant _ArtifactMonitorPainter old) =>
      old.phase != phase ||
      old.artifactIntensity != artifactIntensity ||
      old.type != type;
}
