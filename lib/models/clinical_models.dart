import 'dart:math';
import '../l10n/app_localizations.dart';
import '../services/clinical_question_generator.dart';

enum GameModuleId {
  tenTwenty('ten_twenty'),
  eegLab('eeg_lab'),
  emgNcs('emg_ncs'),
  psgSafety('psg_safety'),
  epIonm('ep_ionm'),
  examShift('exam_shift'),
  dailyChallenge('daily_challenge');

  final String storageKey;
  const GameModuleId(this.storageKey);
}

enum WaveformVisualType {
  // EEG Lab (17 clinical traces)
  eegAlpha,
  eegBeta,
  eegTheta,
  eegDelta,
  eegSpikeWave3Hz,
  eegSpindleKComplex,
  eegEyeBlink,
  eegMains60Hz,
  eegEmgMuscle,
  eegEkgArtifact,
  eegElectrodePop,
  eegHypsarrhythmia,
  eegBurstSuppression,
  eegTriphasic,
  eegMuRhythm,
  eegRolandicSpikes,
  eegLpdPled,

  // EMG / NCS / Evoked Potentials (14 clinical traces)
  ncsMedianNormalCalc,
  ncsCarpalTunnel,
  ncsUlnarConductionBlock,
  emgFibrillations,
  emgMyopathicMuap,
  epVepP100Delayed,
  ncsHReflex,
  epBaepWaves,
  ncsRnsDecrement,
  ncsLemsIncrement,
  epSsepN20,
  ncsAxonalLowAmp,
  emgMyotonicDischarge,
  ncsFwaveProlonged,

  // PSG & Clinical Safety (14 clinical traces)
  psgRemStage,
  psgObstructiveApnea,
  psgCentralApnea,
  eegPhaseReversalF3,
  eegHffFilterDistortion,
  safetyGroundLoop,
  psgN3SlowWave,
  eegHighImpedanceO1,
  psgPlms,
  psgCheyneStokes,
  eegPhotoparoxysmal,
  eegHyperventilationSlowing,
  psgRbdNoAtonia,
  eegBrainDeathEci,

  // EP, IONM & Specialized ENP (16 clinical traces)
  epBaepRetrocochlear,
  epBaepClickPolarity,
  epFlashErg,
  epSsepAveragingSnr,
  ionmTcMepTiva,
  ionmPedicleTemg,
  ionmCentralSulcusPr,
  ionmCn7ATrain,
  reflexBlinkR1R2,
  autoSsrSudomotor,
  autoRrivVagal,
  vngCaloricCows,
  emgSingleFiberJitter,
  tmsCmctMotor,
  eegNeonatalTraceAlternant,
  psgMsltSoremp,
}

class ElectrodeNode {
  final String id;
  final String label;
  final String? altLabel;
  /// Normalized coordinates in [-1.0, 1.0] inside the head circle.
  /// x: -1 = left ear, +1 = right ear; y: -1 = nasion (top), +1 = inion (bottom).
  final double nx;
  final double ny;
  final String clueKey;
  final String pearlKey;

  const ElectrodeNode({
    required this.id,
    required this.label,
    this.altLabel,
    required this.nx,
    required this.ny,
    required this.clueKey,
    required this.pearlKey,
  });
}

class ClinicalQuestion {
  final String id;
  final GameModuleId module;
  final WaveformVisualType visual;
  final String promptKey;
  final String hintKey;
  final List<String> optionKeys;
  /// Index in [optionKeys] that is always correct before shuffling.
  final int correctOptionIndex;
  final String explanationKey;
  final String? readoutTag;
  /// Optional localization substitution parameters (values prefixed with `@`
  /// are resolved recursively as localization keys in the active language).
  final Map<String, String> params;

  const ClinicalQuestion({
    required this.id,
    required this.module,
    required this.visual,
    required this.promptKey,
    required this.hintKey,
    required this.optionKeys,
    this.correctOptionIndex = 0,
    required this.explanationKey,
    this.readoutTag,
    this.params = const {},
  });

  /// Resolves [key] in the active [l10n] locale, recursively translating any
  /// parameter value prefixed with `@`.
  String resolveText(AppLocalizations l10n, String key) {
    if (params.isEmpty) return l10n.tr(key);
    final resolved = <String, String>{};
    for (final entry in params.entries) {
      final v = entry.value;
      resolved[entry.key] = v.startsWith('@') ? l10n.tr(v.substring(1)) : v;
    }
    return l10n.tr(key, resolved);
  }
}

class ShuffledQuestion {
  final ClinicalQuestion question;
  final List<String> shuffledOptionKeys;
  final int correctShuffledIndex;

  const ShuffledQuestion({
    required this.question,
    required this.shuffledOptionKeys,
    required this.correctShuffledIndex,
  });
}

class ClinicalDataBank {
  static const List<ElectrodeNode> electrodes1020 = [
    // Frontopolar
    ElectrodeNode(
      id: 'fp1',
      label: 'Fp1',
      nx: -0.31,
      ny: -0.82,
      clueKey: 'el_fp1_clue',
      pearlKey: 'el_fp1_pearl',
    ),
    ElectrodeNode(
      id: 'fp2',
      label: 'Fp2',
      nx: 0.31,
      ny: -0.82,
      clueKey: 'el_fp2_clue',
      pearlKey: 'el_fp2_pearl',
    ),

    // Frontal row
    ElectrodeNode(
      id: 'f7',
      label: 'F7',
      nx: -0.74,
      ny: -0.46,
      clueKey: 'el_f7_clue',
      pearlKey: 'el_f7_pearl',
    ),
    ElectrodeNode(
      id: 'f3',
      label: 'F3',
      nx: -0.38,
      ny: -0.42,
      clueKey: 'el_f3_clue',
      pearlKey: 'el_f3_pearl',
    ),
    ElectrodeNode(
      id: 'fz',
      label: 'Fz',
      nx: 0.0,
      ny: -0.42,
      clueKey: 'el_fz_clue',
      pearlKey: 'el_fz_pearl',
    ),
    ElectrodeNode(
      id: 'f4',
      label: 'F4',
      nx: 0.38,
      ny: -0.42,
      clueKey: 'el_f4_clue',
      pearlKey: 'el_f4_pearl',
    ),
    ElectrodeNode(
      id: 'f8',
      label: 'F8',
      nx: 0.74,
      ny: -0.46,
      clueKey: 'el_f8_clue',
      pearlKey: 'el_f8_pearl',
    ),

    // Central / Mid-Temporal row
    ElectrodeNode(
      id: 't3',
      label: 'T3',
      altLabel: 'T7',
      nx: -0.86,
      ny: 0.0,
      clueKey: 'el_t3_clue',
      pearlKey: 'el_t3_pearl',
    ),
    ElectrodeNode(
      id: 'c3',
      label: 'C3',
      nx: -0.43,
      ny: 0.0,
      clueKey: 'el_c3_clue',
      pearlKey: 'el_c3_pearl',
    ),
    ElectrodeNode(
      id: 'cz',
      label: 'Cz',
      nx: 0.0,
      ny: 0.0,
      clueKey: 'el_cz_clue',
      pearlKey: 'el_cz_pearl',
    ),
    ElectrodeNode(
      id: 'c4',
      label: 'C4',
      nx: 0.43,
      ny: 0.0,
      clueKey: 'el_c4_clue',
      pearlKey: 'el_c4_pearl',
    ),
    ElectrodeNode(
      id: 't4',
      label: 'T4',
      altLabel: 'T8',
      nx: 0.86,
      ny: 0.0,
      clueKey: 'el_t4_clue',
      pearlKey: 'el_t4_pearl',
    ),

    // Parietal / Posterior Temporal row
    ElectrodeNode(
      id: 't5',
      label: 'T5',
      altLabel: 'P7',
      nx: -0.74,
      ny: 0.46,
      clueKey: 'el_t5_clue',
      pearlKey: 'el_t5_pearl',
    ),
    ElectrodeNode(
      id: 'p3',
      label: 'P3',
      nx: -0.38,
      ny: 0.42,
      clueKey: 'el_p3_clue',
      pearlKey: 'el_p3_pearl',
    ),
    ElectrodeNode(
      id: 'pz',
      label: 'Pz',
      nx: 0.0,
      ny: 0.42,
      clueKey: 'el_pz_clue',
      pearlKey: 'el_pz_pearl',
    ),
    ElectrodeNode(
      id: 'p4',
      label: 'P4',
      nx: 0.38,
      ny: 0.42,
      clueKey: 'el_p4_clue',
      pearlKey: 'el_p4_pearl',
    ),
    ElectrodeNode(
      id: 't6',
      label: 'T6',
      altLabel: 'P8',
      nx: 0.74,
      ny: 0.46,
      clueKey: 'el_t6_clue',
      pearlKey: 'el_t6_pearl',
    ),

    // Occipital
    ElectrodeNode(
      id: 'o1',
      label: 'O1',
      nx: -0.31,
      ny: 0.82,
      clueKey: 'el_o1_clue',
      pearlKey: 'el_o1_pearl',
    ),
    ElectrodeNode(
      id: 'o2',
      label: 'O2',
      nx: 0.31,
      ny: 0.82,
      clueKey: 'el_o2_clue',
      pearlKey: 'el_o2_pearl',
    ),
  ];

  static const List<ClinicalQuestion> eegQuestions = [
    ClinicalQuestion(
      id: 'eeg_q1',
      module: GameModuleId.eegLab,
      visual: WaveformVisualType.eegAlpha,
      promptKey: 'eeg_q1_prompt',
      hintKey: 'eeg_q1_hint',
      optionKeys: ['eeg_q1_o1', 'eeg_q1_o2', 'eeg_q1_o3', 'eeg_q1_o4'],
      explanationKey: 'eeg_q1_exp',
      readoutTag: '10.0 Hz • O1/O2 • Eyes Closed',
    ),
    ClinicalQuestion(
      id: 'eeg_q2',
      module: GameModuleId.eegLab,
      visual: WaveformVisualType.eegBeta,
      promptKey: 'eeg_q2_prompt',
      hintKey: 'eeg_q2_hint',
      optionKeys: ['eeg_q2_o1', 'eeg_q2_o2', 'eeg_q2_o3', 'eeg_q2_o4'],
      explanationKey: 'eeg_q2_exp',
      readoutTag: '22 Hz • F3/F4 • Low Voltage',
    ),
    ClinicalQuestion(
      id: 'eeg_q3',
      module: GameModuleId.eegLab,
      visual: WaveformVisualType.eegTheta,
      promptKey: 'eeg_q3_prompt',
      hintKey: 'eeg_q3_hint',
      optionKeys: ['eeg_q3_o1', 'eeg_q3_o2', 'eeg_q3_o3', 'eeg_q3_o4'],
      explanationKey: 'eeg_q3_exp',
      readoutTag: '5.5 Hz • Diffuse • Drowsy',
    ),
    ClinicalQuestion(
      id: 'eeg_q4',
      module: GameModuleId.eegLab,
      visual: WaveformVisualType.eegDelta,
      promptKey: 'eeg_q4_prompt',
      hintKey: 'eeg_q4_hint',
      optionKeys: ['eeg_q4_o1', 'eeg_q4_o2', 'eeg_q4_o3', 'eeg_q4_o4'],
      explanationKey: 'eeg_q4_exp',
      readoutTag: '1.8 Hz • >75 µV • Deep Sleep',
    ),
    ClinicalQuestion(
      id: 'eeg_q5',
      module: GameModuleId.eegLab,
      visual: WaveformVisualType.eegSpikeWave3Hz,
      promptKey: 'eeg_q5_prompt',
      hintKey: 'eeg_q5_hint',
      optionKeys: ['eeg_q5_o1', 'eeg_q5_o2', 'eeg_q5_o3', 'eeg_q5_o4'],
      explanationKey: 'eeg_q5_exp',
      readoutTag: '3.0 Hz • Generalized • HV',
    ),
    ClinicalQuestion(
      id: 'eeg_q6',
      module: GameModuleId.eegLab,
      visual: WaveformVisualType.eegSpindleKComplex,
      promptKey: 'eeg_q6_prompt',
      hintKey: 'eeg_q6_hint',
      optionKeys: ['eeg_q6_o1', 'eeg_q6_o2', 'eeg_q6_o3', 'eeg_q6_o4'],
      explanationKey: 'eeg_q6_exp',
      readoutTag: '13 Hz Sigma + Biphasic • Fz-Cz',
    ),
    ClinicalQuestion(
      id: 'eeg_q7',
      module: GameModuleId.eegLab,
      visual: WaveformVisualType.eegEyeBlink,
      promptKey: 'eeg_q7_prompt',
      hintKey: 'eeg_q7_hint',
      optionKeys: ['eeg_q7_o1', 'eeg_q7_o2', 'eeg_q7_o3', 'eeg_q7_o4'],
      explanationKey: 'eeg_q7_exp',
      readoutTag: 'Fp1-F3 / Fp2-F4 • Corneal Dipole',
    ),
    ClinicalQuestion(
      id: 'eeg_q8',
      module: GameModuleId.eegLab,
      visual: WaveformVisualType.eegMains60Hz,
      promptKey: 'eeg_q8_prompt',
      hintKey: 'eeg_q8_hint',
      optionKeys: ['eeg_q8_o1', 'eeg_q8_o2', 'eeg_q8_o3', 'eeg_q8_o4'],
      explanationKey: 'eeg_q8_exp',
      readoutTag: 'T3 Imp: 28 kΩ • Notch OFF',
    ),
    ClinicalQuestion(
      id: 'eeg_q9',
      module: GameModuleId.eegLab,
      visual: WaveformVisualType.eegEmgMuscle,
      promptKey: 'eeg_q9_prompt',
      hintKey: 'eeg_q9_hint',
      optionKeys: ['eeg_q9_o1', 'eeg_q9_o2', 'eeg_q9_o3', 'eeg_q9_o4'],
      explanationKey: 'eeg_q9_exp',
      readoutTag: '>40 Hz • F7-T3 / F8-T4',
    ),
    ClinicalQuestion(
      id: 'eeg_q10',
      module: GameModuleId.eegLab,
      visual: WaveformVisualType.eegEkgArtifact,
      promptKey: 'eeg_q10_prompt',
      hintKey: 'eeg_q10_hint',
      optionKeys: ['eeg_q10_o1', 'eeg_q10_o2', 'eeg_q10_o3', 'eeg_q10_o4'],
      explanationKey: 'eeg_q10_exp',
      readoutTag: '70 BPM • Time-Locked to EKG',
    ),
    ClinicalQuestion(
      id: 'eeg_q11',
      module: GameModuleId.eegLab,
      visual: WaveformVisualType.eegElectrodePop,
      promptKey: 'eeg_q11_prompt',
      hintKey: 'eeg_q11_hint',
      optionKeys: ['eeg_q11_o1', 'eeg_q11_o2', 'eeg_q11_o3', 'eeg_q11_o4'],
      explanationKey: 'eeg_q11_exp',
      readoutTag: 'C4 Single Lead • Step Decay',
    ),
    ClinicalQuestion(
      id: 'eeg_q12',
      module: GameModuleId.eegLab,
      visual: WaveformVisualType.eegHypsarrhythmia,
      promptKey: 'eeg_q12_prompt',
      hintKey: 'eeg_q12_hint',
      optionKeys: ['eeg_q12_o1', 'eeg_q12_o2', 'eeg_q12_o3', 'eeg_q12_o4'],
      explanationKey: 'eeg_q12_exp',
      readoutTag: '6 mo • >200 µV • Chaotic Spikes',
    ),
    ClinicalQuestion(
      id: 'eeg_q13',
      module: GameModuleId.eegLab,
      visual: WaveformVisualType.eegBurstSuppression,
      promptKey: 'eeg_q13_prompt',
      hintKey: 'eeg_q13_hint',
      optionKeys: ['eeg_q13_o1', 'eeg_q13_o2', 'eeg_q13_o3', 'eeg_q13_o4'],
      explanationKey: 'eeg_q13_exp',
      readoutTag: 'ICU Propofol • <10 µV Flat Intervals',
    ),
    ClinicalQuestion(
      id: 'eeg_q14',
      module: GameModuleId.eegLab,
      visual: WaveformVisualType.eegTriphasic,
      promptKey: 'eeg_q14_prompt',
      hintKey: 'eeg_q14_hint',
      optionKeys: ['eeg_q14_o1', 'eeg_q14_o2', 'eeg_q14_o3', 'eeg_q14_o4'],
      explanationKey: 'eeg_q14_exp',
      readoutTag: '2 Hz • Frontal Max • A-P Lag',
    ),
    ClinicalQuestion(
      id: 'eeg_q15',
      module: GameModuleId.eegLab,
      visual: WaveformVisualType.eegMuRhythm,
      promptKey: 'eeg_q15_prompt',
      hintKey: 'eeg_q15_hint',
      optionKeys: ['eeg_q15_o1', 'eeg_q15_o2', 'eeg_q15_o3', 'eeg_q15_o4'],
      explanationKey: 'eeg_q15_exp',
      readoutTag: '9 Hz Arciform • C3/C4 • Fist Blocks',
    ),
    ClinicalQuestion(
      id: 'eeg_q16',
      module: GameModuleId.eegLab,
      visual: WaveformVisualType.eegRolandicSpikes,
      promptKey: 'eeg_q16_prompt',
      hintKey: 'eeg_q16_hint',
      optionKeys: ['eeg_q16_o1', 'eeg_q16_o2', 'eeg_q16_o3', 'eeg_q16_o4'],
      explanationKey: 'eeg_q16_exp',
      readoutTag: 'Child Sleep • C3/T3 • Horizontal Dipole',
    ),
    ClinicalQuestion(
      id: 'eeg_q17',
      module: GameModuleId.eegLab,
      visual: WaveformVisualType.eegLpdPled,
      promptKey: 'eeg_q17_prompt',
      hintKey: 'eeg_q17_hint',
      optionKeys: ['eeg_q17_o1', 'eeg_q17_o2', 'eeg_q17_o3', 'eeg_q17_o4'],
      explanationKey: 'eeg_q17_exp',
      readoutTag: 'ICU cEEG • 1 Hz Left Temporal • HSV/Stroke',
    ),
    ClinicalQuestion(
      id: 'eeg_q18',
      module: GameModuleId.eegLab,
      visual: WaveformVisualType.eegTheta,
      promptKey: 'eeg_q18_prompt',
      hintKey: 'eeg_q18_hint',
      optionKeys: ['eeg_q18_o1', 'eeg_q18_o2', 'eeg_q18_o3', 'eeg_q18_o4'],
      explanationKey: 'eeg_q18_exp',
      readoutTag: 'Light Sleep N1/N2 • O1/O2 • Positive Checkmark',
    ),
    ClinicalQuestion(
      id: 'eeg_q19',
      module: GameModuleId.eegLab,
      visual: WaveformVisualType.eegAlpha,
      promptKey: 'eeg_q19_prompt',
      hintKey: 'eeg_q19_hint',
      optionKeys: ['eeg_q19_o1', 'eeg_q19_o2', 'eeg_q19_o3', 'eeg_q19_o4'],
      explanationKey: 'eeg_q19_exp',
      readoutTag: 'Awake Visual Scan • O1/O2 • Positive Triangular',
    ),
    ClinicalQuestion(
      id: 'eeg_q20',
      module: GameModuleId.eegLab,
      visual: WaveformVisualType.eegBeta,
      promptKey: 'eeg_q20_prompt',
      hintKey: 'eeg_q20_hint',
      optionKeys: ['eeg_q20_o1', 'eeg_q20_o2', 'eeg_q20_o3', 'eeg_q20_o4'],
      explanationKey: 'eeg_q20_exp',
      readoutTag: 'Prior Craniotomy • Focal Sharp Fast Activity',
    ),
    ClinicalQuestion(
      id: 'eeg_q21',
      module: GameModuleId.eegLab,
      visual: WaveformVisualType.eegTheta,
      promptKey: 'eeg_q21_prompt',
      hintKey: 'eeg_q21_hint',
      optionKeys: ['eeg_q21_o1', 'eeg_q21_o2', 'eeg_q21_o3', 'eeg_q21_o4'],
      explanationKey: 'eeg_q21_exp',
      readoutTag: 'Adolescent Drowsiness • Posterior Temporal • Benign',
    ),
    ClinicalQuestion(
      id: 'eeg_q22',
      module: GameModuleId.eegLab,
      visual: WaveformVisualType.eegDelta,
      promptKey: 'eeg_q22_prompt',
      hintKey: 'eeg_q22_hint',
      optionKeys: ['eeg_q22_o1', 'eeg_q22_o2', 'eeg_q22_o3', 'eeg_q22_o4'],
      explanationKey: 'eeg_q22_exp',
      readoutTag: 'Bifrontal 2.5 Hz Rhythmic Delta • Encephalopathy',
    ),
    ClinicalQuestion(
      id: 'eeg_q23',
      module: GameModuleId.eegLab,
      visual: WaveformVisualType.eegMuRhythm,
      promptKey: 'eeg_q23_prompt',
      hintKey: 'eeg_q23_hint',
      optionKeys: ['eeg_q23_o1', 'eeg_q23_o2', 'eeg_q23_o3', 'eeg_q23_o4'],
      explanationKey: 'eeg_q23_exp',
      readoutTag: 'Older Adult Drowsy • T3/T4 • No Slow Wave',
    ),
    ClinicalQuestion(
      id: 'eeg_q24',
      module: GameModuleId.eegLab,
      visual: WaveformVisualType.eegLpdPled,
      promptKey: 'eeg_q24_prompt',
      hintKey: 'eeg_q24_hint',
      optionKeys: ['eeg_q24_o1', 'eeg_q24_o2', 'eeg_q24_o3', 'eeg_q24_o4'],
      explanationKey: 'eeg_q24_exp',
      readoutTag: 'Left Anterior Temporal • Rhythmic 2 Hz Delta',
    ),
    ClinicalQuestion(
      id: 'eeg_q25',
      module: GameModuleId.eegLab,
      visual: WaveformVisualType.eegSpikeWave3Hz,
      promptKey: 'eeg_q25_prompt',
      hintKey: 'eeg_q25_hint',
      optionKeys: ['eeg_q25_o1', 'eeg_q25_o2', 'eeg_q25_o3', 'eeg_q25_o4'],
      explanationKey: 'eeg_q25_exp',
      readoutTag: 'Generalized 1.5–2 Hz Slow Spike-Wave • LGS',
    ),
    ClinicalQuestion(
      id: 'eeg_q26',
      module: GameModuleId.eegLab,
      visual: WaveformVisualType.eegAlpha,
      promptKey: 'eeg_q26_prompt',
      hintKey: 'eeg_q26_hint',
      optionKeys: ['eeg_q26_o1', 'eeg_q26_o2', 'eeg_q26_o3', 'eeg_q26_o4'],
      explanationKey: 'eeg_q26_exp',
      readoutTag: 'Post-Arrest Coma • Unreactive Anterior 9 Hz',
    ),
    ClinicalQuestion(
      id: 'eeg_q27',
      module: GameModuleId.eegLab,
      visual: WaveformVisualType.eegHighImpedanceO1,
      promptKey: 'eeg_q27_prompt',
      hintKey: 'eeg_q27_hint',
      optionKeys: ['eeg_q27_o1', 'eeg_q27_o2', 'eeg_q27_o3', 'eeg_q27_o4'],
      explanationKey: 'eeg_q27_exp',
      readoutTag: 'Ultra-Slow <0.5 Hz Baseline Sway • Diaphoresis',
    ),
  ];

  static const List<ClinicalQuestion> emgQuestions = [
    ClinicalQuestion(
      id: 'emg_q1',
      module: GameModuleId.emgNcs,
      visual: WaveformVisualType.ncsMedianNormalCalc,
      promptKey: 'emg_q1_prompt',
      hintKey: 'emg_q1_hint',
      optionKeys: ['emg_q1_o1', 'emg_q1_o2', 'emg_q1_o3', 'emg_q1_o4'],
      explanationKey: 'emg_q1_exp',
      readoutTag: 'd = 240 mm • DL 3.5 ms • PL 7.5 ms',
    ),
    ClinicalQuestion(
      id: 'emg_q2',
      module: GameModuleId.emgNcs,
      visual: WaveformVisualType.ncsCarpalTunnel,
      promptKey: 'emg_q2_prompt',
      hintKey: 'emg_q2_hint',
      optionKeys: ['emg_q2_o1', 'emg_q2_o2', 'emg_q2_o3', 'emg_q2_o4'],
      explanationKey: 'emg_q2_exp',
      readoutTag: 'Median DL: 5.8 ms • Ulnar: 2.7 ms',
    ),
    ClinicalQuestion(
      id: 'emg_q3',
      module: GameModuleId.emgNcs,
      visual: WaveformVisualType.ncsUlnarConductionBlock,
      promptKey: 'emg_q3_prompt',
      hintKey: 'emg_q3_hint',
      optionKeys: ['emg_q3_o1', 'emg_q3_o2', 'emg_q3_o3', 'emg_q3_o4'],
      explanationKey: 'emg_q3_exp',
      readoutTag: 'CMAP: 10 mV → 3.8 mV (-62%)',
    ),
    ClinicalQuestion(
      id: 'emg_q4',
      module: GameModuleId.emgNcs,
      visual: WaveformVisualType.emgFibrillations,
      promptKey: 'emg_q4_prompt',
      hintKey: 'emg_q4_hint',
      optionKeys: ['emg_q4_o1', 'emg_q4_o2', 'emg_q4_o3', 'emg_q4_o4'],
      explanationKey: 'emg_q4_exp',
      readoutTag: 'Needle EMG • Rest • 50 µV/div',
    ),
    ClinicalQuestion(
      id: 'emg_q5',
      module: GameModuleId.emgNcs,
      visual: WaveformVisualType.emgMyopathicMuap,
      promptKey: 'emg_q5_prompt',
      hintKey: 'emg_q5_hint',
      optionKeys: ['emg_q5_o1', 'emg_q5_o2', 'emg_q5_o3', 'emg_q5_o4'],
      explanationKey: 'emg_q5_exp',
      readoutTag: 'MUAP <5 ms • <300 µV • Early Rec.',
    ),
    ClinicalQuestion(
      id: 'emg_q6',
      module: GameModuleId.emgNcs,
      visual: WaveformVisualType.epVepP100Delayed,
      promptKey: 'emg_q6_prompt',
      hintKey: 'emg_q6_hint',
      optionKeys: ['emg_q6_o1', 'emg_q6_o2', 'emg_q6_o3', 'emg_q6_o4'],
      explanationKey: 'emg_q6_exp',
      readoutTag: 'VEP Oz-Fz • OD 138 ms | OS 102 ms',
    ),
    ClinicalQuestion(
      id: 'emg_q7',
      module: GameModuleId.emgNcs,
      visual: WaveformVisualType.ncsHReflex,
      promptKey: 'emg_q7_prompt',
      hintKey: 'emg_q7_hint',
      optionKeys: ['emg_q7_o1', 'emg_q7_o2', 'emg_q7_o3', 'emg_q7_o4'],
      explanationKey: 'emg_q7_exp',
      readoutTag: 'Soleus • Submaximal • ~30 ms',
    ),
    ClinicalQuestion(
      id: 'emg_q8',
      module: GameModuleId.emgNcs,
      visual: WaveformVisualType.epBaepWaves,
      promptKey: 'emg_q8_prompt',
      hintKey: 'emg_q8_hint',
      optionKeys: ['emg_q8_o1', 'emg_q8_o2', 'emg_q8_o3', 'emg_q8_o4'],
      explanationKey: 'emg_q8_exp',
      readoutTag: 'BAEP / ABR • Waves I–V • 10 ms',
    ),
    ClinicalQuestion(
      id: 'emg_q9',
      module: GameModuleId.emgNcs,
      visual: WaveformVisualType.ncsRnsDecrement,
      promptKey: 'emg_q9_prompt',
      hintKey: 'emg_q9_hint',
      optionKeys: ['emg_q9_o1', 'emg_q9_o2', 'emg_q9_o3', 'emg_q9_o4'],
      explanationKey: 'emg_q9_exp',
      readoutTag: '3 Hz RNS • -24% Decrement (1→4)',
    ),
    ClinicalQuestion(
      id: 'emg_q10',
      module: GameModuleId.emgNcs,
      visual: WaveformVisualType.ncsLemsIncrement,
      promptKey: 'emg_q10_prompt',
      hintKey: 'emg_q10_hint',
      optionKeys: ['emg_q10_o1', 'emg_q10_o2', 'emg_q10_o3', 'emg_q10_o4'],
      explanationKey: 'emg_q10_exp',
      readoutTag: 'CMAP 1.2 → 3.8 mV (+220% Post-Ex)',
    ),
    ClinicalQuestion(
      id: 'emg_q11',
      module: GameModuleId.emgNcs,
      visual: WaveformVisualType.epSsepN20,
      promptKey: 'emg_q11_prompt',
      hintKey: 'emg_q11_hint',
      optionKeys: ['emg_q11_o1', 'emg_q11_o2', 'emg_q11_o3', 'emg_q11_o4'],
      explanationKey: 'emg_q11_exp',
      readoutTag: 'Median SSEP • CPc-Fz • N20 Peak',
    ),
    ClinicalQuestion(
      id: 'emg_q12',
      module: GameModuleId.emgNcs,
      visual: WaveformVisualType.ncsAxonalLowAmp,
      promptKey: 'emg_q12_prompt',
      hintKey: 'emg_q12_hint',
      optionKeys: ['emg_q12_o1', 'emg_q12_o2', 'emg_q12_o3', 'emg_q12_o4'],
      explanationKey: 'emg_q12_exp',
      readoutTag: 'CMAP -75% • NCV Preserved (>85%)',
    ),
    ClinicalQuestion(
      id: 'emg_q13',
      module: GameModuleId.emgNcs,
      visual: WaveformVisualType.emgMyotonicDischarge,
      promptKey: 'emg_q13_prompt',
      hintKey: 'emg_q13_hint',
      optionKeys: ['emg_q13_o1', 'emg_q13_o2', 'emg_q13_o3', 'emg_q13_o4'],
      explanationKey: 'emg_q13_exp',
      readoutTag: '20–150 Hz Wax-Wane • Dive-Bomber',
    ),
    ClinicalQuestion(
      id: 'emg_q14',
      module: GameModuleId.emgNcs,
      visual: WaveformVisualType.ncsFwaveProlonged,
      promptKey: 'emg_q14_prompt',
      hintKey: 'emg_q14_hint',
      optionKeys: ['emg_q14_o1', 'emg_q14_o2', 'emg_q14_o3', 'emg_q14_o4'],
      explanationKey: 'emg_q14_exp',
      readoutTag: 'Supramaximal • F-Lat: 42 ms (Prolonged)',
    ),
    ClinicalQuestion(
      id: 'emg_q15',
      module: GameModuleId.emgNcs,
      visual: WaveformVisualType.ncsUlnarConductionBlock,
      promptKey: 'emg_q15_prompt',
      hintKey: 'emg_q15_hint',
      optionKeys: ['emg_q15_o1', 'emg_q15_o2', 'emg_q15_o3', 'emg_q15_o4'],
      explanationKey: 'emg_q15_exp',
      readoutTag: 'Median Elbow CMAP > Wrist • Forearm Crossover',
    ),
    ClinicalQuestion(
      id: 'emg_q16',
      module: GameModuleId.emgNcs,
      visual: WaveformVisualType.ncsCarpalTunnel,
      promptKey: 'emg_q16_prompt',
      hintKey: 'emg_q16_hint',
      optionKeys: ['emg_q16_o1', 'emg_q16_o2', 'emg_q16_o3', 'emg_q16_o4'],
      explanationKey: 'emg_q16_exp',
      readoutTag: 'Hand Temp: 27 °C • NCV 41 m/s • High SNAP',
    ),
    ClinicalQuestion(
      id: 'emg_q17',
      module: GameModuleId.emgNcs,
      visual: WaveformVisualType.ncsUlnarConductionBlock,
      promptKey: 'emg_q17_prompt',
      hintKey: 'emg_q17_hint',
      optionKeys: ['emg_q17_o1', 'emg_q17_o2', 'emg_q17_o3', 'emg_q17_o4'],
      explanationKey: 'emg_q17_exp',
      readoutTag: 'Foot Drop • Fibular Head Block • TP Spared',
    ),
    ClinicalQuestion(
      id: 'emg_q18',
      module: GameModuleId.emgNcs,
      visual: WaveformVisualType.ncsAxonalLowAmp,
      promptKey: 'emg_q18_prompt',
      hintKey: 'emg_q18_hint',
      optionKeys: ['emg_q18_o1', 'emg_q18_o2', 'emg_q18_o3', 'emg_q18_o4'],
      explanationKey: 'emg_q18_exp',
      readoutTag: 'Wrist Drop • Brachioradialis Weak • Triceps OK',
    ),
    ClinicalQuestion(
      id: 'emg_q19',
      module: GameModuleId.emgNcs,
      visual: WaveformVisualType.ncsMedianNormalCalc,
      promptKey: 'emg_q19_prompt',
      hintKey: 'emg_q19_hint',
      optionKeys: ['emg_q19_o1', 'emg_q19_o2', 'emg_q19_o3', 'emg_q19_o4'],
      explanationKey: 'emg_q19_exp',
      readoutTag: 'Dermatomal Numbness • Normal SNAP • DRG Intact',
    ),
    ClinicalQuestion(
      id: 'emg_q20',
      module: GameModuleId.emgNcs,
      visual: WaveformVisualType.emgFibrillations,
      promptKey: 'emg_q20_prompt',
      hintKey: 'emg_q20_hint',
      optionKeys: ['emg_q20_o1', 'emg_q20_o2', 'emg_q20_o3', 'emg_q20_o4'],
      explanationKey: 'emg_q20_exp',
      readoutTag: 'Resting EMG • Initial Positive Sharp Wave',
    ),
    ClinicalQuestion(
      id: 'emg_q21',
      module: GameModuleId.emgNcs,
      visual: WaveformVisualType.emgMyopathicMuap,
      promptKey: 'emg_q21_prompt',
      hintKey: 'emg_q21_hint',
      optionKeys: ['emg_q21_o1', 'emg_q21_o2', 'emg_q21_o3', 'emg_q21_o4'],
      explanationKey: 'emg_q21_exp',
      readoutTag: 'Large Long MUAP (>15 ms, 5 mV) • Reduced Recr.',
    ),
    ClinicalQuestion(
      id: 'emg_q22',
      module: GameModuleId.emgNcs,
      visual: WaveformVisualType.emgMyotonicDischarge,
      promptKey: 'emg_q22_prompt',
      hintKey: 'emg_q22_hint',
      optionKeys: ['emg_q22_o1', 'emg_q22_o2', 'emg_q22_o3', 'emg_q22_o4'],
      explanationKey: 'emg_q22_exp',
      readoutTag: 'Abrupt Start/Stop • Constant Machine-Gun Audio',
    ),
    ClinicalQuestion(
      id: 'emg_q23',
      module: GameModuleId.emgNcs,
      visual: WaveformVisualType.ncsMedianNormalCalc,
      promptKey: 'emg_q23_prompt',
      hintKey: 'emg_q23_hint',
      optionKeys: ['emg_q23_o1', 'emg_q23_o2', 'emg_q23_o3', 'emg_q23_o4'],
      explanationKey: 'emg_q23_exp',
      readoutTag: 'Motor NCS • Max Response + 20–25% Intensity',
    ),
    ClinicalQuestion(
      id: 'emg_q24',
      module: GameModuleId.emgNcs,
      visual: WaveformVisualType.ncsFwaveProlonged,
      promptKey: 'emg_q24_prompt',
      hintKey: 'emg_q24_hint',
      optionKeys: ['emg_q24_o1', 'emg_q24_o2', 'emg_q24_o3', 'emg_q24_o4'],
      explanationKey: 'emg_q24_exp',
      readoutTag: 'Identical Constant Late Wave Between M & F',
    ),
  ];

  static const List<ClinicalQuestion> psgQuestions = [
    ClinicalQuestion(
      id: 'psg_q1',
      module: GameModuleId.psgSafety,
      visual: WaveformVisualType.psgRemStage,
      promptKey: 'psg_q1_prompt',
      hintKey: 'psg_q1_hint',
      optionKeys: ['psg_q1_o1', 'psg_q1_o2', 'psg_q1_o3', 'psg_q1_o4'],
      explanationKey: 'psg_q1_exp',
      readoutTag: 'PSG 30s • REMs + Chin Atonia',
    ),
    ClinicalQuestion(
      id: 'psg_q2',
      module: GameModuleId.psgSafety,
      visual: WaveformVisualType.psgObstructiveApnea,
      promptKey: 'psg_q2_prompt',
      hintKey: 'psg_q2_hint',
      optionKeys: ['psg_q2_o1', 'psg_q2_o2', 'psg_q2_o3', 'psg_q2_o4'],
      explanationKey: 'psg_q2_exp',
      readoutTag: 'Airflow -95% (18s) • Effort (+)',
    ),
    ClinicalQuestion(
      id: 'psg_q3',
      module: GameModuleId.psgSafety,
      visual: WaveformVisualType.psgCentralApnea,
      promptKey: 'psg_q3_prompt',
      hintKey: 'psg_q3_hint',
      optionKeys: ['psg_q3_o1', 'psg_q3_o2', 'psg_q3_o3', 'psg_q3_o4'],
      explanationKey: 'psg_q3_exp',
      readoutTag: 'Airflow -100% (16s) • Effort (0)',
    ),
    ClinicalQuestion(
      id: 'psg_q4',
      module: GameModuleId.psgSafety,
      visual: WaveformVisualType.eegPhaseReversalF3,
      promptKey: 'psg_q4_prompt',
      hintKey: 'psg_q4_hint',
      optionKeys: ['psg_q4_o1', 'psg_q4_o2', 'psg_q4_o3', 'psg_q4_o4'],
      explanationKey: 'psg_q4_exp',
      readoutTag: 'Fp1-F3 (↓) • F3-C3 (↑)',
    ),
    ClinicalQuestion(
      id: 'psg_q5',
      module: GameModuleId.psgSafety,
      visual: WaveformVisualType.eegHffFilterDistortion,
      promptKey: 'psg_q5_prompt',
      hintKey: 'psg_q5_hint',
      optionKeys: ['psg_q5_o1', 'psg_q5_o2', 'psg_q5_o3', 'psg_q5_o4'],
      explanationKey: 'psg_q5_exp',
      readoutTag: 'LFF 1 Hz • HFF 15 Hz (WARNING)',
    ),
    ClinicalQuestion(
      id: 'psg_q6',
      module: GameModuleId.psgSafety,
      visual: WaveformVisualType.safetyGroundLoop,
      promptKey: 'psg_q6_prompt',
      hintKey: 'psg_q6_hint',
      optionKeys: ['psg_q6_o1', 'psg_q6_o2', 'psg_q6_o3', 'psg_q6_o4'],
      explanationKey: 'psg_q6_exp',
      readoutTag: 'ICU Safety • Microshock <100 µA',
    ),
    ClinicalQuestion(
      id: 'psg_q7',
      module: GameModuleId.psgSafety,
      visual: WaveformVisualType.psgN3SlowWave,
      promptKey: 'psg_q7_prompt',
      hintKey: 'psg_q7_hint',
      optionKeys: ['psg_q7_o1', 'psg_q7_o2', 'psg_q7_o3', 'psg_q7_o4'],
      explanationKey: 'psg_q7_exp',
      readoutTag: 'Delta 40% Epoch • >75 µV',
    ),
    ClinicalQuestion(
      id: 'psg_q8',
      module: GameModuleId.psgSafety,
      visual: WaveformVisualType.eegHighImpedanceO1,
      promptKey: 'psg_q8_prompt',
      hintKey: 'psg_q8_hint',
      optionKeys: ['psg_q8_o1', 'psg_q8_o2', 'psg_q8_o3', 'psg_q8_o4'],
      explanationKey: 'psg_q8_exp',
      readoutTag: 'O1: 18 kΩ • Target: <5 kΩ',
    ),
    ClinicalQuestion(
      id: 'psg_q9',
      module: GameModuleId.psgSafety,
      visual: WaveformVisualType.psgPlms,
      promptKey: 'psg_q9_prompt',
      hintKey: 'psg_q9_hint',
      optionKeys: ['psg_q9_o1', 'psg_q9_o2', 'psg_q9_o3', 'psg_q9_o4'],
      explanationKey: 'psg_q9_exp',
      readoutTag: 'LAT/RAT EMG • Every 24s • N2',
    ),
    ClinicalQuestion(
      id: 'psg_q10',
      module: GameModuleId.psgSafety,
      visual: WaveformVisualType.psgCheyneStokes,
      promptKey: 'psg_q10_prompt',
      hintKey: 'psg_q10_hint',
      optionKeys: ['psg_q10_o1', 'psg_q10_o2', 'psg_q10_o3', 'psg_q10_o4'],
      explanationKey: 'psg_q10_exp',
      readoutTag: '55s Crescendo-Decrescendo • CSA',
    ),
    ClinicalQuestion(
      id: 'psg_q11',
      module: GameModuleId.psgSafety,
      visual: WaveformVisualType.eegPhotoparoxysmal,
      promptKey: 'psg_q11_prompt',
      hintKey: 'psg_q11_hint',
      optionKeys: ['psg_q11_o1', 'psg_q11_o2', 'psg_q11_o3', 'psg_q11_o4'],
      explanationKey: 'psg_q11_exp',
      readoutTag: 'IPS 15 Hz • Generalized PPR!',
    ),
    ClinicalQuestion(
      id: 'psg_q12',
      module: GameModuleId.psgSafety,
      visual: WaveformVisualType.eegHyperventilationSlowing,
      promptKey: 'psg_q12_prompt',
      hintKey: 'psg_q12_hint',
      optionKeys: ['psg_q12_o1', 'psg_q12_o2', 'psg_q12_o3', 'psg_q12_o4'],
      explanationKey: 'psg_q12_exp',
      readoutTag: 'Activation Safety • HV 3 min',
    ),
    ClinicalQuestion(
      id: 'psg_q13',
      module: GameModuleId.psgSafety,
      visual: WaveformVisualType.psgRbdNoAtonia,
      promptKey: 'psg_q13_prompt',
      hintKey: 'psg_q13_hint',
      optionKeys: ['psg_q13_o1', 'psg_q13_o2', 'psg_q13_o3', 'psg_q13_o4'],
      explanationKey: 'psg_q13_exp',
      readoutTag: 'REM Epoch • REMs (+) • Chin EMG HIGH!',
    ),
    ClinicalQuestion(
      id: 'psg_q14',
      module: GameModuleId.psgSafety,
      visual: WaveformVisualType.eegBrainDeathEci,
      promptKey: 'psg_q14_prompt',
      hintKey: 'psg_q14_hint',
      optionKeys: ['psg_q14_o1', 'psg_q14_o2', 'psg_q14_o3', 'psg_q14_o4'],
      explanationKey: 'psg_q14_exp',
      readoutTag: 'ECI Protocol • 2 µV/mm • ≥10 cm • 30m',
    ),
    ClinicalQuestion(
      id: 'psg_q15',
      module: GameModuleId.psgSafety,
      visual: WaveformVisualType.psgObstructiveApnea,
      promptKey: 'psg_q15_prompt',
      hintKey: 'psg_q15_hint',
      optionKeys: ['psg_q15_o1', 'psg_q15_o2', 'psg_q15_o3', 'psg_q15_o4'],
      explanationKey: 'psg_q15_exp',
      readoutTag: 'AASM • ≥30% Flow Drop ≥10 s • ≥3% SpO2/Arousal',
    ),
    ClinicalQuestion(
      id: 'psg_q16',
      module: GameModuleId.psgSafety,
      visual: WaveformVisualType.psgObstructiveApnea,
      promptKey: 'psg_q16_prompt',
      hintKey: 'psg_q16_hint',
      optionKeys: ['psg_q16_o1', 'psg_q16_o2', 'psg_q16_o3', 'psg_q16_o4'],
      explanationKey: 'psg_q16_exp',
      readoutTag: 'Adult PSG Report • AHI = 34 events/hr',
    ),
    ClinicalQuestion(
      id: 'psg_q17',
      module: GameModuleId.psgSafety,
      visual: WaveformVisualType.psgRemStage,
      promptKey: 'psg_q17_prompt',
      hintKey: 'psg_q17_hint',
      optionKeys: ['psg_q17_o1', 'psg_q17_o2', 'psg_q17_o3', 'psg_q17_o4'],
      explanationKey: 'psg_q17_exp',
      readoutTag: 'AASM Arousal • ≥3 s Frequency Shift After ≥10 s',
    ),
    ClinicalQuestion(
      id: 'psg_q18',
      module: GameModuleId.psgSafety,
      visual: WaveformVisualType.eegTheta,
      promptKey: 'psg_q18_prompt',
      hintKey: 'psg_q18_hint',
      optionKeys: ['psg_q18_o1', 'psg_q18_o2', 'psg_q18_o3', 'psg_q18_o4'],
      explanationKey: 'psg_q18_exp',
      readoutTag: 'EOG Slow Rolling + Vertex Sharp Waves (Cz)',
    ),
    ClinicalQuestion(
      id: 'psg_q19',
      module: GameModuleId.psgSafety,
      visual: WaveformVisualType.psgCentralApnea,
      promptKey: 'psg_q19_prompt',
      hintKey: 'psg_q19_hint',
      optionKeys: ['psg_q19_o1', 'psg_q19_o2', 'psg_q19_o3', 'psg_q19_o4'],
      explanationKey: 'psg_q19_exp',
      readoutTag: '18 s Apnea • Initial Zero Effort → Resumed Effort',
    ),
    ClinicalQuestion(
      id: 'psg_q20',
      module: GameModuleId.psgSafety,
      visual: WaveformVisualType.psgObstructiveApnea,
      promptKey: 'psg_q20_prompt',
      hintKey: 'psg_q20_hint',
      optionKeys: ['psg_q20_o1', 'psg_q20_o2', 'psg_q20_o3', 'psg_q20_o4'],
      explanationKey: 'psg_q20_exp',
      readoutTag: 'CPAP Titration • Persistent Obstructive Events',
    ),
    ClinicalQuestion(
      id: 'psg_q21',
      module: GameModuleId.psgSafety,
      visual: WaveformVisualType.eegElectrodePop,
      promptKey: 'psg_q21_prompt',
      hintKey: 'psg_q21_hint',
      optionKeys: ['psg_q21_o1', 'psg_q21_o2', 'psg_q21_o3', 'psg_q21_o4'],
      explanationKey: 'psg_q21_exp',
      readoutTag: 'F3–C3 Flatline • Excess Gel • Z < 100 Ω',
    ),
    ClinicalQuestion(
      id: 'psg_q22',
      module: GameModuleId.psgSafety,
      visual: WaveformVisualType.eegHffFilterDistortion,
      promptKey: 'psg_q22_prompt',
      hintKey: 'psg_q22_hint',
      optionKeys: ['psg_q22_o1', 'psg_q22_o2', 'psg_q22_o3', 'psg_q22_o4'],
      explanationKey: 'psg_q22_exp',
      readoutTag: 'LFF Raised 0.3 Hz → 5 Hz • Slow Wave Loss',
    ),
    ClinicalQuestion(
      id: 'psg_q23',
      module: GameModuleId.psgSafety,
      visual: WaveformVisualType.safetyGroundLoop,
      promptKey: 'psg_q23_prompt',
      hintKey: 'psg_q23_hint',
      optionKeys: ['psg_q23_o1', 'psg_q23_o2', 'psg_q23_o3', 'psg_q23_o4'],
      explanationKey: 'psg_q23_exp',
      readoutTag: 'ICU Microshock Limit • Central Line Patient',
    ),
    ClinicalQuestion(
      id: 'psg_q24',
      module: GameModuleId.psgSafety,
      visual: WaveformVisualType.eegMains60Hz,
      promptKey: 'psg_q24_prompt',
      hintKey: 'psg_q24_hint',
      optionKeys: ['psg_q24_o1', 'psg_q24_o2', 'psg_q24_o3', 'psg_q24_o4'],
      explanationKey: 'psg_q24_exp',
      readoutTag: 'ACNS Policy • 50/60 Hz Mains Interference',
    ),
  ];

  /// 16 Specialized Electroneurophysiology cases:
  /// Evoked Potentials (BAEP/VEP/ERG/SSEP), IONM (TcMEP/tEMG/Sulcus/CN VII),
  /// Cranial Reflexes (Blink R1/R2), Autonomic (SSR/RRIV), VNG Caloric (COWS),
  /// Single-Fiber EMG (Jitter), TMS (CMCT), Neonatal EEG & MSLT Narcolepsy.
  static const List<ClinicalQuestion> epIonmQuestions = [
    ClinicalQuestion(
      id: 'ep_q1',
      module: GameModuleId.epIonm,
      visual: WaveformVisualType.epBaepRetrocochlear,
      promptKey: 'ep_q1_prompt',
      hintKey: 'ep_q1_hint',
      optionKeys: ['ep_q1_o1', 'ep_q1_o2', 'ep_q1_o3', 'ep_q1_o4'],
      explanationKey: 'ep_q1_exp',
      readoutTag: 'BAEP • Wave I 1.6ms • I–III IPL 3.1ms (↑)',
    ),
    ClinicalQuestion(
      id: 'ep_q2',
      module: GameModuleId.epIonm,
      visual: WaveformVisualType.epBaepClickPolarity,
      promptKey: 'ep_q2_prompt',
      hintKey: 'ep_q2_hint',
      optionKeys: ['ep_q2_o1', 'ep_q2_o2', 'ep_q2_o3', 'ep_q2_o4'],
      explanationKey: 'ep_q2_exp',
      readoutTag: 'BAEP Polarity • Rarefaction vs Condensation',
    ),
    ClinicalQuestion(
      id: 'ep_q3',
      module: GameModuleId.epIonm,
      visual: WaveformVisualType.epFlashErg,
      promptKey: 'ep_q3_prompt',
      hintKey: 'ep_q3_hint',
      optionKeys: ['ep_q3_o1', 'ep_q3_o2', 'ep_q3_o3', 'ep_q3_o4'],
      explanationKey: 'ep_q3_exp',
      readoutTag: 'Flash ERG • a-wave (-) • b-wave (+)',
    ),
    ClinicalQuestion(
      id: 'ep_q4',
      module: GameModuleId.epIonm,
      visual: WaveformVisualType.epSsepAveragingSnr,
      promptKey: 'ep_q4_prompt',
      hintKey: 'ep_q4_hint',
      optionKeys: ['ep_q4_o1', 'ep_q4_o2', 'ep_q4_o3', 'ep_q4_o4'],
      explanationKey: 'ep_q4_exp',
      readoutTag: 'Signal Averaging • N=500 → N=2000 (√N)',
    ),
    ClinicalQuestion(
      id: 'ep_q5',
      module: GameModuleId.epIonm,
      visual: WaveformVisualType.ionmTcMepTiva,
      promptKey: 'ep_q5_prompt',
      hintKey: 'ep_q5_hint',
      optionKeys: ['ep_q5_o1', 'ep_q5_o2', 'ep_q5_o3', 'ep_q5_o4'],
      explanationKey: 'ep_q5_exp',
      readoutTag: 'IONM TcMEP • C3-C4 Train • Bite Block',
    ),
    ClinicalQuestion(
      id: 'ep_q6',
      module: GameModuleId.epIonm,
      visual: WaveformVisualType.ionmPedicleTemg,
      promptKey: 'ep_q6_prompt',
      hintKey: 'ep_q6_hint',
      optionKeys: ['ep_q6_o1', 'ep_q6_o2', 'ep_q6_o3', 'ep_q6_o4'],
      explanationKey: 'ep_q6_exp',
      readoutTag: 'L4 Pedicle tEMG • CMAP @ 5.0 mA!',
    ),
    ClinicalQuestion(
      id: 'ep_q7',
      module: GameModuleId.epIonm,
      visual: WaveformVisualType.ionmCentralSulcusPr,
      promptKey: 'ep_q7_prompt',
      hintKey: 'ep_q7_hint',
      optionKeys: ['ep_q7_o1', 'ep_q7_o2', 'ep_q7_o3', 'ep_q7_o4'],
      explanationKey: 'ep_q7_exp',
      readoutTag: 'Strip Grid • N20 (↑) / P20 (↓) Flip',
    ),
    ClinicalQuestion(
      id: 'ep_q8',
      module: GameModuleId.epIonm,
      visual: WaveformVisualType.ionmCn7ATrain,
      promptKey: 'ep_q8_prompt',
      hintKey: 'ep_q8_hint',
      optionKeys: ['ep_q8_o1', 'ep_q8_o2', 'ep_q8_o3', 'ep_q8_o4'],
      explanationKey: 'ep_q8_exp',
      readoutTag: 'CPA IONM • CN VII Orbicularis • A-Train',
    ),
    ClinicalQuestion(
      id: 'ep_q9',
      module: GameModuleId.epIonm,
      visual: WaveformVisualType.reflexBlinkR1R2,
      promptKey: 'ep_q9_prompt',
      hintKey: 'ep_q9_hint',
      optionKeys: ['ep_q9_o1', 'ep_q9_o2', 'ep_q9_o3', 'ep_q9_o4'],
      explanationKey: 'ep_q9_exp',
      readoutTag: 'Blink Reflex • Left V1 Stim • R1/R2',
    ),
    ClinicalQuestion(
      id: 'ep_q10',
      module: GameModuleId.epIonm,
      visual: WaveformVisualType.autoSsrSudomotor,
      promptKey: 'ep_q10_prompt',
      hintKey: 'ep_q10_hint',
      optionKeys: ['ep_q10_o1', 'ep_q10_o2', 'ep_q10_o3', 'ep_q10_o4'],
      explanationKey: 'ep_q10_exp',
      readoutTag: 'Autonomic SSR • Palm/Sole • Lat ~1.4s',
    ),
    ClinicalQuestion(
      id: 'ep_q11',
      module: GameModuleId.epIonm,
      visual: WaveformVisualType.autoRrivVagal,
      promptKey: 'ep_q11_prompt',
      hintKey: 'ep_q11_hint',
      optionKeys: ['ep_q11_o1', 'ep_q11_o2', 'ep_q11_o3', 'ep_q11_o4'],
      explanationKey: 'ep_q11_exp',
      readoutTag: 'RRIV Deep Breathing • 6 breaths/min',
    ),
    ClinicalQuestion(
      id: 'ep_q12',
      module: GameModuleId.epIonm,
      visual: WaveformVisualType.vngCaloricCows,
      promptKey: 'ep_q12_prompt',
      hintKey: 'ep_q12_hint',
      optionKeys: ['ep_q12_o1', 'ep_q12_o2', 'ep_q12_o3', 'ep_q12_o4'],
      explanationKey: 'ep_q12_exp',
      readoutTag: 'VNG Caloric • 30°C Right • COWS Rule',
    ),
    ClinicalQuestion(
      id: 'ep_q13',
      module: GameModuleId.epIonm,
      visual: WaveformVisualType.emgSingleFiberJitter,
      promptKey: 'ep_q13_prompt',
      hintKey: 'ep_q13_hint',
      optionKeys: ['ep_q13_o1', 'ep_q13_o2', 'ep_q13_o3', 'ep_q13_o4'],
      explanationKey: 'ep_q13_exp',
      readoutTag: 'SFEMG • MCD Jitter 92 µs • Blocking (+)',
    ),
    ClinicalQuestion(
      id: 'ep_q14',
      module: GameModuleId.epIonm,
      visual: WaveformVisualType.tmsCmctMotor,
      promptKey: 'ep_q14_prompt',
      hintKey: 'ep_q14_hint',
      optionKeys: ['ep_q14_o1', 'ep_q14_o2', 'ep_q14_o3', 'ep_q14_o4'],
      explanationKey: 'ep_q14_exp',
      readoutTag: 'TMS MEP • Cortical 28ms − Spinal 14ms',
    ),
    ClinicalQuestion(
      id: 'ep_q15',
      module: GameModuleId.epIonm,
      visual: WaveformVisualType.eegNeonatalTraceAlternant,
      promptKey: 'ep_q15_prompt',
      hintKey: 'ep_q15_hint',
      optionKeys: ['ep_q15_o1', 'ep_q15_o2', 'ep_q15_o3', 'ep_q15_o4'],
      explanationKey: 'ep_q15_exp',
      readoutTag: 'Neonatal 40wk CA • Quiet Sleep • TA',
    ),
    ClinicalQuestion(
      id: 'ep_q16',
      module: GameModuleId.epIonm,
      visual: WaveformVisualType.psgMsltSoremp,
      promptKey: 'ep_q16_prompt',
      hintKey: 'ep_q16_hint',
      optionKeys: ['ep_q16_o1', 'ep_q16_o2', 'ep_q16_o3', 'ep_q16_o4'],
      explanationKey: 'ep_q16_exp',
      readoutTag: 'MSLT 5 Naps • MSL 4.2 min • 3 SOREMPs',
    ),
    ClinicalQuestion(
      id: 'ep_q17',
      module: GameModuleId.epIonm,
      visual: WaveformVisualType.epBaepWaves,
      promptKey: 'ep_q17_prompt',
      hintKey: 'ep_q17_hint',
      optionKeys: ['ep_q17_o1', 'ep_q17_o2', 'ep_q17_o3', 'ep_q17_o4'],
      explanationKey: 'ep_q17_exp',
      readoutTag: 'BAEP • E-C-O-L-I • Wave III Generator',
    ),
    ClinicalQuestion(
      id: 'ep_q18',
      module: GameModuleId.epIonm,
      visual: WaveformVisualType.epBaepWaves,
      promptKey: 'ep_q18_prompt',
      hintKey: 'ep_q18_hint',
      optionKeys: ['ep_q18_o1', 'ep_q18_o2', 'ep_q18_o3', 'ep_q18_o4'],
      explanationKey: 'ep_q18_exp',
      readoutTag: 'BAEP • Most Robust Peak • Wave V',
    ),
    ClinicalQuestion(
      id: 'ep_q19',
      module: GameModuleId.epIonm,
      visual: WaveformVisualType.epSsepN20,
      promptKey: 'ep_q19_prompt',
      hintKey: 'ep_q19_hint',
      optionKeys: ['ep_q19_o1', 'ep_q19_o2', 'ep_q19_o3', 'ep_q19_o4'],
      explanationKey: 'ep_q19_exp',
      readoutTag: 'Tibial SSEP • P37/P40 • Paradoxical Lateralization',
    ),
    ClinicalQuestion(
      id: 'ep_q20',
      module: GameModuleId.epIonm,
      visual: WaveformVisualType.epSsepN20,
      promptKey: 'ep_q20_prompt',
      hintKey: 'ep_q20_hint',
      optionKeys: ['ep_q20_o1', 'ep_q20_o2', 'ep_q20_o3', 'ep_q20_o4'],
      explanationKey: 'ep_q20_exp',
      readoutTag: 'Median SSEP • N9 (Erb) → N13 → N20',
    ),
    ClinicalQuestion(
      id: 'ep_q21',
      module: GameModuleId.epIonm,
      visual: WaveformVisualType.ionmTcMepTiva,
      promptKey: 'ep_q21_prompt',
      hintKey: 'ep_q21_hint',
      optionKeys: ['ep_q21_o1', 'ep_q21_o2', 'ep_q21_o3', 'ep_q21_o4'],
      explanationKey: 'ep_q21_exp',
      readoutTag: 'OR IONM • Bilateral SSEP/MEP Drop • MAP 55',
    ),
    ClinicalQuestion(
      id: 'ep_q22',
      module: GameModuleId.epIonm,
      visual: WaveformVisualType.ionmTcMepTiva,
      promptKey: 'ep_q22_prompt',
      hintKey: 'ep_q22_hint',
      optionKeys: ['ep_q22_o1', 'ep_q22_o2', 'ep_q22_o3', 'ep_q22_o4'],
      explanationKey: 'ep_q22_exp',
      readoutTag: 'TcMEP Safety • Jaw Contraction Prevention',
    ),
    ClinicalQuestion(
      id: 'ep_q23',
      module: GameModuleId.epIonm,
      visual: WaveformVisualType.ionmPedicleTemg,
      promptKey: 'ep_q23_prompt',
      hintKey: 'ep_q23_hint',
      optionKeys: ['ep_q23_o1', 'ep_q23_o2', 'ep_q23_o3', 'ep_q23_o4'],
      explanationKey: 'ep_q23_exp',
      readoutTag: 'Neuromuscular Blockade • Train-of-Four 4/4',
    ),
    ClinicalQuestion(
      id: 'ep_q24',
      module: GameModuleId.epIonm,
      visual: WaveformVisualType.eegNeonatalTraceAlternant,
      promptKey: 'ep_q24_prompt',
      hintKey: 'ep_q24_hint',
      optionKeys: ['ep_q24_o1', 'ep_q24_o2', 'ep_q24_o3', 'ep_q24_o4'],
      explanationKey: 'ep_q24_exp',
      readoutTag: 'Preterm 32wk CA • 1 Hz Slow + 14 Hz Ripples',
    ),
    ClinicalQuestion(
      id: 'ep_q25',
      module: GameModuleId.epIonm,
      visual: WaveformVisualType.vngCaloricCows,
      promptKey: 'ep_q25_prompt',
      hintKey: 'ep_q25_hint',
      optionKeys: ['ep_q25_o1', 'ep_q25_o2', 'ep_q25_o3', 'ep_q25_o4'],
      explanationKey: 'ep_q25_exp',
      readoutTag: 'VNG Caloric • Left Ear Warm 44 °C • COWS',
    ),
    ClinicalQuestion(
      id: 'ep_q26',
      module: GameModuleId.epIonm,
      visual: WaveformVisualType.epVepP100Delayed,
      promptKey: 'ep_q26_prompt',
      hintKey: 'ep_q26_hint',
      optionKeys: ['ep_q26_o1', 'ep_q26_o2', 'ep_q26_o3', 'ep_q26_o4'],
      explanationKey: 'ep_q26_exp',
      readoutTag: 'Pattern VEP • Uncorrected Acuity • P100 Delay',
    ),
  ];

  /// 400 deterministic procedural clinical cases (100 per module).
  static List<ClinicalQuestion> get proceduralQuestions =>
      ClinicalQuestionGenerator.catalog;

  /// Full 501-question clinical bank (101 curated core + 400 procedural cases).
  static List<ClinicalQuestion> get allQuestions => [
        ...eegQuestions,
        ...emgQuestions,
        ...psgQuestions,
        ...epIonmQuestions,
        ...ClinicalQuestionGenerator.catalog,
      ];

  static List<ShuffledQuestion> buildShift(
    GameModuleId module, {
    int count = 8,
    Random? rng,
    bool includeDynamic = true,
  }) {
    final random = rng ?? Random();
    List<ClinicalQuestion> curated;
    switch (module) {
      case GameModuleId.eegLab:
      case GameModuleId.tenTwenty:
        curated = List<ClinicalQuestion>.from(eegQuestions);
      case GameModuleId.emgNcs:
        curated = List<ClinicalQuestion>.from(emgQuestions);
      case GameModuleId.psgSafety:
        curated = List<ClinicalQuestion>.from(psgQuestions);
      case GameModuleId.epIonm:
        curated = List<ClinicalQuestion>.from(epIonmQuestions);
      case GameModuleId.examShift:
      case GameModuleId.dailyChallenge:
        curated = [
          ...eegQuestions,
          ...emgQuestions,
          ...psgQuestions,
          ...epIonmQuestions,
        ];
    }

    final procPool = ClinicalQuestionGenerator.catalogForModule(module);
    curated.shuffle(random);
    procPool.shuffle(random);

    // Balanced clinical shift: ~50% curated core cases + ~50% procedural/dynamic
    // calculation & localization cases so shifts stay endlessly fresh.
    final curatedTarget = (count * 0.5).ceil().clamp(0, curated.length);
    final selected = <ClinicalQuestion>[
      ...curated.take(curatedTarget),
    ];

    final remaining = (count - selected.length).clamp(0, count);
    if (remaining > 0) {
      if (includeDynamic && module != GameModuleId.dailyChallenge) {
        final dynCount = (remaining / 2).ceil();
        selected.addAll(
          ClinicalQuestionGenerator.generateFreshBatch(
            module,
            count: dynCount,
            rng: random,
          ),
        );
        final stillLeft = count - selected.length;
        if (stillLeft > 0) {
          selected.addAll(procPool.take(stillLeft));
        }
      } else {
        selected.addAll(procPool.take(remaining));
      }
    }

    selected.shuffle(random);
    return selected.take(count).map((q) => _shuffleOptions(q, random)).toList();
  }

  /// Deterministic daily 5-case mixed shift seeded by calendar date (YYYYMMDD).
  static List<ShuffledQuestion> buildDailyShift([DateTime? date]) {
    final now = date ?? DateTime.now();
    final seed = now.year * 10000 + now.month * 100 + now.day;
    return buildShift(
      GameModuleId.dailyChallenge,
      count: 5,
      rng: Random(seed),
      includeDynamic: false,
    );
  }

  static List<ShuffledQuestion> buildQuestionsByIds(
    Iterable<String> ids, {
    Random? rng,
  }) {
    final random = rng ?? Random();
    final idSet = ids.toSet();
    final matched = allQuestions.where((q) => idSet.contains(q.id)).toList();
    matched.shuffle(random);
    return matched.map((q) => _shuffleOptions(q, random)).toList();
  }

  static List<ElectrodeNode> build1020Shift({int count = 10, Random? rng}) {
    final random = rng ?? Random();
    final pool = List<ElectrodeNode>.from(electrodes1020);
    pool.shuffle(random);
    return pool.take(count).toList();
  }

  static ShuffledQuestion _shuffleOptions(ClinicalQuestion q, Random random) {
    final indexed = List<int>.generate(q.optionKeys.length, (i) => i);
    indexed.shuffle(random);
    final shuffledKeys = indexed.map((i) => q.optionKeys[i]).toList();
    final newCorrect = indexed.indexOf(q.correctOptionIndex);
    return ShuffledQuestion(
      question: q,
      shuffledOptionKeys: shuffledKeys,
      correctShuffledIndex: newCorrect,
    );
  }
}
