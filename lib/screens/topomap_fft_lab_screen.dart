import 'dart:math';
import 'package:material_ui/material_ui.dart';
import '../l10n/app_localizations.dart';
import '../services/eeg_dsp_engine.dart';
import '../services/sound_service.dart';
import '../state/game_state.dart';
import '../theme/app_theme.dart';

class _QeegChallengeItem {
  final QeegCorticalPreset preset;
  final bool injectMains;
  final String clueKey;
  final List<String> optionKeys;
  final int correctIndex;
  final String pearlKey;

  const _QeegChallengeItem({
    required this.preset,
    this.injectMains = false,
    required this.clueKey,
    required this.optionKeys,
    required this.correctIndex,
    required this.pearlKey,
  });
}

/// Interactive 2D Scalp Topomap + Real-Time FFT Power Spectral Density (qEEG) Lab.
/// Inspired by open-source neurophysiology frameworks (MNE-Python, EEG-DB/eeg-simulator,
/// and briantlord/eeg-state-simulator).
class TopomapFftLabScreen extends StatefulWidget {
  final GameState gameState;

  const TopomapFftLabScreen({super.key, required this.gameState});

  @override
  State<TopomapFftLabScreen> createState() => _TopomapFftLabScreenState();
}

class _TopomapFftLabScreenState extends State<TopomapFftLabScreen>
    with SingleTickerProviderStateMixin {
  static const List<_QeegChallengeItem> _challenges = [
    _QeegChallengeItem(
      preset: QeegCorticalPreset.eyesClosedAlpha,
      clueKey: 'qeeg_ch1_clue',
      optionKeys: [
        'qeeg_preset_alpha',
        'qeeg_preset_beta',
        'qeeg_preset_n3',
        'qeeg_preset_ltemp',
      ],
      correctIndex: 0,
      pearlKey: 'qeeg_ch1_pearl',
    ),
    _QeegChallengeItem(
      preset: QeegCorticalPreset.leftTemporalFocus,
      clueKey: 'qeeg_ch2_clue',
      optionKeys: [
        'qeeg_preset_absence',
        'qeeg_preset_ltemp',
        'qeeg_preset_alpha',
        'qeeg_preset_ischemia',
      ],
      correctIndex: 1,
      pearlKey: 'qeeg_ch2_pearl',
    ),
    _QeegChallengeItem(
      preset: QeegCorticalPreset.rightMcaIschemia,
      clueKey: 'qeeg_ch3_clue',
      optionKeys: [
        'qeeg_preset_beta',
        'qeeg_preset_alpha',
        'qeeg_preset_ischemia',
        'qeeg_preset_absence',
      ],
      correctIndex: 2,
      pearlKey: 'qeeg_ch3_pearl',
    ),
    _QeegChallengeItem(
      preset: QeegCorticalPreset.absence3Hz,
      clueKey: 'qeeg_ch4_clue',
      optionKeys: [
        'qeeg_preset_absence',
        'qeeg_preset_n3',
        'qeeg_preset_ltemp',
        'qeeg_preset_beta',
      ],
      correctIndex: 0,
      pearlKey: 'qeeg_ch4_pearl',
    ),
    _QeegChallengeItem(
      preset: QeegCorticalPreset.eyesOpenBeta,
      clueKey: 'qeeg_ch5_clue',
      optionKeys: [
        'qeeg_preset_n3',
        'qeeg_preset_alpha',
        'qeeg_preset_ischemia',
        'qeeg_preset_beta',
      ],
      correctIndex: 3,
      pearlKey: 'qeeg_ch5_pearl',
    ),
    _QeegChallengeItem(
      preset: QeegCorticalPreset.eyesClosedAlpha,
      injectMains: true,
      clueKey: 'qeeg_ch6_clue',
      optionKeys: [
        'qeeg_ch6_o0',
        'qeeg_ch6_o1',
        'qeeg_ch6_o2',
        'qeeg_ch6_o3',
      ],
      correctIndex: 1,
      pearlKey: 'qeeg_ch6_pearl',
    ),
  ];

  late final AnimationController _animCtrl;
  bool _challengeMode = false;

  // Explore Sandbox state
  QeegCorticalPreset _selectedPreset = QeegCorticalPreset.eyesClosedAlpha;
  bool _injectMains50Hz = false;

  // Challenge mode state
  int _challengeIdx = 0;
  int? _pickedOption;
  int _score = 0;
  bool _challengeDone = false;
  int _xpAwarded = 0;
  int _coinsAwarded = 0;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    super.dispose();
  }

  QeegCorticalPreset get _activePreset =>
      _challengeMode ? _challenges[_challengeIdx].preset : _selectedPreset;

  bool get _activeMains =>
      _challengeMode ? _challenges[_challengeIdx].injectMains : _injectMains50Hz;

  String _presetTitleKey(QeegCorticalPreset p) {
    switch (p) {
      case QeegCorticalPreset.eyesClosedAlpha:
        return 'qeeg_preset_alpha';
      case QeegCorticalPreset.eyesOpenBeta:
        return 'qeeg_preset_beta';
      case QeegCorticalPreset.deepSleepN3:
        return 'qeeg_preset_n3';
      case QeegCorticalPreset.leftTemporalFocus:
        return 'qeeg_preset_ltemp';
      case QeegCorticalPreset.absence3Hz:
        return 'qeeg_preset_absence';
      case QeegCorticalPreset.rightMcaIschemia:
        return 'qeeg_preset_ischemia';
    }
  }

  String _presetDescKey(QeegCorticalPreset p) {
    switch (p) {
      case QeegCorticalPreset.eyesClosedAlpha:
        return 'qeeg_preset_alpha_d';
      case QeegCorticalPreset.eyesOpenBeta:
        return 'qeeg_preset_beta_d';
      case QeegCorticalPreset.deepSleepN3:
        return 'qeeg_preset_n3_d';
      case QeegCorticalPreset.leftTemporalFocus:
        return 'qeeg_preset_ltemp_d';
      case QeegCorticalPreset.absence3Hz:
        return 'qeeg_preset_absence_d';
      case QeegCorticalPreset.rightMcaIschemia:
        return 'qeeg_preset_ischemia_d';
    }
  }

  void _pickChallengeOption(int idx) {
    if (_pickedOption != null) return;
    final item = _challenges[_challengeIdx];
    final right = idx == item.correctIndex;
    setState(() {
      _pickedOption = idx;
      if (right) _score++;
    });
    if (right) {
      SoundService.instance.playCorrect();
    } else {
      SoundService.instance.playWrong();
    }
  }

  Future<void> _nextChallenge() async {
    if (_challengeIdx < _challenges.length - 1) {
      setState(() {
        _challengeIdx++;
        _pickedOption = null;
      });
      return;
    }
    final res = await widget.gameState.recordQeegLabResult(
      correctCount: _score,
      totalCases: _challenges.length,
    );
    SoundService.instance.playVictory();
    if (!mounted) return;
    setState(() {
      _xpAwarded = res.xpAwarded;
      _coinsAwarded = res.coinsAwarded;
      _challengeDone = true;
    });
  }

  void _resetChallenge() {
    setState(() {
      _challengeIdx = 0;
      _pickedOption = null;
      _score = 0;
      _challengeDone = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final epoch = EegDspEngine.synthesizeEpoch(
      _activePreset,
      injectMains50Hz: _activeMains,
    );
    final spectrum = EegDspEngine.computePowerSpectrum(epoch);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.tr('qeeg_lab_title')),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
          children: [
            // Mode Switcher: Explore Sandbox vs Clinical Challenge
            Row(
              children: [
                Expanded(
                  child: ChoiceChip(
                    key: const Key('qeeg_mode_explore'),
                    label: Center(child: Text(l10n.tr('qeeg_mode_explore'))),
                    selected: !_challengeMode,
                    selectedColor: AppColors.cyan.withValues(alpha: 0.22),
                    backgroundColor: AppColors.surface,
                    labelStyle: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 12.5,
                      color: !_challengeMode
                          ? AppColors.cyan
                          : AppColors.textSecondary,
                    ),
                    onSelected: (_) => setState(() => _challengeMode = false),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ChoiceChip(
                    key: const Key('qeeg_mode_challenge'),
                    label: Center(child: Text(l10n.tr('qeeg_mode_challenge'))),
                    selected: _challengeMode,
                    selectedColor: AppColors.gold.withValues(alpha: 0.22),
                    backgroundColor: AppColors.surface,
                    labelStyle: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 12.5,
                      color: _challengeMode
                          ? AppColors.gold
                          : AppColors.textSecondary,
                    ),
                    onSelected: (_) => setState(() => _challengeMode = true),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            if (_challengeMode && _challengeDone) ...[
              Container(
                key: const Key('qeeg_challenge_summary'),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(20),
                  border:
                      Border.all(color: AppColors.phosphorGreen, width: 1.5),
                ),
                child: Column(
                  children: [
                    const Icon(Icons.radar_rounded,
                        color: AppColors.phosphorGreen, size: 46),
                    const SizedBox(height: 8),
                    Text(
                      l10n.tr('qeeg_challenge_done'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '$_score / ${_challenges.length}  •  +$_xpAwarded XP  •  +$_coinsAwarded NP',
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.phosphorGreen,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: _resetChallenge,
                            child: Text(l10n.tr('summary_play_again')),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () => Navigator.of(context).pop(),
                            child: Text(l10n.tr('summary_back_home')),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ] else ...[
              // Live 2D Topomap + Biomarker Strip Card
              Container(
                key: const Key('qeeg_topomap_panel'),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFF060C16),
                  borderRadius: BorderRadius.circular(18),
                  border:
                      Border.all(color: AppColors.cyan.withValues(alpha: 0.55)),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.blur_circular_rounded,
                            color: AppColors.cyan, size: 18),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            l10n.tr('qeeg_topomap_heading'),
                            style: const TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.cyan,
                            ),
                          ),
                        ),
                        if (_challengeMode)
                          Text(
                            '${_challengeIdx + 1}/${_challenges.length}',
                            style: const TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.gold,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 210,
                      width: double.infinity,
                      child: AnimatedBuilder(
                        animation: _animCtrl,
                        builder: (_, _) {
                          final field = EegDspEngine.scalpFieldForPreset(
                            _activePreset,
                            phaseRad: _animCtrl.value * 2 * pi,
                            injectMains50Hz: _activeMains,
                          );
                          return CustomPaint(
                            painter: _TopomapPainter(electrodeValues: field),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 10),
                    // Live Biomarker Chips: Peak Hz | ADR | SEF95
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      alignment: WrapAlignment.center,
                      children: [
                        _MetricChip(
                          label:
                              'Peak: ${spectrum.peakFreqHz.toStringAsFixed(1)} Hz',
                          color: AppColors.phosphorGreen,
                        ),
                        _MetricChip(
                          label:
                              'ADR: ${spectrum.alphaDeltaRatio.clamp(0.0, 99.9).toStringAsFixed(2)}',
                          color: AppColors.cyan,
                        ),
                        _MetricChip(
                          label:
                              'SEF95: ${spectrum.sef95Hz.toStringAsFixed(1)} Hz',
                          color: AppColors.amber,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // Live Radix-2 FFT Power Spectral Density (PSD) Panel
              Container(
                key: const Key('qeeg_fft_panel'),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFF060C16),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: AppColors.teal.withValues(alpha: 0.5),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.tr('qeeg_fft_heading'),
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.teal,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 118,
                      width: double.infinity,
                      child: CustomPaint(
                        painter: _FftPsdPainter(analysis: spectrum),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _BandMiniBar(
                            label: 'δ',
                            pct: spectrum.deltaPct,
                            color: AppColors.coral,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: _BandMiniBar(
                            label: 'θ',
                            pct: spectrum.thetaPct,
                            color: AppColors.amber,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: _BandMiniBar(
                            label: 'α',
                            pct: spectrum.alphaPct,
                            color: AppColors.phosphorGreen,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: _BandMiniBar(
                            label: 'β',
                            pct: spectrum.betaPct,
                            color: AppColors.cyan,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: _BandMiniBar(
                            label: 'γ',
                            pct: spectrum.gammaPct,
                            color: AppColors.gold,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              if (!_challengeMode) ...[
                // Explore Sandbox Controls
                Material(
                  color: AppColors.surface,
                  clipBehavior: Clip.antiAlias,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                    side: const BorderSide(color: AppColors.border),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.tr('qeeg_select_state'),
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: QeegCorticalPreset.values.map((p) {
                            final sel = p == _selectedPreset;
                            return ChoiceChip(
                              key: Key('qeeg_preset_${p.name}'),
                              label: Text(l10n.tr(_presetTitleKey(p))),
                              selected: sel,
                              selectedColor:
                                  AppColors.teal.withValues(alpha: 0.22),
                              backgroundColor: AppColors.bg,
                              labelStyle: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: sel
                                    ? AppColors.teal
                                    : AppColors.textSecondary,
                              ),
                              onSelected: (_) {
                                SoundService.instance.playClick();
                                setState(() => _selectedPreset = p);
                              },
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 8),
                        SwitchListTile(
                          key: const Key('qeeg_mains_toggle'),
                          contentPadding: EdgeInsets.zero,
                          value: _injectMains50Hz,
                          activeThumbColor: AppColors.coral,
                          title: Text(
                            l10n.tr('qeeg_inject_50hz'),
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          subtitle: Text(
                            l10n.tr('qeeg_inject_50hz_d'),
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          onChanged: (v) => setState(() => _injectMains50Hz = v),
                        ),
                        const Divider(),
                        Text(
                          l10n.tr(_presetDescKey(_selectedPreset)),
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppColors.textSecondary,
                            height: 1.45,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          l10n.tr('qeeg_oss_credit'),
                          style: const TextStyle(
                            fontSize: 10.5,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ] else ...[
                // Challenge Diagnosis Panel
                Builder(
                  builder: (context) {
                    final item = _challenges[_challengeIdx];
                    final answered = _pickedOption != null;
                    final isRight =
                        answered && _pickedOption == item.correctIndex;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          l10n.tr(item.clueKey),
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 10),
                        for (int i = 0; i < item.optionKeys.length; i++)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: InkWell(
                              key: Key('qeeg_ch_opt_$i'),
                              borderRadius: BorderRadius.circular(14),
                              onTap: answered
                                  ? null
                                  : () => _pickChallengeOption(i),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12,
                                ),
                                decoration: BoxDecoration(
                                  color: answered && i == item.correctIndex
                                      ? AppColors.phosphorGreen
                                          .withValues(alpha: 0.14)
                                      : answered && i == _pickedOption
                                          ? AppColors.coral
                                              .withValues(alpha: 0.14)
                                          : AppColors.surface,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: answered && i == item.correctIndex
                                        ? AppColors.phosphorGreen
                                        : answered && i == _pickedOption
                                            ? AppColors.coral
                                            : AppColors.border,
                                    width: answered &&
                                            (i == item.correctIndex ||
                                                i == _pickedOption)
                                        ? 1.6
                                        : 1,
                                  ),
                                ),
                                child: Text(
                                  l10n.tr(item.optionKeys[i]),
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        if (answered) ...[
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceElevated,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: (isRight
                                        ? AppColors.phosphorGreen
                                        : AppColors.amber)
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
                                    fontSize: 13,
                                    color: isRight
                                        ? AppColors.phosphorGreen
                                        : AppColors.coral,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  l10n.tr(item.pearlKey),
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                    height: 1.4,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
                          ElevatedButton.icon(
                            key: const Key('qeeg_ch_next_btn'),
                            onPressed: _nextChallenge,
                            icon: const Icon(Icons.arrow_forward_rounded),
                            label: Text(
                              _challengeIdx < _challenges.length - 1
                                  ? l10n.tr('game_next_case')
                                  : l10n.tr('game_finish_shift'),
                            ),
                          ),
                        ],
                      ],
                    );
                  },
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

/// MNE-Python-style 2D Scalp Topomap painter using IDW interpolation across 19
/// standard 10-20 electrodes with a diverging clinical heatmap (Blue / Dark / Red).
class _TopomapPainter extends CustomPainter {
  final Map<String, double> electrodeValues;

  const _TopomapPainter({required this.electrodeValues});

  @override
  void paint(Canvas canvas, Size size) {
    final radius = min(size.width, size.height) * 0.42;
    final center = Offset(size.width / 2, size.height / 2 + 4);

    // Draw ears & nose outline behind head circle
    final outlinePaint = Paint()
      ..color = AppColors.textSecondary.withValues(alpha: 0.7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;

    // Nose triangle at top
    final nose = Path()
      ..moveTo(center.dx - radius * 0.13, center.dy - radius * 0.98)
      ..lineTo(center.dx, center.dy - radius * 1.13)
      ..lineTo(center.dx + radius * 0.13, center.dy - radius * 0.98);
    canvas.drawPath(nose, outlinePaint);

    // Left & Right ear arcs
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(center.dx - radius * 1.03, center.dy),
        width: radius * 0.14,
        height: radius * 0.34,
      ),
      outlinePaint,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(center.dx + radius * 1.03, center.dy),
        width: radius * 0.14,
        height: radius * 0.34,
      ),
      outlinePaint,
    );

    // Clip to scalp circle & paint smooth IDW heatmap cells
    canvas.save();
    canvas.clipPath(
      Path()..addOval(Rect.fromCircle(center: center, radius: radius)),
    );

    const gridN = 28;
    final cellW = (radius * 2) / gridN;
    final cellPaint = Paint()..style = PaintingStyle.fill;

    for (int gy = 0; gy < gridN; gy++) {
      final ny = -1.0 + (gy + 0.5) * (2.0 / gridN);
      for (int gx = 0; gx < gridN; gx++) {
        final nx = -1.0 + (gx + 0.5) * (2.0 / gridN);
        if (nx * nx + ny * ny > 1.05) continue;
        final val =
            EegDspEngine.interpolateScalpValue(nx, ny, electrodeValues);
        cellPaint.color = _divergingHeatmapColor(val);
        canvas.drawRect(
          Rect.fromLTWH(
            center.dx - radius + gx * cellW - 0.5,
            center.dy - radius + gy * cellW - 0.5,
            cellW + 1.2,
            cellW + 1.2,
          ),
          cellPaint,
        );
      }
    }

    // Subtle concentric contour rings
    final contourPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.14)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;
    canvas.drawCircle(center, radius * 0.45, contourPaint);
    canvas.drawCircle(center, radius * 0.78, contourPaint);

    canvas.restore();

    // Crisp scalp circle border
    canvas.drawCircle(center, radius, outlinePaint);

    // Draw all 19 10-20 electrode dots & labels
    final dotFill = Paint()..color = const Color(0xFF0A111D);
    final dotStroke = Paint()
      ..color = Colors.white.withValues(alpha: 0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    for (final e in EegDspEngine.electrodes19) {
      final pt = Offset(center.dx + e.x * radius, center.dy + e.y * radius);
      canvas.drawCircle(pt, 3.0, dotFill);
      canvas.drawCircle(pt, 3.0, dotStroke);

      final tp = TextPainter(
        text: TextSpan(
          text: e.label,
          style: const TextStyle(
            fontFamily: 'monospace',
            fontSize: 7.8,
            fontWeight: FontWeight.w800,
            color: Colors.white,
            shadows: [Shadow(color: Colors.black, blurRadius: 3)],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(pt.dx - tp.width / 2, pt.dy + 3.5));
    }
  }

  /// Medical RdBu-inspired diverging colormap:
  /// -1.0 (negative dipole) = Deep Cobalt/Cyan
  ///  0.0 (neutral)         = Slate Teal
  /// +1.0 (positive/power)  = Warm Amber/Coral
  static Color _divergingHeatmapColor(double v) {
    final c = v.clamp(-1.0, 1.0);
    if (c < 0) {
      return Color.lerp(
        const Color(0xFF153147),
        const Color(0xFF00B4FF),
        -c,
      )!;
    }
    return Color.lerp(
      const Color(0xFF153147),
      const Color(0xFFFF5A5F),
      c,
    )!;
  }

  @override
  bool shouldRepaint(covariant _TopomapPainter old) => true;
}

/// Real-Time FFT Power Spectral Density (0–55 Hz) painter with clinical band shading.
class _FftPsdPainter extends CustomPainter {
  final SpectralAnalysis analysis;

  const _FftPsdPainter({required this.analysis});

  @override
  void paint(Canvas canvas, Size size) {
    const maxHz = 55.0;
    const bottomPad = 18.0;
    final plotH = size.height - bottomPad;

    // Band background shading
    void shadeBand(double f0, double f1, Color color) {
      final x0 = (f0 / maxHz) * size.width;
      final x1 = (f1 / maxHz) * size.width;
      canvas.drawRect(
        Rect.fromLTRB(x0, 0, x1, plotH),
        Paint()..color = color.withValues(alpha: 0.08),
      );
    }

    shadeBand(0.5, 4.0, AppColors.coral);
    shadeBand(4.0, 8.0, AppColors.amber);
    shadeBand(8.0, 13.0, AppColors.phosphorGreen);
    shadeBand(13.0, 30.0, AppColors.cyan);
    shadeBand(30.0, 45.0, AppColors.gold);

    // Build PSD curve
    final linePath = Path();
    final fillPath = Path()..moveTo(0, plotH);
    bool started = false;
    for (int i = 0; i < analysis.freqsHz.length; i++) {
      final f = analysis.freqsHz[i];
      if (f > maxHz) break;
      final x = (f / maxHz) * size.width;
      final y = plotH - (analysis.normalizedPsd[i] * (plotH - 8)) - 2;
      if (!started) {
        linePath.moveTo(x, y);
        started = true;
      } else {
        linePath.lineTo(x, y);
      }
      fillPath.lineTo(x, y);
    }
    fillPath
      ..lineTo(size.width, plotH)
      ..close();

    canvas.drawPath(
      fillPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppColors.teal.withValues(alpha: 0.45),
            AppColors.teal.withValues(alpha: 0.02),
          ],
        ).createShader(Rect.fromLTWH(0, 0, size.width, plotH)),
    );
    canvas.drawPath(
      linePath,
      Paint()
        ..color = AppColors.teal
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );

    // Axis line + Hz tick labels
    canvas.drawLine(
      Offset(0, plotH),
      Offset(size.width, plotH),
      Paint()
        ..color = AppColors.border
        ..strokeWidth = 1.0,
    );
    for (final hz in const [0, 4, 8, 13, 20, 30, 40, 50]) {
      final x = (hz / maxHz) * size.width;
      final tp = TextPainter(
        text: TextSpan(
          text: '${hz}Hz',
          style: TextStyle(
            fontFamily: 'monospace',
            fontSize: 8.2,
            fontWeight: hz == 50 ? FontWeight.w800 : FontWeight.w600,
            color: hz == 50 ? AppColors.coral : AppColors.textMuted,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final dx = (x - tp.width / 2).clamp(0.0, size.width - tp.width);
      tp.paint(canvas, Offset(dx, plotH + 4));
    }
  }

  @override
  bool shouldRepaint(covariant _FftPsdPainter old) =>
      old.analysis.peakFreqHz != analysis.peakFreqHz ||
      old.analysis.deltaPct != analysis.deltaPct ||
      old.analysis.alphaPct != analysis.alphaPct;
}

class _MetricChip extends StatelessWidget {
  final String label;
  final Color color;

  const _MetricChip({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: 'monospace',
          fontSize: 10.5,
          fontWeight: FontWeight.w800,
          color: color,
        ),
      ),
    );
  }
}

class _BandMiniBar extends StatelessWidget {
  final String label;
  final double pct;
  final Color color;

  const _BandMiniBar({
    required this.label,
    required this.pct,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          '$label ${pct.round()}%',
          style: TextStyle(
            fontFamily: 'monospace',
            fontSize: 10,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: (pct / 100.0).clamp(0.0, 1.0),
            minHeight: 6,
            backgroundColor: AppColors.surface,
            color: color,
          ),
        ),
      ],
    );
  }
}
