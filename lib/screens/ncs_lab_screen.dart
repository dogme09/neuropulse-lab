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
import '../widgets/neuro_waveform_canvas.dart';
import 'shift_summary_screen.dart';

/// Pure clinical calculation model for Nerve Conduction Studies (NCS).
class NcsStudyCase {
  final String nerveNameEn;
  final String nerveNameTr;
  final int distanceMm;
  final double distalLatencyMs;
  final double proximalLatencyMs;
  final double distalAmpMv;
  final double proximalAmpMv;
  final WaveformVisualType visual;
  final List<String> optionsEn;
  final List<String> optionsTr;
  final int correctIndex;
  final String pearlEn;
  final String pearlTr;

  const NcsStudyCase({
    required this.nerveNameEn,
    required this.nerveNameTr,
    required this.distanceMm,
    required this.distalLatencyMs,
    required this.proximalLatencyMs,
    required this.distalAmpMv,
    required this.proximalAmpMv,
    required this.visual,
    required this.optionsEn,
    required this.optionsTr,
    this.correctIndex = 0,
    required this.pearlEn,
    required this.pearlTr,
  });

  double get velocityMs =>
      NcsStudyCalculator.velocityMs(distanceMm, distalLatencyMs, proximalLatencyMs);
}

class NcsStudyCalculator {
  /// Standard clinical formula: NCV (m/s) = Distance (mm) / (PL - DL in ms).
  static double velocityMs(int distanceMm, double distalMs, double proximalMs) {
    final dt = proximalMs - distalMs;
    if (dt <= 0) return 0.0;
    return distanceMm / dt;
  }

  static const List<NcsStudyCase> studies = [
    NcsStudyCase(
      nerveNameEn: 'Median Motor (Wrist → Elbow)',
      nerveNameTr: 'Median Motor (El Bileği → Dirsek)',
      distanceMm: 220,
      distalLatencyMs: 3.4,
      proximalLatencyMs: 7.4,
      distalAmpMv: 9.2,
      proximalAmpMv: 8.9,
      visual: WaveformVisualType.ncsMedianNormalCalc,
      optionsEn: [
        '55.0 m/s — Normal Median Motor Study',
        '34.0 m/s — Demyelinating Slowing',
        '72.0 m/s — Stimulus Artifact',
        '29.7 m/s — Severe Neuropathy',
      ],
      optionsTr: [
        '55.0 m/sn — Normal Median Motor İnceleme',
        '34.0 m/sn — Demiyelinizan Yavaşlama',
        '72.0 m/sn — Uyarı Artefaktı',
        '29.7 m/sn — Ağır Nöropati',
      ],
      pearlEn:
          'Normal upper limb motor NCV is ≥50 m/s with distal latency <4.2 ms and minimal amplitude drop (<20%).',
      pearlTr:
          'Normal üst ekstremite motor SİH ≥50 m/sn, distal latans <4.2 ms ve proksimal amplitüd düşüşü <%20 olmalıdır.',
    ),
    NcsStudyCase(
      nerveNameEn: 'Ulnar Motor (Across Elbow)',
      nerveNameTr: 'Ulnar Motor (Dirsek Segmenti)',
      distanceMm: 120,
      distalLatencyMs: 6.2,
      proximalLatencyMs: 10.2,
      distalAmpMv: 9.8,
      proximalAmpMv: 3.9,
      visual: WaveformVisualType.ncsUlnarConductionBlock,
      optionsEn: [
        '30.0 m/s — Focal Slowing & Conduction Block (Cubital Tunnel)',
        '60.0 m/s — Normal Ulnar Study',
        '48.0 m/s — Pure Axonal Loss',
        '19.4 m/s — Technical Reversal',
      ],
      optionsTr: [
        '30.0 m/sn — Fokal Yavaşlama & İletim Bloğu (Kübital Tünel)',
        '60.0 m/sn — Normal Ulnar İnceleme',
        '48.0 m/sn — Saf Aksonal Kayıp',
        '19.4 m/sn — Teknik Terslenme',
      ],
      pearlEn:
          'Δt = 4.0 ms → 120 / 4.0 = 30.0 m/s with >50% CMAP amplitude drop (9.8 → 3.9 mV): classic cubital tunnel demyelination.',
      pearlTr:
          'Δt = 4.0 ms → 120 / 4.0 = 30.0 m/sn ve >%50 BKAP düşüşü (9.8 → 3.9 mV): klasik kübital tünel demiyelinizasyonu.',
    ),
    NcsStudyCase(
      nerveNameEn: 'Median Motor (Carpal Tunnel Check)',
      nerveNameTr: 'Median Motor (Karpal Tünel İncelemesi)',
      distanceMm: 210,
      distalLatencyMs: 6.1,
      proximalLatencyMs: 10.1,
      distalAmpMv: 7.4,
      proximalAmpMv: 7.1,
      visual: WaveformVisualType.ncsCarpalTunnel,
      optionsEn: [
        '52.5 m/s Forearm — Prolonged Distal Latency (Carpal Tunnel)',
        '20.8 m/s — Diffuse Demyelinating Polyneuropathy',
        '52.5 m/s — Completely Normal Study',
        '34.4 m/s — Proximal Pronator Syndrome',
      ],
      optionsTr: [
        '52.5 m/sn Ön Kol — Uzamış Distal Latans (Karpal Tünel)',
        '20.8 m/sn — Diffüz Demiyelinizan Polinöropati',
        '52.5 m/sn — Tamamen Normal İnceleme',
        '34.4 m/sn — Proksimal Pronator Sendromu',
      ],
      pearlEn:
          'Forearm velocity is normal (210 / 4.0 = 52.5 m/s), but distal motor latency is severely prolonged (6.1 ms > 4.2 ms) across the wrist!',
      pearlTr:
          'Ön kol iletim hızı normaldir (210 / 4.0 = 52.5 m/sn), ancak el bileği distal motor latansı (6.1 ms > 4.2 ms) belirgin uzamıştır!',
    ),
    NcsStudyCase(
      nerveNameEn: 'Peroneal Motor (Ankle → Fibular Head)',
      nerveNameTr: 'Peroneal Motor (Ayak Bileği → Fibula Başı)',
      distanceMm: 315,
      distalLatencyMs: 4.5,
      proximalLatencyMs: 11.5,
      distalAmpMv: 4.6,
      proximalAmpMv: 4.4,
      visual: WaveformVisualType.ncsMedianNormalCalc,
      optionsEn: [
        '45.0 m/s — Normal Lower Limb Motor NCV',
        '27.4 m/s — Severe Peroneal Demyelination',
        '65.0 m/s — Supranormal Velocity',
        '45.0 m/s — Severe Conduction Block',
      ],
      optionsTr: [
        '45.0 m/sn — Normal Alt Ekstremite Motor SİH',
        '27.4 m/sn — Ağır Peroneal Demiyelinizasyon',
        '65.0 m/sn — Aşırı Yüksek Hız',
        '45.0 m/sn — Ağır İletim Bloğu',
      ],
      pearlEn:
          'Δt = 11.5 − 4.5 = 7.0 ms → 315 / 7.0 = 45.0 m/s. Normal lower-limb motor NCV is ≥40 m/s!',
      pearlTr:
          'Δt = 11.5 − 4.5 = 7.0 ms → 315 / 7.0 = 45.0 m/sn. Alt ekstremite normal motor SİH sınırı ≥40 m/sn kabul edilir!',
    ),
    NcsStudyCase(
      nerveNameEn: 'Tibial Motor (Diabetic Neuropathy)',
      nerveNameTr: 'Tibial Motor (Diyabetik Nöropati)',
      distanceMm: 360,
      distalLatencyMs: 5.0,
      proximalLatencyMs: 14.0,
      distalAmpMv: 1.4,
      proximalAmpMv: 1.3,
      visual: WaveformVisualType.ncsAxonalLowAmp,
      optionsEn: [
        '40.0 m/s — Preserved NCV with Severe Axonal CMAP Loss',
        '25.7 m/s — Primary Demyelinating CIDP',
        '72.0 m/s — Normal Tibial Study',
        '40.0 m/s — Focal Tarsal Tunnel Block',
      ],
      optionsTr: [
        '40.0 m/sn — Korunmuş SİH ile Ağır Aksonal BKAP Kaybı',
        '25.7 m/sn — Primer Demiyelinizan CIDP',
        '72.0 m/sn — Normal Tibial İnceleme',
        '40.0 m/sn — Fokal Tarsal Tünel Bloğu',
      ],
      pearlEn:
          'Δt = 9.0 ms → 360 / 9.0 = 40.0 m/s (borderline normal), while tibial CMAP (1.4 mV, normal ≥4 mV) is severely reduced → Primary axonal loss.',
      pearlTr:
          'Δt = 9.0 ms → 360 / 9.0 = 40.0 m/sn (sınırda normal), ancak tibial BKAP (1.4 mV, normal ≥4 mV) belirgin düşük → Primer aksonal kayıp.',
    ),
    NcsStudyCase(
      nerveNameEn: 'Median Motor (CIDP Demyelination)',
      nerveNameTr: 'Median Motor (CIDP Demiyelinizasyonu)',
      distanceMm: 240,
      distalLatencyMs: 6.5,
      proximalLatencyMs: 14.5,
      distalAmpMv: 5.8,
      proximalAmpMv: 4.9,
      visual: WaveformVisualType.ncsCarpalTunnel,
      optionsEn: [
        '30.0 m/s — Marked Demyelinating Motor Slowing (<38 m/s)',
        '55.0 m/s — Normal Median Motor Velocity',
        '16.5 m/s — Artifactual Latency',
        '30.0 m/s — Pure Myopathy',
      ],
      optionsTr: [
        '30.0 m/sn — Belirgin Demiyelinizan Motor Yavaşlama (<38 m/sn)',
        '55.0 m/sn — Normal Median Motor Hızı',
        '16.5 m/sn — Artefaktlı Latans',
        '30.0 m/sn — Saf Miyopati',
      ],
      pearlEn:
          'Δt = 14.5 − 6.5 = 8.0 ms → 240 / 8.0 = 30.0 m/s (<70% LLN) plus prolonged DL (6.5 ms) fulfills demyelinating neuropathy criteria.',
      pearlTr:
          'Δt = 14.5 − 6.5 = 8.0 ms → 240 / 8.0 = 30.0 m/sn (normalin <%70\'i) ve uzamış DL (6.5 ms) demiyelinizan nöropati kriterlerini karşılar.',
    ),
  ];
}

class NcsLabScreen extends StatefulWidget {
  final GameState gameState;

  const NcsLabScreen({super.key, required this.gameState});

  @override
  State<NcsLabScreen> createState() => _NcsLabScreenState();
}

class _NcsLabScreenState extends State<NcsLabScreen> {
  late final List<NcsStudyCase> _cases;
  late List<int> _optionOrder;
  final List<ShiftReviewItem> _reviewItems = [];

  int _index = 0;
  int _correct = 0;
  int _streak = 0;
  int _bestStreak = 0;
  int _xpEarned = 0;
  int? _selectedPos;
  bool _answered = false;

  @override
  void initState() {
    super.initState();
    _cases = List<NcsStudyCase>.from(NcsStudyCalculator.studies)
      ..shuffle(Random());
    _shuffleCurrentOptions();
  }

  void _shuffleCurrentOptions() {
    _optionOrder = [0, 1, 2, 3]..shuffle(Random());
  }

  NcsStudyCase get _current => _cases[_index];

  void _choose(int pos) {
    if (_answered) return;
    final originalIdx = _optionOrder[pos];
    final isCorrect = originalIdx == _current.correctIndex;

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

    final isTr = AppLocalizations.of(context).locale.languageCode == 'tr';
    final opts = isTr ? _current.optionsTr : _current.optionsEn;
    _reviewItems.add(
      ShiftReviewItem(
        title: isTr ? _current.nerveNameTr : _current.nerveNameEn,
        userAnswer: opts[originalIdx],
        correctAnswer: opts[_current.correctIndex],
        explanation: isTr ? _current.pearlTr : _current.pearlEn,
        isCorrect: isCorrect,
      ),
    );

    setState(() {
      _selectedPos = pos;
      _answered = true;
      if (isCorrect) {
        _correct++;
        _streak++;
        _bestStreak = max(_bestStreak, _streak);
        _xpEarned += 30 + (_streak >= 3 ? 10 : 0);
      } else {
        _streak = 0;
      }
    });
  }

  bool _finishing = false;

  Future<void> _nextOrFinish() async {
    if (!_answered) return;
    if (_index + 1 < _cases.length) {
      SoundService.instance.playClick();
      setState(() {
        _index++;
        _selectedPos = null;
        _answered = false;
        _shuffleCurrentOptions();
      });
      return;
    }

    if (_finishing) return;
    _finishing = true;
    final shouldShowInterstitial = await widget.gameState.recordShiftResult(
      module: GameModuleId.emgNcs,
      totalQuestions: _cases.length,
      correctAnswers: _correct,
      earnedXp: _xpEarned,
      sessionBestStreak: _bestStreak,
    );
    await widget.gameState.markLabSessionCompleted();
    if ((_correct / _cases.length) >= 0.8) {
      await widget.gameState.unlockBadge('badge_ncs_pro');
    }
    if (shouldShowInterstitial && mounted) {
      await AdService.instance.showInterstitialIfEligible();
    }

    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => ShiftSummaryScreen(
          gameState: widget.gameState,
          module: GameModuleId.emgNcs,
          totalQuestions: _cases.length,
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
    final isTr = l10n.locale.languageCode == 'tr';
    final study = _current;
    final options = isTr ? study.optionsTr : study.optionsEn;
    final isCorrect =
        _selectedPos != null && _optionOrder[_selectedPos!] == study.correctIndex;

    return Scaffold(
      bottomNavigationBar: const SafeArea(top: false, child: AdBannerSlot()),
      appBar: AppBar(
        title: Text(l10n.tr('ncs_lab_title')),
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
            Row(
              children: [
                Text(
                  l10n.tr('ncs_lab_case_progress', {
                    'current': '${_index + 1}',
                    'total': '${_cases.length}',
                  }),
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    isTr ? study.nerveNameTr : study.nerveNameEn,
                    textAlign: TextAlign.end,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.cyan,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: (_index + (_answered ? 1 : 0)) / _cases.length,
                minHeight: 6,
                backgroundColor: AppColors.surfaceElevated,
                valueColor: const AlwaysStoppedAnimation<Color>(AppColors.cyan),
              ),
            ),
            const SizedBox(height: 10),

            // Formula chip
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: AppColors.cyan.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
                border:
                    Border.all(color: AppColors.cyan.withValues(alpha: 0.45)),
              ),
              child: Text(
                l10n.tr('ncs_lab_formula'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.cyan,
                ),
              ),
            ),
            const SizedBox(height: 10),

            // Oscilloscope
            NeuroWaveformMonitor(
              visual: study.visual,
              readoutTag:
                  'd=${study.distanceMm}mm • DL=${study.distalLatencyMs}ms • PL=${study.proximalLatencyMs}ms',
              height: 158,
            ),
            const SizedBox(height: 10),

            // Telemetry grid
            Row(
              children: [
                _NcsMetricPill(
                  label: 'DIST',
                  value: '${study.distanceMm} mm',
                  color: AppColors.teal,
                ),
                const SizedBox(width: 8),
                _NcsMetricPill(
                  label: 'DL / PL',
                  value:
                      '${study.distalLatencyMs} / ${study.proximalLatencyMs} ms',
                  color: AppColors.cyan,
                ),
                const SizedBox(width: 8),
                _NcsMetricPill(
                  label: 'AMP (D→P)',
                  value: '${study.distalAmpMv}→${study.proximalAmpMv} mV',
                  color: study.proximalAmpMv < study.distalAmpMv * 0.5
                      ? AppColors.coral
                      : AppColors.phosphorGreen,
                ),
              ],
            ),
            const SizedBox(height: 12),

            Text(
              l10n.tr('ncs_lab_prompt'),
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 10),

            ...List.generate(4, (pos) {
              final optText = options[_optionOrder[pos]];
              final isSelected = _selectedPos == pos;
              final isRight = _optionOrder[pos] == study.correctIndex;

              Color bg = AppColors.surface;
              Color border = AppColors.border;
              Color fg = AppColors.textPrimary;
              if (_answered) {
                if (isRight) {
                  bg = AppColors.phosphorGreen.withValues(alpha: 0.16);
                  border = AppColors.phosphorGreen;
                } else if (isSelected) {
                  bg = AppColors.coral.withValues(alpha: 0.16);
                  border = AppColors.coral;
                } else {
                  fg = AppColors.textMuted;
                }
              }

              return Padding(
                padding: const EdgeInsets.only(bottom: 9),
                child: InkWell(
                  onTap: _answered ? null : () => _choose(pos),
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 13),
                    decoration: BoxDecoration(
                      color: bg,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: border,
                        width: (_answered && (isRight || isSelected)) ? 1.8 : 1.1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            optText,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: fg,
                            ),
                          ),
                        ),
                        if (_answered && isRight)
                          const Icon(Icons.check_circle,
                              color: AppColors.phosphorGreen, size: 20),
                        if (_answered && isSelected && !isRight)
                          const Icon(Icons.cancel,
                              color: AppColors.coral, size: 20),
                      ],
                    ),
                  ),
                ),
              );
            }),

            if (_answered) ...[
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.surfaceElevated,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color:
                        isCorrect ? AppColors.phosphorGreen : AppColors.coral,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.tr('ncs_lab_step_math', {
                        'dist': '${study.distanceMm}',
                        'pl': study.proximalLatencyMs.toStringAsFixed(1),
                        'dl': study.distalLatencyMs.toStringAsFixed(1),
                        'vel': study.velocityMs.toStringAsFixed(1),
                      }),
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.cyan,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      isTr ? study.pearlTr : study.pearlEn,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textSecondary,
                        height: 1.42,
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _nextOrFinish,
                        child: Text(
                          _index + 1 >= _cases.length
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

class _NcsMetricPill extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _NcsMetricPill({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 9.5,
                fontWeight: FontWeight.w700,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'monospace',
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
