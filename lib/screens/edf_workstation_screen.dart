import 'dart:math';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../l10n/app_localizations.dart';
import '../services/ad_service.dart';
import '../services/sound_service.dart';
import '../state/game_state.dart';
import '../theme/app_theme.dart';
import '../widgets/ad_banner_slot.dart';

/// Supported live EEG re-referencing montages inspired by EDFbrowser & MNE-Python.
enum EdfMontageMode { bipolar, referential, commonAverage }

/// Supported EDF+ clinical event annotation tags.
enum EdfEventTag { spike, blink, alpha, seizure }

class _EdfRecordingCase {
  final String id;
  final String titleKey;
  final String descKey;
  final String pearlKey;
  final EdfEventTag expectedTag;

  const _EdfRecordingCase({
    required this.id,
    required this.titleKey,
    required this.descKey,
    required this.pearlKey,
    required this.expectedTag,
  });
}

class _EdfAnnotationEntry {
  final double timeSec;
  final EdfEventTag tag;
  final EdfMontageMode montage;
  final bool matchedCase;

  const _EdfAnnotationEntry({
    required this.timeSec,
    required this.tag,
    required this.montage,
    required this.matchedCase,
  });
}

/// Multi-Channel Clinical EEG Montage, Re-Referencing, Live TFR Spectrogram,
/// and EDF+ Annotation Workstation inspired by EDFbrowser, MNE-Python & YASA.
class EdfWorkstationScreen extends StatefulWidget {
  final GameState gameState;

  const EdfWorkstationScreen({super.key, required this.gameState});

  @override
  State<EdfWorkstationScreen> createState() => _EdfWorkstationScreenState();
}

class _EdfWorkstationScreenState extends State<EdfWorkstationScreen>
    with SingleTickerProviderStateMixin {
  static const List<_EdfRecordingCase> _cases = [
    _EdfRecordingCase(
      id: 'edf_c1',
      titleKey: 'edf_case1_t',
      descKey: 'edf_case1_d',
      pearlKey: 'edf_case1_p',
      expectedTag: EdfEventTag.spike,
    ),
    _EdfRecordingCase(
      id: 'edf_c2',
      titleKey: 'edf_case2_t',
      descKey: 'edf_case2_d',
      pearlKey: 'edf_case2_p',
      expectedTag: EdfEventTag.alpha,
    ),
    _EdfRecordingCase(
      id: 'edf_c3',
      titleKey: 'edf_case3_t',
      descKey: 'edf_case3_d',
      pearlKey: 'edf_case3_p',
      expectedTag: EdfEventTag.blink,
    ),
    _EdfRecordingCase(
      id: 'edf_c4',
      titleKey: 'edf_case4_t',
      descKey: 'edf_case4_d',
      pearlKey: 'edf_case4_p',
      expectedTag: EdfEventTag.seizure,
    ),
  ];

  late final AnimationController _controller;
  final Stopwatch _elapsedWatch = Stopwatch();

  int _caseIdx = 0;
  EdfMontageMode _montage = EdfMontageMode.bipolar;
  int _timebaseMmSec = 30; // 15, 30, 60 mm/s
  int _sensitivityUvMm = 7; // 5, 7, 10, 15 µV/mm
  bool _frozen = false;
  bool _showSpectrogram = true;
  String? _feedbackKey;
  bool? _feedbackPositive;

  final Set<String> _solvedCases = {};
  final Set<String> _hintedCases = {};
  final List<_EdfAnnotationEntry> _annotations = [];
  bool _loadingHintAd = false;

  @override
  void initState() {
    super.initState();
    _elapsedWatch.start();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..repeat();
  }

  @override
  void dispose() {
    _elapsedWatch.stop();
    _controller.dispose();
    super.dispose();
  }

  double get _elapsedSec => _elapsedWatch.elapsedMilliseconds / 1000.0;

  void _toggleFreeze() {
    SoundService.instance.playClick();
    setState(() {
      _frozen = !_frozen;
      if (_frozen) {
        _controller.stop(canceled: false);
        _elapsedWatch.stop();
      } else {
        _elapsedWatch.start();
        _controller.repeat();
      }
    });
  }

  _EdfRecordingCase get _activeCase => _cases[_caseIdx];

  List<String> get _channelLabels {
    switch (_montage) {
      case EdfMontageMode.bipolar:
        return const ['Fp1-F7', 'F7-T3', 'T3-T5', 'T5-O1', 'C3-P3'];
      case EdfMontageMode.referential:
        return const ['Fp1-A1', 'F7-A1', 'T3-A1', 'C3-A1', 'O1-A1'];
      case EdfMontageMode.commonAverage:
        return const ['Fp1-AVG', 'F7-AVG', 'T3-AVG', 'C3-AVG', 'O1-AVG'];
    }
  }

  void _selectCase(int index) {
    SoundService.instance.playClick();
    setState(() {
      _caseIdx = index;
      _feedbackKey = null;
      _feedbackPositive = null;
    });
  }

  void _setMontage(EdfMontageMode mode) {
    SoundService.instance.playClick();
    if (widget.gameState.hapticsEnabled) HapticFeedback.selectionClick();
    setState(() => _montage = mode);
  }

  Future<void> _dropAnnotation(EdfEventTag tag) async {
    final targetCase = _activeCase;
    final matched = tag == targetCase.expectedTag;
    final entry = _EdfAnnotationEntry(
      timeSec: _elapsedSec,
      tag: tag,
      montage: _montage,
      matchedCase: matched,
    );

    if (matched) {
      final firstSolve = _solvedCases.add(targetCase.id);
      if (firstSolve) {
        await widget.gameState.addBonusXp(30);
        if (_solvedCases.length == _cases.length) {
          await widget.gameState.markLabSessionCompleted();
          SoundService.instance.playVictory();
        } else {
          SoundService.instance.playCorrect();
        }
      } else {
        SoundService.instance.playCorrect();
      }
      if (widget.gameState.hapticsEnabled) HapticFeedback.lightImpact();
    } else {
      SoundService.instance.playWrong();
      if (widget.gameState.hapticsEnabled) HapticFeedback.heavyImpact();
    }

    if (!mounted) return;
    setState(() {
      _annotations.insert(0, entry);
      if (_annotations.length > 8) _annotations.removeLast();
      if (_activeCase.id == targetCase.id) {
        _feedbackKey = matched ? targetCase.pearlKey : 'edf_annotate_mismatch';
        _feedbackPositive = matched;
      }
    });
  }

  String _tagLabel(AppLocalizations l10n, EdfEventTag tag) {
    switch (tag) {
      case EdfEventTag.spike:
        return l10n.tr('edf_tag_spike');
      case EdfEventTag.blink:
        return l10n.tr('edf_tag_blink');
      case EdfEventTag.alpha:
        return l10n.tr('edf_tag_alpha');
      case EdfEventTag.seizure:
        return l10n.tr('edf_tag_seizure');
    }
  }

  Color _tagColor(EdfEventTag tag) {
    switch (tag) {
      case EdfEventTag.spike:
        return AppColors.coral;
      case EdfEventTag.blink:
        return AppColors.amber;
      case EdfEventTag.alpha:
        return AppColors.phosphorGreen;
      case EdfEventTag.seizure:
        return AppColors.cyan;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      bottomNavigationBar: const SafeArea(top: false, child: AdBannerSlot()),
      appBar: AppBar(
        title: Text(l10n.tr('edf_title')),
        actions: [
          Container(
            margin: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.phosphorGreen.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppColors.phosphorGreen.withValues(alpha: 0.45),
              ),
            ),
            child: Center(
              child: Text(
                '${_solvedCases.length}/${_cases.length} EDF+',
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.phosphorGreen,
                ),
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
        children: [
          // Case Selector Pills (4 Clinical EDF+ Recordings)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: List.generate(_cases.length, (i) {
                final c = _cases[i];
                final active = i == _caseIdx;
                final solved = _solvedCases.contains(c.id);
                return Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: ChoiceChip(
                    key: Key('edf_case_tab_$i'),
                    selected: active,
                    avatar: solved
                        ? const Icon(Icons.check_circle,
                            size: 16, color: AppColors.phosphorGreen)
                        : null,
                    label: Text(l10n.tr(c.titleKey)),
                    onSelected: (_) => _selectCase(i),
                  ),
                );
              }),
            ),
          ),
          const SizedBox(height: 10),

          // Live Montage Re-Referencing Bar (EDFbrowser / MNE-Python)
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.hub_rounded,
                        size: 16, color: AppColors.teal),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        l10n.tr('edf_montage_label'),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    // Freeze / Live button
                    GestureDetector(
                      key: const Key('edf_freeze_btn'),
                      onTap: _toggleFreeze,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: (_frozen ? AppColors.amber : AppColors.teal)
                              .withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: (_frozen ? AppColors.amber : AppColors.teal)
                                .withValues(alpha: 0.55),
                          ),
                        ),
                        child: Text(
                          _frozen ? 'FREEZE' : 'LIVE',
                          style: TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 10.5,
                            fontWeight: FontWeight.w900,
                            color: _frozen ? AppColors.amber : AppColors.teal,
                          ),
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
                    ChoiceChip(
                      key: const Key('edf_montage_bipolar'),
                      selected: _montage == EdfMontageMode.bipolar,
                      label: Text(l10n.tr('edf_m_bipolar')),
                      onSelected: (_) => _setMontage(EdfMontageMode.bipolar),
                    ),
                    ChoiceChip(
                      key: const Key('edf_montage_referential'),
                      selected: _montage == EdfMontageMode.referential,
                      label: Text(l10n.tr('edf_m_ref')),
                      onSelected: (_) =>
                          _setMontage(EdfMontageMode.referential),
                    ),
                    ChoiceChip(
                      key: const Key('edf_montage_car'),
                      selected: _montage == EdfMontageMode.commonAverage,
                      label: Text(l10n.tr('edf_m_car')),
                      onSelected: (_) =>
                          _setMontage(EdfMontageMode.commonAverage),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                // Timebase + Sensitivity + TFR Spectrogram Toggle
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    ActionChip(
                      key: const Key('edf_speed_chip'),
                      label: Text('$_timebaseMmSec mm/s'),
                      onPressed: () {
                        SoundService.instance.playClick();
                        setState(() {
                          _timebaseMmSec = _timebaseMmSec == 30
                              ? 60
                              : (_timebaseMmSec == 60 ? 15 : 30);
                        });
                      },
                    ),
                    ActionChip(
                      key: const Key('edf_gain_chip'),
                      label: Text('$_sensitivityUvMm µV/mm'),
                      onPressed: () {
                        SoundService.instance.playClick();
                        setState(() {
                          const steps = [5, 7, 10, 15];
                          final next = (steps.indexOf(_sensitivityUvMm) + 1) %
                              steps.length;
                          _sensitivityUvMm = steps[next];
                        });
                      },
                    ),
                    FilterChip(
                      key: const Key('edf_tfr_toggle'),
                      selected: _showSpectrogram,
                      label: Text(l10n.tr('edf_tfr_label')),
                      onSelected: (v) {
                        SoundService.instance.playClick();
                        setState(() => _showSpectrogram = v);
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // 5-Channel Live Polygraph Monitor (EDFbrowser / MNE-Python style)
          Container(
            key: const Key('edf_polygraph_monitor'),
            height: 250,
            decoration: BoxDecoration(
              color: const Color(0xFF050B14),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.teal.withValues(alpha: 0.4)),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(15),
              child: AnimatedBuilder(
                animation: _controller,
                builder: (_, _) => CustomPaint(
                  size: const Size(double.infinity, 250),
                  painter: _EdfPolygraphPainter(
                    phase: _controller.value,
                    caseIndex: _caseIdx,
                    montage: _montage,
                    channelLabels: _channelLabels,
                    timebaseMmSec: _timebaseMmSec,
                    sensitivityUvMm: _sensitivityUvMm,
                  ),
                ),
              ),
            ),
          ),

          // Live Time-Frequency Spectrogram (YASA / MNE-Python TFR Heatmap)
          if (_showSpectrogram) ...[
            const SizedBox(height: 10),
            Container(
              key: const Key('edf_tfr_spectrogram'),
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
              decoration: BoxDecoration(
                color: const Color(0xFF050B14),
                borderRadius: BorderRadius.circular(14),
                border:
                    Border.all(color: AppColors.cyan.withValues(alpha: 0.38)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.gradient_rounded,
                          size: 14, color: AppColors.cyan),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          l10n.tr('edf_tfr_title'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.cyan,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Text(
                        '0.5 – 32 Hz • dB',
                        style: TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 10,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  SizedBox(
                    height: 66,
                    width: double.infinity,
                    child: AnimatedBuilder(
                      animation: _controller,
                      builder: (_, _) => CustomPaint(
                        painter: _TfrSpectrogramPainter(
                          phase: _controller.value,
                          caseIndex: _caseIdx,
                          timebaseMmSec: _timebaseMmSec,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),

          // Clinical Task & EDF+ Annotation Toolbar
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
                  l10n.tr(_activeCase.descKey),
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    height: 1.38,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  l10n.tr('edf_annotate_prompt'),
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _AnnotateBtn(
                      key: const Key('edf_annotate_spike'),
                      label: l10n.tr('edf_tag_spike'),
                      color: AppColors.coral,
                      onTap: () => _dropAnnotation(EdfEventTag.spike),
                    ),
                    _AnnotateBtn(
                      key: const Key('edf_annotate_alpha'),
                      label: l10n.tr('edf_tag_alpha'),
                      color: AppColors.phosphorGreen,
                      onTap: () => _dropAnnotation(EdfEventTag.alpha),
                    ),
                    _AnnotateBtn(
                      key: const Key('edf_annotate_blink'),
                      label: l10n.tr('edf_tag_blink'),
                      color: AppColors.amber,
                      onTap: () => _dropAnnotation(EdfEventTag.blink),
                    ),
                    _AnnotateBtn(
                      key: const Key('edf_annotate_seizure'),
                      label: l10n.tr('edf_tag_seizure'),
                      color: AppColors.cyan,
                      onTap: () => _dropAnnotation(EdfEventTag.seizure),
                    ),
                  ],
                ),
                if (!_solvedCases.contains(_activeCase.id) &&
                    !_hintedCases.contains(_activeCase.id)) ...[
                  const SizedBox(height: 8),
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: TextButton.icon(
                      key: const Key('edf_hint_ad_btn'),
                      onPressed: _loadingHintAd
                          ? null
                          : () async {
                              final targetCase = _activeCase;
                              setState(() => _loadingHintAd = true);
                              try {
                                final earned = await AdService.instance
                                    .showRewardedAd(context);
                                if (earned && mounted) {
                                  SoundService.instance.playLifeline();
                                  setState(() {
                                    _hintedCases.add(targetCase.id);
                                    if (_activeCase.id == targetCase.id) {
                                      _feedbackKey = targetCase.pearlKey;
                                      _feedbackPositive = true;
                                    }
                                  });
                                }
                              } finally {
                                if (mounted) {
                                  setState(() => _loadingHintAd = false);
                                } else {
                                  _loadingHintAd = false;
                                }
                              }
                            },
                      icon: const Icon(Icons.play_circle_outline,
                          size: 16, color: AppColors.amber),
                      label: Text(
                        l10n.tr('edf_hint_ad_btn'),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.amber,
                        ),
                      ),
                    ),
                  ),
                ],
                if (_feedbackKey != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: (_feedbackPositive == true
                              ? AppColors.phosphorGreen
                              : AppColors.coral)
                          .withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: (_feedbackPositive == true
                                ? AppColors.phosphorGreen
                                : AppColors.coral)
                            .withValues(alpha: 0.5),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          _feedbackPositive == true
                              ? Icons.check_circle_rounded
                              : Icons.error_outline_rounded,
                          size: 18,
                          color: _feedbackPositive == true
                              ? AppColors.phosphorGreen
                              : AppColors.coral,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            l10n.tr(_feedbackKey!),
                            style: const TextStyle(
                              fontSize: 12.5,
                              height: 1.38,
                              color: AppColors.textPrimary,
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

          // EDF+ Event Annotation Log (EDFbrowser Annotation Editor Style)
          if (_annotations.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.bookmark_added_rounded,
                          size: 16, color: AppColors.teal),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          l10n.tr('edf_log_title'),
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ..._annotations.map((entry) => Padding(
                        padding: const EdgeInsets.only(bottom: 5),
                        child: Row(
                          children: [
                            Text(
                              '+${entry.timeSec.toStringAsFixed(1)}s',
                              textDirection: TextDirection.ltr,
                              style: const TextStyle(
                                fontFamily: 'monospace',
                                fontSize: 11,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Align(
                                alignment: AlignmentDirectional.centerStart,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 7, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: _tagColor(entry.tag)
                                        .withValues(alpha: 0.16),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    _tagLabel(l10n, entry.tag),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      color: _tagColor(entry.tag),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Icon(
                              entry.matchedCase
                                  ? Icons.verified_rounded
                                  : Icons.close_rounded,
                              size: 15,
                              color: entry.matchedCase
                                  ? AppColors.phosphorGreen
                                  : AppColors.coral,
                            ),
                          ],
                        ),
                      )),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _AnnotateBtn extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _AnnotateBtn({
    super.key,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onTap,
      icon: Icon(Icons.flag_rounded, size: 15, color: color),
      label: Text(label),
      style: OutlinedButton.styleFrom(
        foregroundColor: color,
        side: BorderSide(color: color.withValues(alpha: 0.55)),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
      ),
    );
  }
}

/// Real mathematical scalp potential generator & live re-referencing polygraph
/// painter (ACNS convention: G1 negative relative to G2 deflects UPWARD).
class _EdfPolygraphPainter extends CustomPainter {
  final double phase;
  final int caseIndex;
  final EdfMontageMode montage;
  final List<String> channelLabels;
  final int timebaseMmSec;
  final int sensitivityUvMm;

  const _EdfPolygraphPainter({
    required this.phase,
    required this.caseIndex,
    required this.montage,
    required this.channelLabels,
    required this.timebaseMmSec,
    required this.sensitivityUvMm,
  });

  /// Returns instantaneous scalp voltage (µV) for `[Fp1, F7, T3, T5, O1, C3, P3]`
  /// (negative = surface negative potential, ACNS upward in referential).
  List<double> _sampleScalpMicrovolts(double tSec) {
    // Low-amplitude background physiological EEG
    final bg0 = 8 * sin(2 * pi * 9.2 * tSec) + 4 * sin(2 * pi * 18.0 * tSec);
    final bg1 = 7 * sin(2 * pi * 8.6 * tSec + 0.7);
    final bg2 = 8 * sin(2 * pi * 9.8 * tSec + 1.4);
    final bg3 = 9 * sin(2 * pi * 10.1 * tSec + 2.1);
    final bg4 = 10 * sin(2 * pi * 10.0 * tSec + 0.3);
    final bg5 = 7 * sin(2 * pi * 11.4 * tSec + 1.1);
    final bg6 = 7 * sin(2 * pi * 9.5 * tSec + 2.6);

    switch (caseIndex) {
      case 0:
        // Left Anterior Temporal Negative Spike Focus maximal at F7
        final cycle = tSec % 1.6;
        final spike = -105.0 * exp(-pow((cycle - 0.55) / 0.032, 2)) +
            28.0 * exp(-pow((cycle - 0.72) / 0.095, 2));
        return [
          bg0 + spike * 0.25, // Fp1
          bg1 + spike * 1.00, // F7 (negative maximum -> phase reversal!)
          bg2 + spike * 0.30, // T3
          bg3 + spike * 0.05, // T5
          bg4, // O1
          bg5 + spike * 0.10, // C3
          bg6, // P3
        ];
      case 1:
        // Normal Posterior Dominant Alpha (10 Hz) maximal at O1, blocks on eye opening
        final eyesClosed = ((tSec % 4.0) < 2.7) ? 1.0 : 0.18;
        final alpha = 42.0 * eyesClosed * sin(2 * pi * 10.0 * tSec);
        return [
          bg0 * 0.6,
          bg1 * 0.7,
          bg2 * 0.8 + alpha * 0.15,
          bg3 + alpha * 0.55,
          bg4 + alpha * 1.0, // O1 maximal
          bg5 + alpha * 0.2,
          bg6 + alpha * 0.45,
        ];
      case 2:
        // Bifrontal Eye Blink Artifact (Cornea-positive slow deflection at Fp1)
        final cycle = tSec % 2.1;
        final blink = 115.0 * exp(-pow((cycle - 0.85) / 0.13, 2));
        return [
          bg0 + blink * 1.0, // Fp1 maximal positive
          bg1 + blink * 0.42, // F7 moderate spread
          bg2 + blink * 0.10,
          bg3,
          bg4 + 14.0 * sin(2 * pi * 10.0 * tSec),
          bg5 + blink * 0.14,
          bg6,
        ];
      default:
        // Generalized 3 Hz Spike-and-Wave Absence Burst
        final burstEnv = ((tSec % 3.2) > 0.6 && (tSec % 3.2) < 2.6) ? 1.0 : 0.1;
        final sub = tSec % (1.0 / 3.0);
        final sw = burstEnv *
            (-92.0 * exp(-pow((sub - 0.05) / 0.018, 2)) -
                55.0 * sin(2 * pi * 3.0 * tSec));
        return [
          bg0 + sw * 1.00,
          bg1 + sw * 0.90,
          bg2 + sw * 0.78,
          bg3 + sw * 0.65,
          bg4 + sw * 0.55,
          bg5 + sw * 0.88,
          bg6 + sw * 0.72,
        ];
    }
  }

  /// Applies the selected EEG re-referencing montage to the 7 scalp voltages
  /// `[Fp1, F7, T3, T5, O1, C3, P3]` and outputs 5 display channels.
  List<double> _applyMontage(List<double> v) {
    switch (montage) {
      case EdfMontageMode.bipolar:
        // Longitudinal Bipolar: Fp1-F7, F7-T3, T3-T5, T5-O1, C3-P3
        return [
          v[0] - v[1],
          v[1] - v[2],
          v[2] - v[3],
          v[3] - v[4],
          v[5] - v[6],
        ];
      case EdfMontageMode.referential:
        // Ipsilateral Ear A1 (assumed ~0 µV quiet reference)
        return [v[0], v[1], v[2], v[5], v[4]];
      case EdfMontageMode.commonAverage:
        final avg = v.fold<double>(0.0, (a, b) => a + b) / v.length;
        return [v[0] - avg, v[1] - avg, v[2] - avg, v[5] - avg, v[4] - avg];
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    const leftMargin = 62.0;
    final plotWidth = size.width - leftMargin - 10;

    // Clinical 200ms minor & 1s major paper grid
    final secondsVisible = 4.0 * (30.0 / timebaseMmSec);
    final minorPaint = Paint()
      ..color = AppColors.teal.withValues(alpha: 0.08)
      ..strokeWidth = 0.7;
    final majorPaint = Paint()
      ..color = AppColors.teal.withValues(alpha: 0.18)
      ..strokeWidth = 1.0;

    final totalMinor = (secondsVisible * 5).round().clamp(5, 40);
    for (int i = 0; i <= totalMinor; i++) {
      final x = leftMargin + (plotWidth * i / totalMinor);
      canvas.drawLine(
        Offset(x, 0),
        Offset(x, size.height),
        i % 5 == 0 ? majorPaint : minorPaint,
      );
    }

    // Channel label rail background
    canvas.drawRect(
      Rect.fromLTWH(0, 0, leftMargin - 2, size.height),
      Paint()..color = const Color(0xFF081322),
    );

    final rowHeight = size.height / 5.0;
    final gainScale = (7.0 / sensitivityUvMm) * 0.24;

    final colors = [
      AppColors.teal,
      AppColors.phosphorGreen,
      AppColors.cyan,
      AppColors.amber,
      AppColors.gold,
    ];

    final paths = List.generate(5, (_) => Path());
    final samples = (secondsVisible * 90).round().clamp(240, 720);
    final timeOffset = phase * 6.0;

    for (int s = 0; s <= samples; s++) {
      final frac = s / samples;
      final x = leftMargin + frac * plotWidth;
      final t = timeOffset + frac * secondsVisible;
      final chVals = _applyMontage(_sampleScalpMicrovolts(t));

      for (int c = 0; c < 5; c++) {
        final centerY = rowHeight * (c + 0.5);
        // ACNS Polarity Convention: Negative (G1 - G2 < 0) deflects UPWARD (-y)
        final dy = (chVals[c] * gainScale).clamp(-rowHeight * 0.44, rowHeight * 0.44);
        final y = centerY + dy;
        if (s == 0) {
          paths[c].moveTo(x, y);
        } else {
          paths[c].lineTo(x, y);
        }
      }
    }

    for (int c = 0; c < 5; c++) {
      final centerY = rowHeight * (c + 0.5);
      // Faint horizontal baseline
      canvas.drawLine(
        Offset(leftMargin, centerY),
        Offset(size.width, centerY),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.05)
          ..strokeWidth = 0.6,
      );

      // Phosphor bloom + sharp core trace
      canvas.drawPath(
        paths[c],
        Paint()
          ..color = colors[c].withValues(alpha: 0.28)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.4
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawPath(
        paths[c],
        Paint()
          ..color = colors[c]
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.45
          ..strokeCap = StrokeCap.round,
      );

      // Channel label
      final tp = TextPainter(
        text: TextSpan(
          text: channelLabels[c],
          style: TextStyle(
            fontFamily: 'monospace',
            fontSize: 10,
            fontWeight: FontWeight.w800,
            color: colors[c],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(6, centerY - tp.height / 2));
    }
  }

  @override
  bool shouldRepaint(covariant _EdfPolygraphPainter old) =>
      old.phase != phase ||
      old.caseIndex != caseIndex ||
      old.montage != montage ||
      old.timebaseMmSec != timebaseMmSec ||
      old.sensitivityUvMm != sensitivityUvMm;
}

/// Real-time scrolling Time-Frequency Spectrogram (TFR Heatmap, 0.5–32 Hz)
/// inspired by MNE-Python `plot_tfr` and YASA multitaper spectrograms.
class _TfrSpectrogramPainter extends CustomPainter {
  final double phase;
  final int caseIndex;
  final int timebaseMmSec;

  const _TfrSpectrogramPainter({
    required this.phase,
    required this.caseIndex,
    this.timebaseMmSec = 30,
  });

  Color _infernoColor(double v) {
    final x = v.clamp(0.0, 1.0);
    if (x < 0.25) {
      return Color.lerp(
          const Color(0xFF070B19), const Color(0xFF31145A), x / 0.25)!;
    } else if (x < 0.55) {
      return Color.lerp(const Color(0xFF31145A), const Color(0xFFB63679),
          (x - 0.25) / 0.30)!;
    } else if (x < 0.82) {
      return Color.lerp(const Color(0xFFB63679), const Color(0xFFFB8861),
          (x - 0.55) / 0.27)!;
    }
    return Color.lerp(
        const Color(0xFFFB8861), const Color(0xFFFCFDBF), (x - 0.82) / 0.18)!;
  }

  @override
  void paint(Canvas canvas, Size size) {
    const cols = 48;
    const rows = 14;
    const leftPad = 28.0;
    final w = (size.width - leftPad) / cols;
    final h = size.height / rows;
    final secondsVisible = 4.0 * (30.0 / timebaseMmSec);
    final paint = Paint();

    for (int col = 0; col < cols; col++) {
      final t = phase * 6.0 + (col / cols) * secondsVisible;
      for (int row = 0; row < rows; row++) {
        // row 0 = 32 Hz (top), row rows-1 = 0.5 Hz (bottom)
        final freq = 32.0 - (row / (rows - 1)) * 31.5;
        double power = 0.12 + 0.05 * sin(t * 2.1 + row * 0.8);

        switch (caseIndex) {
          case 0:
            // Broadband vertical transient flash every 1.6s (focal spike)
            final c = t % 1.6;
            final spikeEnv = exp(-pow((c - 0.55) / 0.08, 2));
            power += spikeEnv * (0.68 - (freq / 45.0) * 0.25);
            power += 0.22 * exp(-pow((freq - 9.5) / 2.2, 2));
            break;
          case 1:
            // Classic glowing 10 Hz Alpha horizontal stripe, blocks on eye opening
            final eyesClosed = ((t % 4.0) < 2.7) ? 1.0 : 0.16;
            power += 0.82 * eyesClosed * exp(-pow((freq - 10.0) / 1.8, 2));
            break;
          case 2:
            // Periodic 1-2.5 Hz Delta eye blink hot spots at bottom
            final c = t % 2.1;
            final blinkEnv = exp(-pow((c - 0.85) / 0.2, 2));
            power += 0.85 * blinkEnv * exp(-pow((freq - 1.8) / 2.0, 2));
            power += 0.28 * exp(-pow((freq - 10.0) / 2.0, 2));
            break;
          default:
            // 3 Hz fundamental + 6 Hz + 9 Hz harmonic bands during absence burst
            final burst = ((t % 3.2) > 0.6 && (t % 3.2) < 2.6) ? 1.0 : 0.12;
            power += burst *
                (0.86 * exp(-pow((freq - 3.0) / 1.4, 2)) +
                    0.52 * exp(-pow((freq - 6.0) / 1.5, 2)) +
                    0.34 * exp(-pow((freq - 9.0) / 1.6, 2)));
            break;
        }

        paint.color = _infernoColor(power);
        canvas.drawRect(
          Rect.fromLTWH(leftPad + col * w, row * h, w + 0.6, h + 0.6),
          paint,
        );
      }
    }

    // Frequency axis labels (30 Hz, 10 Hz, 1 Hz)
    const ticks = [('30', 0.04), ('10', 0.64), ('1', 0.90)];
    for (final (label, yFrac) in ticks) {
      final tp = TextPainter(
        text: TextSpan(
          text: label,
          style: const TextStyle(
            fontFamily: 'monospace',
            fontSize: 9,
            color: AppColors.textSecondary,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(4, (size.height - tp.height) * yFrac));
    }
  }

  @override
  bool shouldRepaint(covariant _TfrSpectrogramPainter old) =>
      old.phase != phase ||
      old.caseIndex != caseIndex ||
      old.timebaseMmSec != timebaseMmSec;
}
