import 'dart:math';
import '../models/clinical_models.dart';

/// Background Procedural Clinical Question Generator for NeuroPulse Lab.
///
/// Produces:
///  1. A deterministic 400-case structured procedural clinical catalog
///     (100 EEG + 100 EMG/NCS + 100 PSG/Safety + 100 EP/IONM) that pairs with the
///     101 curated hand-crafted cases for a **501-question** clinical bank.
///  2. Fresh live background variations (`generateFreshBatch`) so every Quiz Shift,
///     Blitz Shift, and Practice Run continuously generates novel clinical math
///     and diagnostic parameter combinations without repetition.
///
/// All text uses 6-language localized templates + `@token` references resolved via
/// [ClinicalQuestion.resolveText], guaranteeing 100% EN/TR/DE/ES/FR/AR parity.
class ClinicalQuestionGenerator {
  static List<ClinicalQuestion>? _cachedCatalog;

  /// Deterministic 400-question procedural clinical catalog (100 per module).
  static List<ClinicalQuestion> get catalog {
    return _cachedCatalog ??= List<ClinicalQuestion>.unmodifiable([
      ..._buildEegCatalog(),
      ..._buildEmgCatalog(),
      ..._buildPsgCatalog(),
      ..._buildEpIonmCatalog(),
    ]);
  }

  static List<ClinicalQuestion> catalogForModule(GameModuleId module) {
    switch (module) {
      case GameModuleId.eegLab:
      case GameModuleId.tenTwenty:
        return catalog.where((q) => q.module == GameModuleId.eegLab).toList();
      case GameModuleId.emgNcs:
        return catalog.where((q) => q.module == GameModuleId.emgNcs).toList();
      case GameModuleId.psgSafety:
        return catalog
            .where((q) => q.module == GameModuleId.psgSafety)
            .toList();
      case GameModuleId.epIonm:
        return catalog.where((q) => q.module == GameModuleId.epIonm).toList();
      case GameModuleId.examShift:
      case GameModuleId.dailyChallenge:
        return List<ClinicalQuestion>.from(catalog);
    }
  }

  /// Live background generator: synthesizes fresh procedural clinical cases on demand
  /// for endless randomized shifts & Blitz rounds using [rng].
  static List<ClinicalQuestion> generateFreshBatch(
    GameModuleId module, {
    int count = 4,
    Random? rng,
  }) {
    final random = rng ?? Random();
    final out = <ClinicalQuestion>[];
    for (var i = 0; i < count; i++) {
      final targetModule = (module == GameModuleId.examShift ||
              module == GameModuleId.dailyChallenge)
          ? const [
              GameModuleId.eegLab,
              GameModuleId.emgNcs,
              GameModuleId.psgSafety,
              GameModuleId.epIonm,
            ][random.nextInt(4)]
          : (module == GameModuleId.tenTwenty ? GameModuleId.eegLab : module);

      final salt = random.nextInt(900000) + 100000;
      switch (targetModule) {
        case GameModuleId.eegLab:
          final kind = random.nextInt(4);
          if (kind == 0) {
            final period = const [
              40, 50, 62, 71, 80, 91, 100, 111, 125, 143, 167, 200, 250, 333, 500
            ][random.nextInt(15)];
            out.add(_makeEegFreqQuestion('dyn_eeg_f_$salt', period));
          } else if (kind == 1) {
            final sens = const [2, 5, 7, 10, 15][random.nextInt(5)];
            final mm = random.nextInt(14) + 3;
            out.add(_makeEegVoltQuestion('dyn_eeg_v_$salt', mm, sens));
          } else if (kind == 2) {
            out.add(_makeEeg1020Question(
                'dyn_eeg_1020_$salt', random.nextInt(_electrodes.length)));
          } else {
            out.add(_makeEegBipolarQuestion(
              'dyn_eeg_bp_$salt',
              random.nextInt(_bipolarPairs.length),
              isNegative: random.nextBool(),
            ));
          }
        case GameModuleId.emgNcs:
          final kind = random.nextInt(3);
          if (kind == 0) {
            final isUpper = random.nextBool();
            final dist = (isUpper ? 200 : 300) + random.nextInt(10) * 10;
            final dl = 2.6 + random.nextInt(18) * 0.2;
            final dt = 3.2 + random.nextInt(26) * 0.2;
            out.add(_makeEmgNcvQuestion(
              'dyn_emg_ncv_$salt',
              isUpper: isUpper,
              distMm: dist,
              dlMs: dl,
              dtMs: dt,
              nerveIdx: random.nextInt(2),
            ));
          } else if (kind == 1) {
            final temp = 24 + random.nextInt(6);
            final measured = 36 + random.nextInt(10);
            out.add(_makeEmgTempQuestion(
              'dyn_emg_tmp_$salt',
              tempC: temp,
              measuredNcv: measured,
              isHand: random.nextBool(),
            ));
          } else {
            final distal = 8 + random.nextInt(7);
            final prox = (distal * (0.25 + random.nextDouble() * 0.7)).round().clamp(1, distal);
            out.add(_makeEmgBlockQuestion(
              'dyn_emg_blk_$salt',
              distalMv: distal,
              proxMv: prox,
              siteIdx: random.nextInt(3),
            ));
          }
        case GameModuleId.psgSafety:
          final kind = random.nextInt(3);
          if (kind == 0) {
            final hours = 5 + random.nextInt(4);
            final events = 15 + random.nextInt(240);
            out.add(_makePsgAhiQuestion(
                'dyn_psg_ahi_$salt', events: events, hours: hours));
          } else if (kind == 1) {
            out.add(_makePsgEpochQuestion(
                'dyn_psg_ep_$salt', random.nextInt(_psgEpochScenarios.length)));
          } else {
            out.add(_makePsgRespQuestion(
                'dyn_psg_rs_$salt', random.nextInt(_psgRespScenarios.length)));
          }
        case GameModuleId.epIonm:
          final kind = random.nextInt(3);
          if (kind == 0) {
            final baseAmp = 2.0 + random.nextInt(7) * 0.5;
            final dropPct = const [15, 25, 35, 55, 65, 75, 80][random.nextInt(7)];
            final baseLat = 19.0 + random.nextInt(6) * 0.5;
            final latDelayPct = const [2, 4, 12, 16][random.nextInt(4)];
            out.add(_makeEpIonmAlarmQuestion(
              'dyn_ep_ionm_$salt',
              baseAmpUv: baseAmp,
              dropPct: dropPct,
              baseLatMs: baseLat,
              latDelayPct: latDelayPct,
            ));
          } else if (kind == 1) {
            final ma = const [4, 5, 6, 7, 12, 14, 16, 18][random.nextInt(8)];
            final tof = random.nextInt(4) == 0 ? 1 : 4;
            out.add(_makeEpTemgQuestion(
              'dyn_ep_temg_$salt',
              level: const ['L2', 'L3', 'L4', 'L5', 'S1', 'T10'][random.nextInt(6)],
              ma: ma,
              tof: tof,
            ));
          } else {
            final w1 = 1.5 + random.nextInt(4) * 0.1;
            final iToV = const [3.8, 4.0, 4.1, 4.8, 5.1, 5.4][random.nextInt(6)];
            out.add(_makeEpBaepQuestion(
                'dyn_ep_baep_$salt', wave1Ms: w1, interpeak15Ms: iToV));
          }
        case GameModuleId.tenTwenty:
        case GameModuleId.examShift:
        case GameModuleId.dailyChallenge:
          break;
      }
    }
    return out;
  }

  // ===========================================================================
  // MODULE 1: EEG LAB (100 structured procedural questions)
  // ===========================================================================
  static List<ClinicalQuestion> _buildEegCatalog() {
    final list = <ClinicalQuestion>[];

    // 1.1 Frequency from Period (25 cases)
    const periods = [
      33, 40, 45, 50, 55, 62, 67, 71, 80, 83,
      91, 100, 111, 118, 125, 143, 154, 167, 200, 222,
      250, 333, 400, 500, 667,
    ];
    for (var i = 0; i < periods.length; i++) {
      list.add(_makeEegFreqQuestion('proc_eeg_freq_${i + 1}', periods[i]));
    }

    // 1.2 Voltage = mm × Sensitivity (25 cases)
    const voltCases = <(int, int)>[
      (4, 7), (6, 7), (8, 7), (10, 7), (12, 7),
      (5, 5), (8, 5), (12, 5), (16, 5), (20, 5),
      (4, 10), (7, 10), (9, 10), (11, 10), (14, 10),
      (6, 15), (8, 15), (10, 15), (12, 15), (15, 15),
      (3, 2), (5, 2), (7, 2), (9, 2), (14, 7),
    ];
    for (var i = 0; i < voltCases.length; i++) {
      final (mm, sens) = voltCases[i];
      list.add(_makeEegVoltQuestion('proc_eeg_volt_${i + 1}', mm, sens));
    }

    // 1.3 10-20 Electrode Localization & ACNS Alias (25 cases)
    for (var i = 0; i < 25; i++) {
      list.add(_makeEeg1020Question('proc_eeg_1020_${i + 1}', i));
    }

    // 1.4 Bipolar Chain Phase Reversal & Polarity (25 cases)
    for (var i = 0; i < 25; i++) {
      list.add(_makeEegBipolarQuestion(
        'proc_eeg_bp_${i + 1}',
        i % _bipolarPairs.length,
        isNegative: i < 16,
      ));
    }
    return list;
  }

  static ClinicalQuestion _makeEegFreqQuestion(String id, int periodMs) {
    final freq = 1000.0 / periodMs;
    final freqStr = (freq - freq.round()).abs() < 0.08
        ? '${freq.round()}'
        : freq.toStringAsFixed(1);
    final String bandToken;
    final WaveformVisualType visual;
    if (freq < 4.0) {
      bandToken = '@proc_band_delta';
      visual = WaveformVisualType.eegDelta;
    } else if (freq < 8.0) {
      bandToken = '@proc_band_theta';
      visual = WaveformVisualType.eegTheta;
    } else if (freq <= 13.0) {
      bandToken = '@proc_band_alpha';
      visual = WaveformVisualType.eegAlpha;
    } else {
      bandToken = '@proc_band_beta';
      visual = WaveformVisualType.eegBeta;
    }

    final d1 = (freq * 2).clamp(2, 60).toStringAsFixed(0);
    final d2 = (freq / 2).clamp(0.5, 40).toStringAsFixed(1);
    final d3 = (freq + 6.5).clamp(4, 65).toStringAsFixed(1);
    final altBands = [
      '@proc_band_delta',
      '@proc_band_theta',
      '@proc_band_alpha',
      '@proc_band_beta',
    ].where((b) => b != bandToken).toList();

    return ClinicalQuestion(
      id: id,
      module: GameModuleId.eegLab,
      visual: visual,
      promptKey: 'proc_eeg_freq_prompt',
      hintKey: 'proc_eeg_freq_hint',
      optionKeys: const [
        'proc_eeg_freq_o1',
        'proc_eeg_freq_o2',
        'proc_eeg_freq_o3',
        'proc_eeg_freq_o4',
      ],
      explanationKey: 'proc_eeg_freq_exp',
      readoutTag: 'Caliper • T = $periodMs ms • 30 mm/s',
      params: {
        'period': '$periodMs',
        'freq': freqStr,
        'band': bandToken,
        'd1': d1,
        'b1': altBands[0],
        'd2': d2,
        'b2': altBands[1],
        'd3': d3,
        'b3': altBands[2],
      },
    );
  }

  static ClinicalQuestion _makeEegVoltQuestion(
      String id, int mm, int sensUvMm) {
    final uv = mm * sensUvMm;
    final d1 = (uv / 2).round().clamp(1, 500);
    final d2 = uv * 2;
    final d3 = mm + sensUvMm;
    final safeD3 = (d3 == uv || d3 == d1 || d3 == d2) ? uv + 15 : d3;
    final visual = uv >= 75
        ? WaveformVisualType.eegDelta
        : (sensUvMm == 2
            ? WaveformVisualType.eegBrainDeathEci
            : WaveformVisualType.eegAlpha);
    return ClinicalQuestion(
      id: id,
      module: GameModuleId.eegLab,
      visual: visual,
      promptKey: 'proc_eeg_volt_prompt',
      hintKey: 'proc_eeg_volt_hint',
      optionKeys: const [
        'proc_eeg_volt_o1',
        'proc_eeg_volt_o2',
        'proc_eeg_volt_o3',
        'proc_eeg_volt_o4',
      ],
      explanationKey: 'proc_eeg_volt_exp',
      readoutTag: 'Deflection: $mm mm • Sens: $sensUvMm µV/mm',
      params: {
        'mm': '$mm',
        'sens': '$sensUvMm',
        'uv': '$uv',
        'd1': '$d1',
        'd2': '$d2',
        'd3': '$safeD3',
      },
    );
  }

  static const List<(String, String, String, String)> _electrodes = [
    ('Fp1', '@proc_hemi_left', '@proc_lobe_fp', '10% Nasion'),
    ('Fp2', '@proc_hemi_right', '@proc_lobe_fp', '10% Nasion'),
    ('F3', '@proc_hemi_left', '@proc_lobe_f', '20% Parasagittal'),
    ('F4', '@proc_hemi_right', '@proc_lobe_f', '20% Parasagittal'),
    ('F7', '@proc_hemi_left', '@proc_lobe_at', 'Anterior Temporal'),
    ('F8', '@proc_hemi_right', '@proc_lobe_at', 'Anterior Temporal'),
    ('Fz', '@proc_hemi_mid', '@proc_lobe_f', 'Midline Frontal'),
    ('C3', '@proc_hemi_left', '@proc_lobe_c', 'Central Sensorimotor'),
    ('C4', '@proc_hemi_right', '@proc_lobe_c', 'Central Sensorimotor'),
    ('Cz', '@proc_hemi_mid', '@proc_lobe_c', '50% Vertex'),
    ('T3 (T7)', '@proc_hemi_left', '@proc_lobe_t', 'Mid-Temporal'),
    ('T4 (T8)', '@proc_hemi_right', '@proc_lobe_t', 'Mid-Temporal'),
    ('P3', '@proc_hemi_left', '@proc_lobe_p', 'Parietal'),
    ('P4', '@proc_hemi_right', '@proc_lobe_p', 'Parietal'),
    ('Pz', '@proc_hemi_mid', '@proc_lobe_p', 'Midline Parietal'),
    ('T5 (P7)', '@proc_hemi_left', '@proc_lobe_pt', 'Posterior Temporal'),
    ('T6 (P8)', '@proc_hemi_right', '@proc_lobe_pt', 'Posterior Temporal'),
    ('O1', '@proc_hemi_left', '@proc_lobe_o', '10% Inion'),
    ('O2', '@proc_hemi_right', '@proc_lobe_o', '10% Inion'),
    ('A1 (M1)', '@proc_hemi_left', '@proc_lobe_ear', 'Left Reference'),
    ('A2 (M2)', '@proc_hemi_right', '@proc_lobe_ear', 'Right Reference'),
    ('T7 (legacy T3)', '@proc_hemi_left', '@proc_lobe_t', 'ACNS 10-10 Alias'),
    ('T8 (legacy T4)', '@proc_hemi_right', '@proc_lobe_t', 'ACNS 10-10 Alias'),
    ('P7 (legacy T5)', '@proc_hemi_left', '@proc_lobe_pt', 'ACNS 10-10 Alias'),
    ('P8 (legacy T6)', '@proc_hemi_right', '@proc_lobe_pt', 'ACNS 10-10 Alias'),
  ];

  static ClinicalQuestion _makeEeg1020Question(String id, int idx) {
    final (code, hemi, lobe, tag) = _electrodes[idx % _electrodes.length];
    final otherHemis = [
      '@proc_hemi_left',
      '@proc_hemi_right',
      '@proc_hemi_mid',
    ].where((h) => h != hemi).toList();
    final otherLobes = [
      '@proc_lobe_fp',
      '@proc_lobe_f',
      '@proc_lobe_c',
      '@proc_lobe_t',
      '@proc_lobe_p',
      '@proc_lobe_o',
    ].where((l) => l != lobe).toList();

    return ClinicalQuestion(
      id: id,
      module: GameModuleId.eegLab,
      visual: WaveformVisualType.eegAlpha,
      promptKey: 'proc_eeg_1020_prompt',
      hintKey: 'proc_eeg_1020_hint',
      optionKeys: const [
        'proc_eeg_1020_o1',
        'proc_eeg_1020_o2',
        'proc_eeg_1020_o3',
        'proc_eeg_1020_o4',
      ],
      explanationKey: 'proc_eeg_1020_exp',
      readoutTag: '10-20 System • $code • $tag',
      params: {
        'el': code,
        'hemi': hemi,
        'lobe': lobe,
        'h1': otherHemis[0],
        'l1': lobe,
        'h2': hemi,
        'l2': otherLobes[idx % otherLobes.length],
        'h3': otherHemis[1],
        'l3': otherLobes[(idx + 2) % otherLobes.length],
      },
    );
  }

  static const List<(String, String, String)> _bipolarPairs = [
    ('Fp1–F3', 'F3–C3', 'F3'),
    ('F3–C3', 'C3–P3', 'C3'),
    ('C3–P3', 'P3–O1', 'P3'),
    ('Fp2–F4', 'F4–C4', 'F4'),
    ('F4–C4', 'C4–P4', 'C4'),
    ('C4–P4', 'P4–O2', 'P4'),
    ('Fp1–F7', 'F7–T3', 'F7'),
    ('F7–T3', 'T3–T5', 'T3'),
    ('T3–T5', 'T5–O1', 'T5'),
    ('Fp2–F8', 'F8–T4', 'F8'),
    ('F8–T4', 'T4–T6', 'T4'),
    ('T4–T6', 'T6–O2', 'T6'),
    ('F7–F3', 'F3–Fz', 'F3'),
    ('Fz–F4', 'F4–F8', 'F4'),
    ('T3–C3', 'C3–Cz', 'C3'),
    ('Cz–C4', 'C4–T4', 'C4'),
  ];

  static ClinicalQuestion _makeEegBipolarQuestion(
    String id,
    int pairIdx, {
    required bool isNegative,
  }) {
    final (ch1, ch2, shared) = _bipolarPairs[pairIdx % _bipolarPairs.length];
    return ClinicalQuestion(
      id: id,
      module: GameModuleId.eegLab,
      visual: WaveformVisualType.eegPhaseReversalF3,
      promptKey: isNegative
          ? 'proc_eeg_bp_neg_prompt'
          : 'proc_eeg_bp_pos_prompt',
      hintKey: 'proc_eeg_bp_hint',
      optionKeys: isNegative
          ? const [
              'proc_eeg_bp_o_down_up',
              'proc_eeg_bp_o_up_down',
              'proc_eeg_bp_o_both_up',
              'proc_eeg_bp_o_flat',
            ]
          : const [
              'proc_eeg_bp_o_up_down',
              'proc_eeg_bp_o_down_up',
              'proc_eeg_bp_o_both_up',
              'proc_eeg_bp_o_flat',
            ],
      explanationKey: isNegative
          ? 'proc_eeg_bp_neg_exp'
          : 'proc_eeg_bp_pos_exp',
      readoutTag: 'Bipolar • $ch1 / $ch2 • Focus: $shared',
      params: {
        'ch1': ch1,
        'ch2': ch2,
        'shared': shared,
      },
    );
  }

  // ===========================================================================
  // MODULE 2: EMG / NCS (100 structured procedural questions)
  // ===========================================================================
  static List<ClinicalQuestion> _buildEmgCatalog() {
    final list = <ClinicalQuestion>[];

    // 2.1 Motor NCV Calculator (25 cases)
    const ncvSpecs = <(bool, int, double, double, int)>[
      (true, 220, 3.2, 4.0, 0),  // 55 m/s Normal Median
      (true, 240, 3.4, 4.0, 0),  // 60 m/s Normal Median
      (true, 260, 3.1, 4.5, 1),  // 57.8 m/s Normal Ulnar
      (true, 250, 3.3, 4.2, 1),  // 59.5 m/s Normal Ulnar
      (true, 210, 3.6, 5.0, 0),  // 42 m/s Slowed Median
      (true, 240, 3.8, 6.0, 1),  // 40 m/s Slowed Ulnar
      (true, 225, 3.5, 5.0, 0),  // 45 m/s Slowed Median
      (true, 200, 4.0, 5.0, 1),  // 40 m/s Slowed Ulnar
      (true, 270, 3.0, 4.5, 0),  // 60 m/s Normal Median
      (true, 230, 3.2, 4.0, 1),  // 57.5 m/s Normal Ulnar
      (true, 216, 3.6, 6.0, 0),  // 36 m/s Slowed Median
      (true, 240, 3.2, 7.5, 1),  // 32 m/s Slowed Ulnar
      (true, 255, 3.1, 5.0, 0),  // 51 m/s Normal Median
      (false, 320, 4.2, 6.4, 0), // 50 m/s Normal Peroneal
      (false, 360, 4.5, 8.0, 1), // 45 m/s Normal Tibial
      (false, 350, 4.3, 7.0, 0), // 50 m/s Normal Peroneal
      (false, 330, 4.6, 7.5, 1), // 44 m/s Normal Tibial
      (false, 300, 4.8, 10.0, 0),// 30 m/s Slowed Peroneal
      (false, 340, 5.0, 10.0, 1),// 34 m/s Slowed Tibial
      (false, 315, 4.9, 9.0, 0), // 35 m/s Slowed Peroneal
      (false, 320, 5.2, 10.0, 1),// 32 m/s Slowed Tibial
      (false, 380, 4.4, 8.0, 0), // 47.5 m/s Normal Peroneal
      (false, 360, 4.5, 7.5, 1), // 48 m/s Normal Tibial
      (true, 280, 3.0, 5.0, 0),  // 56 m/s Normal Median
      (false, 310, 5.1, 10.0, 0),// 31 m/s Slowed Peroneal
    ];
    for (var i = 0; i < ncvSpecs.length; i++) {
      final (isUpper, dist, dl, dt, nIdx) = ncvSpecs[i];
      list.add(_makeEmgNcvQuestion(
        'proc_emg_ncv_${i + 1}',
        isUpper: isUpper,
        distMm: dist,
        dlMs: dl,
        dtMs: dt,
        nerveIdx: nIdx,
      ));
    }

    // 2.2 Temperature-Corrected NCV (25 cases)
    for (var i = 0; i < 25; i++) {
      final isHand = i % 2 == 0;
      final tempC = (isHand ? 25 : 23) + (i % 5);
      final measured = (isHand ? 38 : 30) + (i % 7);
      list.add(_makeEmgTempQuestion(
        'proc_emg_tmp_${i + 1}',
        tempC: tempC,
        measuredNcv: measured,
        isHand: isHand,
      ));
    }

    // 2.3 Conduction Block vs Normal Amplitude Drop (25 cases)
    const blockSpecs = <(int, int, int)>[
      (10, 4, 0), (12, 5, 1), (8, 3, 2), (10, 3, 0), (14, 5, 1),
      (9, 4, 2), (11, 4, 0), (10, 2, 1), (12, 4, 2), (8, 2, 0),
      (10, 9, 0), (12, 11, 1), (9, 8, 2), (10, 10, 0), (14, 13, 1),
      (8, 7, 2), (11, 10, 0), (12, 10, 1), (10, 8, 2), (13, 12, 0),
      (10, 6, 1), (12, 8, 2), (10, 7, 0), (14, 9, 1), (8, 5, 2),
    ];
    for (var i = 0; i < blockSpecs.length; i++) {
      final (distal, prox, site) = blockSpecs[i];
      list.add(_makeEmgBlockQuestion(
        'proc_emg_blk_${i + 1}',
        distalMv: distal,
        proxMv: prox,
        siteIdx: site,
      ));
    }

    // 2.4 Needle EMG Pattern Matrix (25 cases)
    for (var i = 0; i < 25; i++) {
      list.add(_makeEmgMuapQuestion('proc_emg_muap_${i + 1}', i));
    }
    return list;
  }

  static ClinicalQuestion _makeEmgNcvQuestion(
    String id, {
    required bool isUpper,
    required int distMm,
    required double dlMs,
    required double dtMs,
    required int nerveIdx,
  }) {
    final plMs = dlMs + dtMs;
    final ncv = distMm / dtMs;
    final normalCutoff = isUpper ? 50.0 : 40.0;
    final isNormal = ncv >= normalCutoff;
    final ncvStr = (ncv - ncv.round()).abs() < 0.08
        ? '${ncv.round()}'
        : ncv.toStringAsFixed(1);
    final nerveToken = isUpper
        ? (nerveIdx == 0 ? '@proc_nerve_median' : '@proc_nerve_ulnar')
        : (nerveIdx == 0 ? '@proc_nerve_peroneal' : '@proc_nerve_tibial');
    final verdictToken = isNormal ? '@proc_ncv_normal' : '@proc_ncv_slow';
    final oppVerdict = isNormal ? '@proc_ncv_slow' : '@proc_ncv_normal';

    final wrong1 = (distMm / plMs).toStringAsFixed(1);
    final wrong2 = (ncv + 12).toStringAsFixed(0);
    final wrong3 = (ncv - 11).clamp(15, 95).toStringAsFixed(0);

    return ClinicalQuestion(
      id: id,
      module: GameModuleId.emgNcs,
      visual: isNormal
          ? WaveformVisualType.ncsMedianNormalCalc
          : WaveformVisualType.ncsCarpalTunnel,
      promptKey: 'proc_emg_ncv_prompt',
      hintKey: 'proc_emg_ncv_hint',
      optionKeys: const [
        'proc_emg_ncv_o1',
        'proc_emg_ncv_o2',
        'proc_emg_ncv_o3',
        'proc_emg_ncv_o4',
      ],
      explanationKey: 'proc_emg_ncv_exp',
      readoutTag: 'd = $distMm mm • DL ${dlMs.toStringAsFixed(1)} • PL ${plMs.toStringAsFixed(1)} ms',
      params: {
        'nerve': nerveToken,
        'dist': '$distMm',
        'dl': dlMs.toStringAsFixed(1),
        'pl': plMs.toStringAsFixed(1),
        'dt': dtMs.toStringAsFixed(1),
        'ncv': ncvStr,
        'verdict': verdictToken,
        'cutoff': '${normalCutoff.round()}',
        'w1': wrong1,
        'w2': wrong2,
        'w3': wrong3,
        'opp': oppVerdict,
      },
    );
  }

  static ClinicalQuestion _makeEmgTempQuestion(
    String id, {
    required int tempC,
    required int measuredNcv,
    required bool isHand,
  }) {
    final targetTemp = isHand ? 32 : 30;
    final diff = (targetTemp - tempC).clamp(1, 10);
    final estCorrected = measuredNcv + diff * 2;
    return ClinicalQuestion(
      id: id,
      module: GameModuleId.emgNcs,
      visual: WaveformVisualType.ncsCarpalTunnel,
      promptKey: 'proc_emg_tmp_prompt',
      hintKey: 'proc_emg_tmp_hint',
      optionKeys: const [
        'proc_emg_tmp_o1',
        'proc_emg_tmp_o2',
        'proc_emg_tmp_o3',
        'proc_emg_tmp_o4',
      ],
      explanationKey: 'proc_emg_tmp_exp',
      readoutTag: 'Skin Temp: $tempC °C • Target ≥$targetTemp °C • $measuredNcv m/s',
      params: {
        'limb': isHand ? '@proc_limb_hand' : '@proc_limb_foot',
        'temp': '$tempC',
        'target': '$targetTemp',
        'measured': '$measuredNcv',
        'corrected': '$estCorrected',
        'diff': '$diff',
      },
    );
  }

  static ClinicalQuestion _makeEmgBlockQuestion(
    String id, {
    required int distalMv,
    required int proxMv,
    required int siteIdx,
  }) {
    final dropPct = ((distalMv - proxMv) * 100 / distalMv).round();
    final isBlock = dropPct >= 50;
    final isNormal = dropPct < 20;
    final siteToken = const [
      '@proc_site_elbow',
      '@proc_site_fibula',
      '@proc_site_forearm',
    ][siteIdx % 3];
    final verdictToken = isBlock
        ? '@proc_blk_conduction'
        : (isNormal ? '@proc_blk_normal' : '@proc_blk_borderline');
    final others = [
      '@proc_blk_conduction',
      '@proc_blk_normal',
      '@proc_blk_borderline',
    ].where((v) => v != verdictToken).toList();

    final w1 = (dropPct + 18).clamp(5, 95);
    final w2 = (dropPct - 17).clamp(2, 90);
    return ClinicalQuestion(
      id: id,
      module: GameModuleId.emgNcs,
      visual: isBlock
          ? WaveformVisualType.ncsUlnarConductionBlock
          : WaveformVisualType.ncsMedianNormalCalc,
      promptKey: 'proc_emg_blk_prompt',
      hintKey: 'proc_emg_blk_hint',
      optionKeys: const [
        'proc_emg_blk_o1',
        'proc_emg_blk_o2',
        'proc_emg_blk_o3',
        'proc_emg_blk_o4',
      ],
      explanationKey: 'proc_emg_blk_exp',
      readoutTag: 'Distal: $distalMv mV • Prox: $proxMv mV • −$dropPct%',
      params: {
        'site': siteToken,
        'distal': '$distalMv',
        'prox': '$proxMv',
        'drop': '$dropPct',
        'verdict': verdictToken,
        'v1': others[0],
        'v2': others[1],
        'w1': '$w1',
        'w2': '$w2',
      },
    );
  }

  static const List<String> _emgMuscles = [
    'Tibialis Anterior',
    'First Dorsal Interosseous',
    'Deltoid',
    'Biceps Brachii',
    'Extensor Digitorum Communis',
  ];

  static ClinicalQuestion _makeEmgMuapQuestion(String id, int idx) {
    final muscle = _emgMuscles[idx % _emgMuscles.length];
    final patternIdx = idx % 5;
    // 0: Myopathic, 1: Chronic Neurogenic, 2: Fibrillations/PSW, 3: Myotonia, 4: CRD
    const patternKeys = [
      ('proc_muap_myo_desc', 'proc_muap_myo_ans', WaveformVisualType.emgMyopathicMuap),
      ('proc_muap_neuro_desc', 'proc_muap_neuro_ans', WaveformVisualType.emgMyopathicMuap),
      ('proc_muap_fib_desc', 'proc_muap_fib_ans', WaveformVisualType.emgFibrillations),
      ('proc_muap_myot_desc', 'proc_muap_myot_ans', WaveformVisualType.emgMyotonicDischarge),
      ('proc_muap_crd_desc', 'proc_muap_crd_ans', WaveformVisualType.emgMyotonicDischarge),
    ];
    final (descKey, ansKey, visual) = patternKeys[patternIdx];
    final wrongAns = patternKeys
        .where((e) => e.$2 != ansKey)
        .map((e) => '@${e.$2}')
        .toList();

    return ClinicalQuestion(
      id: id,
      module: GameModuleId.emgNcs,
      visual: visual,
      promptKey: 'proc_emg_muap_prompt',
      hintKey: 'proc_emg_muap_hint',
      optionKeys: const [
        'proc_emg_muap_o1',
        'proc_emg_muap_o2',
        'proc_emg_muap_o3',
        'proc_emg_muap_o4',
      ],
      explanationKey: 'proc_emg_muap_exp',
      readoutTag: 'Needle EMG • $muscle',
      params: {
        'muscle': muscle,
        'desc': '@$descKey',
        'ans': '@$ansKey',
        'w1': wrongAns[0],
        'w2': wrongAns[1],
        'w3': wrongAns[2],
      },
    );
  }

  // ===========================================================================
  // MODULE 3: PSG & SAFETY (100 structured procedural questions)
  // ===========================================================================
  static List<ClinicalQuestion> _buildPsgCatalog() {
    final list = <ClinicalQuestion>[];

    // 3.1 AHI Calculator & OSA Severity (25 cases)
    const ahiSpecs = <(int, int)>[
      (12, 6), (18, 6), (24, 8), (15, 5), (20, 6),   // Normal (<5)
      (42, 6), (60, 6), (72, 6), (56, 7), (84, 7),   // Mild (5-14.9)
      (108, 6), (126, 6), (140, 7), (168, 7), (150, 6), // Moderate (15-29.9)
      (186, 6), (210, 6), (240, 6), (280, 7), (315, 7), // Severe (>=30)
      (192, 6), (224, 7), (96, 6), (48, 6), (16, 8),
    ];
    for (var i = 0; i < ahiSpecs.length; i++) {
      final (events, hrs) = ahiSpecs[i];
      list.add(_makePsgAhiQuestion(
          'proc_psg_ahi_${i + 1}', events: events, hours: hrs));
    }

    // 3.2 AASM 30s Epoch Staging Matrix (25 cases)
    for (var i = 0; i < 25; i++) {
      list.add(_makePsgEpochQuestion('proc_psg_ep_${i + 1}', i));
    }

    // 3.3 Respiratory Event Scorer (25 cases)
    for (var i = 0; i < 25; i++) {
      list.add(_makePsgRespQuestion('proc_psg_rs_${i + 1}', i));
    }

    // 3.4 Impedance, Filter & Electrical Safety Matrix (25 cases)
    for (var i = 0; i < 25; i++) {
      list.add(_makePsgSafetyQuestion('proc_psg_saf_${i + 1}', i));
    }
    return list;
  }

  static ClinicalQuestion _makePsgAhiQuestion(
    String id, {
    required int events,
    required int hours,
  }) {
    final ahi = events / hours;
    final ahiStr = (ahi - ahi.round()).abs() < 0.05
        ? '${ahi.round()}'
        : ahi.toStringAsFixed(1);
    final String sevToken;
    if (ahi < 5.0) {
      sevToken = '@proc_osa_normal';
    } else if (ahi < 15.0) {
      sevToken = '@proc_osa_mild';
    } else if (ahi < 30.0) {
      sevToken = '@proc_osa_mod';
    } else {
      sevToken = '@proc_osa_sev';
    }
    final others = [
      '@proc_osa_normal',
      '@proc_osa_mild',
      '@proc_osa_mod',
      '@proc_osa_sev',
    ].where((s) => s != sevToken).toList();

    return ClinicalQuestion(
      id: id,
      module: GameModuleId.psgSafety,
      visual: WaveformVisualType.psgObstructiveApnea,
      promptKey: 'proc_psg_ahi_prompt',
      hintKey: 'proc_psg_ahi_hint',
      optionKeys: const [
        'proc_psg_ahi_o1',
        'proc_psg_ahi_o2',
        'proc_psg_ahi_o3',
        'proc_psg_ahi_o4',
      ],
      explanationKey: 'proc_psg_ahi_exp',
      readoutTag: 'PSG Report • $events events / $hours.0 h TST',
      params: {
        'events': '$events',
        'hours': '$hours',
        'ahi': ahiStr,
        'sev': sevToken,
        's1': others[0],
        's2': others[1],
        's3': others[2],
      },
    );
  }

  static const List<(String, String, WaveformVisualType, String)>
      _psgEpochScenarios = [
    ('proc_ep_w_desc', '@proc_stage_w', WaveformVisualType.eegAlpha, 'Alpha >50% • High Chin Tone'),
    ('proc_ep_n1_desc', '@proc_stage_n1', WaveformVisualType.eegTheta, 'Alpha <50% • SEMs • Vertex'),
    ('proc_ep_n2_desc', '@proc_stage_n2', WaveformVisualType.eegSpindleKComplex, '11–16 Hz Spindles • K-Complex'),
    ('proc_ep_n3_desc', '@proc_stage_n3', WaveformVisualType.psgN3SlowWave, '≥20% Delta >75 µV (0.5–2 Hz)'),
    ('proc_ep_rem_desc', '@proc_stage_rem', WaveformVisualType.psgRemStage, 'Sawtooth • REMs • Chin Atonia'),
  ];

  static ClinicalQuestion _makePsgEpochQuestion(String id, int idx) {
    final (descKey, stageToken, visual, tag) =
        _psgEpochScenarios[idx % _psgEpochScenarios.length];
    final epochNum = 40 + idx * 17;
    final others = [
      '@proc_stage_w',
      '@proc_stage_n1',
      '@proc_stage_n2',
      '@proc_stage_n3',
      '@proc_stage_rem',
    ].where((s) => s != stageToken).toList();

    return ClinicalQuestion(
      id: id,
      module: GameModuleId.psgSafety,
      visual: visual,
      promptKey: 'proc_psg_ep_prompt',
      hintKey: 'proc_psg_ep_hint',
      optionKeys: const [
        'proc_psg_ep_o1',
        'proc_psg_ep_o2',
        'proc_psg_ep_o3',
        'proc_psg_ep_o4',
      ],
      explanationKey: 'proc_psg_ep_exp',
      readoutTag: 'Epoch #$epochNum (30 s) • $tag',
      params: {
        'epoch': '$epochNum',
        'desc': '@$descKey',
        'stage': stageToken,
        'w1': others[0],
        'w2': others[1],
        'w3': others[2],
      },
    );
  }

  static const List<(int, int, String, int, String, WaveformVisualType)>
      _psgRespScenarios = [
    (95, 16, '@proc_eff_present', 5, '@proc_resp_osa', WaveformVisualType.psgObstructiveApnea),
    (92, 22, '@proc_eff_present', 6, '@proc_resp_osa', WaveformVisualType.psgObstructiveApnea),
    (96, 15, '@proc_eff_absent', 4, '@proc_resp_csa', WaveformVisualType.psgCentralApnea),
    (94, 20, '@proc_eff_absent', 5, '@proc_resp_csa', WaveformVisualType.psgCentralApnea),
    (95, 19, '@proc_eff_mixed', 5, '@proc_resp_mixed', WaveformVisualType.psgCentralApnea),
    (93, 24, '@proc_eff_mixed', 6, '@proc_resp_mixed', WaveformVisualType.psgCentralApnea),
    (45, 14, '@proc_eff_present', 4, '@proc_resp_hypo', WaveformVisualType.psgObstructiveApnea),
    (55, 18, '@proc_eff_present', 3, '@proc_resp_hypo', WaveformVisualType.psgObstructiveApnea),
  ];

  static ClinicalQuestion _makePsgRespQuestion(String id, int idx) {
    final (drop, dur, effToken, spo2, ansToken, visual) =
        _psgRespScenarios[idx % _psgRespScenarios.length];
    final adjDur = dur + (idx % 5);
    final others = [
      '@proc_resp_osa',
      '@proc_resp_csa',
      '@proc_resp_mixed',
      '@proc_resp_hypo',
    ].where((r) => r != ansToken).toList();

    return ClinicalQuestion(
      id: id,
      module: GameModuleId.psgSafety,
      visual: visual,
      promptKey: 'proc_psg_rs_prompt',
      hintKey: 'proc_psg_rs_hint',
      optionKeys: const [
        'proc_psg_rs_o1',
        'proc_psg_rs_o2',
        'proc_psg_rs_o3',
        'proc_psg_rs_o4',
      ],
      explanationKey: 'proc_psg_rs_exp',
      readoutTag: 'Flow −$drop% • ${adjDur}s • SpO2 −$spo2%',
      params: {
        'drop': '$drop',
        'dur': '$adjDur',
        'effort': effToken,
        'spo2': '$spo2',
        'ans': ansToken,
        'w1': others[0],
        'w2': others[1],
        'w3': others[2],
      },
    );
  }

  static ClinicalQuestion _makePsgSafetyQuestion(String id, int idx) {
    final mode = idx % 5;
    final electrode = const ['F3', 'C4', 'O1', 'T3', 'Fp2'][idx % 5];
    if (mode == 0) {
      final zOhms = 35 + (idx % 5) * 12;
      return ClinicalQuestion(
        id: id,
        module: GameModuleId.psgSafety,
        visual: WaveformVisualType.eegElectrodePop,
        promptKey: 'proc_saf_bridge_prompt',
        hintKey: 'proc_saf_bridge_hint',
        optionKeys: const [
          'proc_saf_bridge_o1',
          'proc_saf_bridge_o2',
          'proc_saf_bridge_o3',
          'proc_saf_bridge_o4',
        ],
        explanationKey: 'proc_saf_bridge_exp',
        readoutTag: 'Impedance Check • $electrode • $zOhms Ω',
        params: {'el': electrode, 'z': '$zOhms'},
      );
    } else if (mode == 1) {
      final zKohms = 11 + (idx % 9) * 2;
      return ClinicalQuestion(
        id: id,
        module: GameModuleId.psgSafety,
        visual: WaveformVisualType.eegHighImpedanceO1,
        promptKey: 'proc_saf_highz_prompt',
        hintKey: 'proc_saf_highz_hint',
        optionKeys: const [
          'proc_saf_highz_o1',
          'proc_saf_highz_o2',
          'proc_saf_highz_o3',
          'proc_saf_highz_o4',
        ],
        explanationKey: 'proc_saf_highz_exp',
        readoutTag: 'Impedance Check • $electrode • $zKohms kΩ (>5 kΩ)',
        params: {'el': electrode, 'zk': '$zKohms'},
      );
    } else if (mode == 2) {
      final hff = const [15, 20, 25, 30, 15][idx % 5];
      return ClinicalQuestion(
        id: id,
        module: GameModuleId.psgSafety,
        visual: WaveformVisualType.eegHffFilterDistortion,
        promptKey: 'proc_saf_hff_prompt',
        hintKey: 'proc_saf_hff_hint',
        optionKeys: const [
          'proc_saf_hff_o1',
          'proc_saf_hff_o2',
          'proc_saf_hff_o3',
          'proc_saf_hff_o4',
        ],
        explanationKey: 'proc_saf_hff_exp',
        readoutTag: 'Filter Audit • HFF = $hff Hz (Routine: 70 Hz)',
        params: {'hff': '$hff'},
      );
    } else if (mode == 3) {
      final lff = const [3, 5, 5, 6, 4][idx % 5];
      return ClinicalQuestion(
        id: id,
        module: GameModuleId.psgSafety,
        visual: WaveformVisualType.eegHffFilterDistortion,
        promptKey: 'proc_saf_lff_prompt',
        hintKey: 'proc_saf_lff_hint',
        optionKeys: const [
          'proc_saf_lff_o1',
          'proc_saf_lff_o2',
          'proc_saf_lff_o3',
          'proc_saf_lff_o4',
        ],
        explanationKey: 'proc_saf_lff_exp',
        readoutTag: 'Filter Audit • LFF = $lff Hz (Routine: 0.3–1 Hz)',
        params: {'lff': '$lff'},
      );
    } else {
      final ua = const [18, 25, 40, 55, 75][idx % 5];
      return ClinicalQuestion(
        id: id,
        module: GameModuleId.psgSafety,
        visual: WaveformVisualType.safetyGroundLoop,
        promptKey: 'proc_saf_leak_prompt',
        hintKey: 'proc_saf_leak_hint',
        optionKeys: const [
          'proc_saf_leak_o1',
          'proc_saf_leak_o2',
          'proc_saf_leak_o3',
          'proc_saf_leak_o4',
        ],
        explanationKey: 'proc_saf_leak_exp',
        readoutTag: 'ICU Safety • Measured Leakage: $ua µA (Limit ≤10 µA)',
        params: {'ua': '$ua'},
      );
    }
  }

  // ===========================================================================
  // MODULE 4: EP / IONM & ADVANCED (100 structured procedural questions)
  // ===========================================================================
  static List<ClinicalQuestion> _buildEpIonmCatalog() {
    final list = <ClinicalQuestion>[];

    // 4.1 IONM SSEP Alarm Evaluator (25 cases)
    const ionmSpecs = <(double, int, double, int)>[
      (4.0, 60, 20.0, 4),  // ALARM (amp >= 50%)
      (3.0, 55, 19.5, 3),  // ALARM
      (5.0, 70, 21.0, 12), // ALARM (both)
      (2.5, 52, 20.5, 2),  // ALARM
      (4.0, 20, 20.0, 14), // ALARM (lat >= 10%)
      (3.5, 15, 38.0, 12), // ALARM (lat >= 10%)
      (4.5, 65, 39.0, 6),  // ALARM
      (3.0, 80, 20.0, 15), // ALARM
      (4.0, 20, 20.0, 3),  // SAFE
      (3.0, 15, 19.5, 2),  // SAFE
      (5.0, 25, 21.0, 4),  // SAFE
      (4.0, 30, 38.0, 5),  // SAFE
      (3.5, 10, 39.0, 2),  // SAFE
      (2.5, 35, 20.0, 4),  // SAFE
      (4.0, 58, 37.0, 5),  // ALARM
      (5.0, 62, 38.5, 11), // ALARM
      (3.0, 18, 38.0, 13), // ALARM
      (4.0, 12, 20.0, 11), // ALARM
      (4.5, 22, 20.5, 3),  // SAFE
      (3.5, 28, 37.5, 4),  // SAFE
      (6.0, 55, 20.0, 5),  // ALARM
      (5.0, 75, 40.0, 8),  // ALARM
      (4.0, 15, 40.0, 12), // ALARM
      (3.0, 25, 19.0, 3),  // SAFE
      (4.0, 50, 20.0, 2),  // ALARM (exact 50%)
    ];
    for (var i = 0; i < ionmSpecs.length; i++) {
      final (amp, drop, lat, delay) = ionmSpecs[i];
      list.add(_makeEpIonmAlarmQuestion(
        'proc_ep_ionm_${i + 1}',
        baseAmpUv: amp,
        dropPct: drop,
        baseLatMs: lat,
        latDelayPct: delay,
      ));
    }

    // 4.2 Pedicle Screw tEMG + TOF Evaluator (25 cases)
    const temgSpecs = <(String, int, int)>[
      ('L4', 5, 4), ('L5', 6, 4), ('L3', 4, 4), ('S1', 7, 4), ('T10', 5, 4),
      ('L2', 6, 4), ('L4', 3, 4), ('L5', 7, 4), ('T12', 5, 4), ('L3', 6, 4),
      ('L4', 15, 4), ('L5', 18, 4), ('L3', 14, 4), ('S1', 16, 4), ('T11', 20, 4),
      ('L2', 13, 4), ('L4', 17, 4), ('L5', 19, 4), ('L3', 15, 4), ('T10', 14, 4),
      ('L4', 18, 0), ('L5', 20, 1), ('L3', 16, 0), ('S1', 15, 1), ('T12', 19, 0),
    ];
    for (var i = 0; i < temgSpecs.length; i++) {
      final (lvl, ma, tof) = temgSpecs[i];
      list.add(_makeEpTemgQuestion(
          'proc_ep_temg_${i + 1}', level: lvl, ma: ma, tof: tof));
    }

    // 4.3 BAEP Wave I–V Interpeak Latency Evaluator (25 cases)
    const baepSpecs = <(double, double)>[
      (1.6, 3.9), (1.7, 4.0), (1.5, 4.1), (1.8, 3.8), (1.6, 4.2),
      (1.7, 4.1), (1.6, 4.0), (1.5, 3.9), (1.8, 4.0), (1.7, 3.8),
      (1.6, 4.8), (1.7, 5.1), (1.5, 4.9), (1.8, 5.3), (1.6, 5.0),
      (1.7, 5.4), (1.6, 4.7), (1.5, 5.2), (1.7, 4.8), (1.8, 5.5),
      (2.4, 4.0), (2.6, 3.9), (2.5, 4.1), (2.7, 4.0), (2.5, 3.8), // Conductive (Wave I delayed, I-V normal)
    ];
    for (var i = 0; i < baepSpecs.length; i++) {
      final (w1, iToV) = baepSpecs[i];
      list.add(_makeEpBaepQuestion(
          'proc_ep_baep_${i + 1}', wave1Ms: w1, interpeak15Ms: iToV));
    }

    // 4.4 VNG Caloric (COWS), VEP P100 & MSLT (25 cases)
    for (var i = 0; i < 25; i++) {
      list.add(_makeEpVngVepMsltQuestion('proc_ep_adv_${i + 1}', i));
    }
    return list;
  }

  static ClinicalQuestion _makeEpIonmAlarmQuestion(
    String id, {
    required double baseAmpUv,
    required int dropPct,
    required double baseLatMs,
    required int latDelayPct,
  }) {
    final liveAmp = baseAmpUv * (1.0 - dropPct / 100.0);
    final liveLat = baseLatMs * (1.0 + latDelayPct / 100.0);
    final isAlarm = dropPct >= 50 || latDelayPct >= 10;

    return ClinicalQuestion(
      id: id,
      module: GameModuleId.epIonm,
      visual: WaveformVisualType.epSsepN20,
      promptKey: 'proc_ep_ionm_prompt',
      hintKey: 'proc_ep_ionm_hint',
      optionKeys: isAlarm
          ? const [
              'proc_ep_ionm_o_alarm',
              'proc_ep_ionm_o_safe',
              'proc_ep_ionm_o_notch',
              'proc_ep_ionm_o_end',
            ]
          : const [
              'proc_ep_ionm_o_safe',
              'proc_ep_ionm_o_alarm',
              'proc_ep_ionm_o_notch',
              'proc_ep_ionm_o_end',
            ],
      explanationKey: isAlarm
          ? 'proc_ep_ionm_alarm_exp'
          : 'proc_ep_ionm_safe_exp',
      readoutTag:
          'SSEP • Amp ${baseAmpUv.toStringAsFixed(1)}→${liveAmp.toStringAsFixed(1)} µV (−$dropPct%) • Lat +$latDelayPct%',
      params: {
        'bAmp': baseAmpUv.toStringAsFixed(1),
        'lAmp': liveAmp.toStringAsFixed(1),
        'drop': '$dropPct',
        'bLat': baseLatMs.toStringAsFixed(1),
        'lLat': liveLat.toStringAsFixed(1),
        'delay': '$latDelayPct',
      },
    );
  }

  static ClinicalQuestion _makeEpTemgQuestion(
    String id, {
    required String level,
    required int ma,
    required int tof,
  }) {
    final isBlocked = tof < 4;
    final isBreach = !isBlocked && ma < 8;
    final List<String> opts;
    final String expKey;
    if (isBlocked) {
      opts = const [
        'proc_ep_temg_o_tof',
        'proc_ep_temg_o_safe',
        'proc_ep_temg_o_breach',
        'proc_ep_temg_o_volt',
      ];
      expKey = 'proc_ep_temg_tof_exp';
    } else if (isBreach) {
      opts = const [
        'proc_ep_temg_o_breach',
        'proc_ep_temg_o_safe',
        'proc_ep_temg_o_tof',
        'proc_ep_temg_o_volt',
      ];
      expKey = 'proc_ep_temg_breach_exp';
    } else {
      opts = const [
        'proc_ep_temg_o_safe',
        'proc_ep_temg_o_breach',
        'proc_ep_temg_o_tof',
        'proc_ep_temg_o_volt',
      ];
      expKey = 'proc_ep_temg_safe_exp';
    }

    return ClinicalQuestion(
      id: id,
      module: GameModuleId.epIonm,
      visual: WaveformVisualType.ionmPedicleTemg,
      promptKey: 'proc_ep_temg_prompt',
      hintKey: 'proc_ep_temg_hint',
      optionKeys: opts,
      explanationKey: expKey,
      readoutTag: 'Pedicle $level • tEMG: $ma mA • TOF $tof/4',
      params: {
        'level': level,
        'ma': '$ma',
        'tof': '$tof',
      },
    );
  }

  static ClinicalQuestion _makeEpBaepQuestion(
    String id, {
    required double wave1Ms,
    required double interpeak15Ms,
  }) {
    final wave5Ms = wave1Ms + interpeak15Ms;
    final isConductive = wave1Ms >= 2.2 && interpeak15Ms <= 4.4;
    final isRetro = interpeak15Ms >= 4.6;
    final List<String> opts;
    final String expKey;
    if (isConductive) {
      opts = const [
        'proc_ep_baep_o_cond',
        'proc_ep_baep_o_retro',
        'proc_ep_baep_o_norm',
        'proc_ep_baep_o_art',
      ];
      expKey = 'proc_ep_baep_cond_exp';
    } else if (isRetro) {
      opts = const [
        'proc_ep_baep_o_retro',
        'proc_ep_baep_o_norm',
        'proc_ep_baep_o_cond',
        'proc_ep_baep_o_art',
      ];
      expKey = 'proc_ep_baep_retro_exp';
    } else {
      opts = const [
        'proc_ep_baep_o_norm',
        'proc_ep_baep_o_retro',
        'proc_ep_baep_o_cond',
        'proc_ep_baep_o_art',
      ];
      expKey = 'proc_ep_baep_norm_exp';
    }

    return ClinicalQuestion(
      id: id,
      module: GameModuleId.epIonm,
      visual: isRetro
          ? WaveformVisualType.epBaepRetrocochlear
          : WaveformVisualType.epBaepWaves,
      promptKey: 'proc_ep_baep_prompt',
      hintKey: 'proc_ep_baep_hint',
      optionKeys: opts,
      explanationKey: expKey,
      readoutTag:
          'BAEP • I: ${wave1Ms.toStringAsFixed(1)} ms • V: ${wave5Ms.toStringAsFixed(1)} ms • I–V: ${interpeak15Ms.toStringAsFixed(1)} ms',
      params: {
        'w1': wave1Ms.toStringAsFixed(1),
        'w5': wave5Ms.toStringAsFixed(1),
        'ipl': interpeak15Ms.toStringAsFixed(1),
      },
    );
  }

  static ClinicalQuestion _makeEpVngVepMsltQuestion(String id, int idx) {
    final kind = idx % 3;
    if (kind == 0) {
      // VNG Caloric COWS
      final isLeftEar = (idx ~/ 3) % 2 == 0;
      final isWarm = (idx ~/ 6) % 2 == 0;
      final fastLeft = isWarm ? isLeftEar : !isLeftEar;
      return ClinicalQuestion(
        id: id,
        module: GameModuleId.epIonm,
        visual: WaveformVisualType.vngCaloricCows,
        promptKey: 'proc_ep_vng_prompt',
        hintKey: 'proc_ep_vng_hint',
        optionKeys: fastLeft
            ? const [
                'proc_ep_vng_o_left',
                'proc_ep_vng_o_right',
                'proc_ep_vng_o_down',
                'proc_ep_vng_o_none',
              ]
            : const [
                'proc_ep_vng_o_right',
                'proc_ep_vng_o_left',
                'proc_ep_vng_o_down',
                'proc_ep_vng_o_none',
              ],
        explanationKey: 'proc_ep_vng_exp',
        readoutTag:
            'VNG Caloric • ${isLeftEar ? "Left" : "Right"} Ear • ${isWarm ? "Warm 44 °C" : "Cold 30 °C"}',
        params: {
          'ear': isLeftEar ? '@proc_side_left' : '@proc_side_right',
          'water': isWarm ? '@proc_water_warm' : '@proc_water_cold',
          'dir': fastLeft ? '@proc_side_left' : '@proc_side_right',
        },
      );
    } else if (kind == 1) {
      // Pattern VEP P100 asymmetry
      final leftMs = 99 + (idx % 4) * 2;
      final isDelayed = idx % 2 == 0;
      final rightMs = isDelayed ? leftMs + 22 + (idx % 5) * 3 : leftMs + 2;
      final diff = (rightMs - leftMs).abs();
      return ClinicalQuestion(
        id: id,
        module: GameModuleId.epIonm,
        visual: WaveformVisualType.epVepP100Delayed,
        promptKey: 'proc_ep_vep_prompt',
        hintKey: 'proc_ep_vep_hint',
        optionKeys: isDelayed
            ? const [
                'proc_ep_vep_o_right_delay',
                'proc_ep_vep_o_normal',
                'proc_ep_vep_o_left_delay',
                'proc_ep_vep_o_baep',
              ]
            : const [
                'proc_ep_vep_o_normal',
                'proc_ep_vep_o_right_delay',
                'proc_ep_vep_o_left_delay',
                'proc_ep_vep_o_baep',
              ],
        explanationKey: isDelayed
            ? 'proc_ep_vep_delay_exp'
            : 'proc_ep_vep_norm_exp',
        readoutTag: 'Pattern VEP • OS: $leftMs ms • OD: $rightMs ms (Δ$diff ms)',
        params: {
          'os': '$leftMs',
          'od': '$rightMs',
          'diff': '$diff',
        },
      );
    } else {
      // MSLT Narcolepsy criteria (MSL <= 8 min & >= 2 SOREMPs)
      final isNarcolepsy = idx % 2 == 0;
      final msl = isNarcolepsy
          ? (3.5 + (idx % 4) * 0.9).toStringAsFixed(1)
          : (11.2 + (idx % 4) * 1.1).toStringAsFixed(1);
      final soremps = isNarcolepsy ? 2 + (idx % 3) : 0;
      return ClinicalQuestion(
        id: id,
        module: GameModuleId.epIonm,
        visual: WaveformVisualType.psgMsltSoremp,
        promptKey: 'proc_ep_mslt_prompt',
        hintKey: 'proc_ep_mslt_hint',
        optionKeys: isNarcolepsy
            ? const [
                'proc_ep_mslt_o_narco',
                'proc_ep_mslt_o_norm',
                'proc_ep_mslt_o_osa',
                'proc_ep_mslt_o_rbd',
              ]
            : const [
                'proc_ep_mslt_o_norm',
                'proc_ep_mslt_o_narco',
                'proc_ep_mslt_o_osa',
                'proc_ep_mslt_o_rbd',
              ],
        explanationKey: isNarcolepsy
            ? 'proc_ep_mslt_narco_exp'
            : 'proc_ep_mslt_norm_exp',
        readoutTag: 'MSLT • Mean Lat: $msl min • SOREMPs: $soremps',
        params: {
          'msl': msl,
          'soremps': '$soremps',
        },
      );
    }
  }
}
