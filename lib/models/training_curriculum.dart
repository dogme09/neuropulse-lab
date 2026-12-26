import 'package:material_ui/material_ui.dart';
import '../theme/app_theme.dart';
import 'clinical_models.dart';

/// Practice lab target launched directly after finishing a training lesson.
enum TrainingPracticeTarget {
  filterSandbox,
  tenTwentyLab,
  eegQuiz,
  montageLab,
  edfWorkstation,
  ncsLab,
  psgLab,
  ionmLab,
}

/// One structured, 3-step interactive lesson inside NeuroPulse ENP Training Academy:
///  Step 1: Core Clinical Concept + optional live animated Waveform Monitor
///  Step 2: Bedside / OR Technician Protocol + Clinical Pearl
///  Step 3: Stress-free Interactive Checkpoint Mini-Quiz (zero hearts lost!)
class TrainingLesson {
  final String id;
  final int number;
  final String titleKey;
  final String subtitleKey;
  final String categoryKey;
  final int minutes;
  final int xpReward;
  final int coinReward;
  final IconData icon;
  final Color accent;
  final WaveformVisualType? waveformVisual;
  final String? waveformReadout;

  // Step 1: Core Concept
  final String conceptTitleKey;
  final String conceptBodyKey;
  final List<String> keyFactKeys;

  // Step 2: Technician Protocol & Pearl
  final String protocolTitleKey;
  final List<String> protocolStepKeys;
  final String pearlKey;

  // Step 3: Interactive Checkpoint
  final String quizPromptKey;
  final List<String> quizOptionKeys;
  final int quizCorrectIndex;
  final String quizExplanationKey;

  // Practice Lab handoff
  final TrainingPracticeTarget practiceTarget;
  final String practiceBtnKey;

  const TrainingLesson({
    required this.id,
    required this.number,
    required this.titleKey,
    required this.subtitleKey,
    required this.categoryKey,
    required this.minutes,
    required this.xpReward,
    required this.coinReward,
    required this.icon,
    required this.accent,
    this.waveformVisual,
    this.waveformReadout,
    required this.conceptTitleKey,
    required this.conceptBodyKey,
    required this.keyFactKeys,
    required this.protocolTitleKey,
    required this.protocolStepKeys,
    required this.pearlKey,
    required this.quizPromptKey,
    required this.quizOptionKeys,
    required this.quizCorrectIndex,
    required this.quizExplanationKey,
    required this.practiceTarget,
    required this.practiceBtnKey,
  });
}

/// Complete 8-lesson Electroneurophysiology (ENP / ENF / MT-F) structured curriculum.
class TrainingCurriculum {
  static const List<TrainingLesson> lessons = [
    TrainingLesson(
      id: 'lesson_onboarding',
      number: 1,
      titleKey: 'edu_l1_title',
      subtitleKey: 'edu_l1_sub',
      categoryKey: 'edu_cat_basics',
      minutes: 2,
      xpReward: 60,
      coinReward: 25,
      icon: Icons.school_rounded,
      accent: AppColors.teal,
      waveformVisual: WaveformVisualType.eegAlpha,
      waveformReadout: '30 mm/s • 7 µV/mm • LFF 1 Hz • HFF 70 Hz',
      conceptTitleKey: 'edu_l1_c_t',
      conceptBodyKey: 'edu_l1_c_b',
      keyFactKeys: ['edu_l1_f1', 'edu_l1_f2', 'edu_l1_f3'],
      protocolTitleKey: 'edu_l1_p_t',
      protocolStepKeys: ['edu_l1_p1', 'edu_l1_p2', 'edu_l1_p3'],
      pearlKey: 'edu_l1_pearl',
      quizPromptKey: 'edu_l1_q',
      quizOptionKeys: ['edu_l1_o0', 'edu_l1_o1', 'edu_l1_o2'],
      quizCorrectIndex: 1,
      quizExplanationKey: 'edu_l1_exp',
      practiceTarget: TrainingPracticeTarget.filterSandbox,
      practiceBtnKey: 'edu_l1_lab_btn',
    ),
    TrainingLesson(
      id: 'lesson_1020',
      number: 2,
      titleKey: 'edu_l2_title',
      subtitleKey: 'edu_l2_sub',
      categoryKey: 'edu_cat_1020',
      minutes: 3,
      xpReward: 60,
      coinReward: 25,
      icon: Icons.hub_outlined,
      accent: AppColors.cyan,
      conceptTitleKey: 'edu_l2_c_t',
      conceptBodyKey: 'edu_l2_c_b',
      keyFactKeys: ['edu_l2_f1', 'edu_l2_f2', 'edu_l2_f3'],
      protocolTitleKey: 'edu_l2_p_t',
      protocolStepKeys: ['edu_l2_p1', 'edu_l2_p2', 'edu_l2_p3'],
      pearlKey: 'edu_l2_pearl',
      quizPromptKey: 'edu_l2_q',
      quizOptionKeys: ['edu_l2_o0', 'edu_l2_o1', 'edu_l2_o2'],
      quizCorrectIndex: 0,
      quizExplanationKey: 'edu_l2_exp',
      practiceTarget: TrainingPracticeTarget.tenTwentyLab,
      practiceBtnKey: 'edu_l2_lab_btn',
    ),
    TrainingLesson(
      id: 'lesson_eeg_rhythms',
      number: 3,
      titleKey: 'edu_l3_title',
      subtitleKey: 'edu_l3_sub',
      categoryKey: 'edu_cat_eeg',
      minutes: 3,
      xpReward: 60,
      coinReward: 25,
      icon: Icons.show_chart_rounded,
      accent: AppColors.phosphorGreen,
      waveformVisual: WaveformVisualType.eegSpikeWave3Hz,
      waveformReadout: 'EEG Bands • δ <4 • θ 4–7 • α 8–13 • β >13 Hz',
      conceptTitleKey: 'edu_l3_c_t',
      conceptBodyKey: 'edu_l3_c_b',
      keyFactKeys: ['edu_l3_f1', 'edu_l3_f2', 'edu_l3_f3'],
      protocolTitleKey: 'edu_l3_p_t',
      protocolStepKeys: ['edu_l3_p1', 'edu_l3_p2', 'edu_l3_p3'],
      pearlKey: 'edu_l3_pearl',
      quizPromptKey: 'edu_l3_q',
      quizOptionKeys: ['edu_l3_o0', 'edu_l3_o1', 'edu_l3_o2'],
      quizCorrectIndex: 2,
      quizExplanationKey: 'edu_l3_exp',
      practiceTarget: TrainingPracticeTarget.eegQuiz,
      practiceBtnKey: 'edu_l3_lab_btn',
    ),
    TrainingLesson(
      id: 'lesson_filters_montage',
      number: 4,
      titleKey: 'edu_l4_title',
      subtitleKey: 'edu_l4_sub',
      categoryKey: 'edu_cat_montage',
      minutes: 3,
      xpReward: 60,
      coinReward: 25,
      icon: Icons.tune_rounded,
      accent: AppColors.teal,
      waveformVisual: WaveformVisualType.eegMains60Hz,
      waveformReadout: 'ACNS Polarity • Output = G1 − G2 (Negative = Up)',
      conceptTitleKey: 'edu_l4_c_t',
      conceptBodyKey: 'edu_l4_c_b',
      keyFactKeys: ['edu_l4_f1', 'edu_l4_f2', 'edu_l4_f3'],
      protocolTitleKey: 'edu_l4_p_t',
      protocolStepKeys: ['edu_l4_p1', 'edu_l4_p2', 'edu_l4_p3'],
      pearlKey: 'edu_l4_pearl',
      quizPromptKey: 'edu_l4_q',
      quizOptionKeys: ['edu_l4_o0', 'edu_l4_o1', 'edu_l4_o2'],
      quizCorrectIndex: 0,
      quizExplanationKey: 'edu_l4_exp',
      practiceTarget: TrainingPracticeTarget.montageLab,
      practiceBtnKey: 'edu_l4_lab_btn',
    ),
    TrainingLesson(
      id: 'lesson_edf_artifacts',
      number: 5,
      titleKey: 'edu_l5_title',
      subtitleKey: 'edu_l5_sub',
      categoryKey: 'edu_cat_edf',
      minutes: 3,
      xpReward: 60,
      coinReward: 25,
      icon: Icons.analytics_outlined,
      accent: AppColors.amber,
      waveformVisual: WaveformVisualType.eegEyeBlink,
      waveformReadout: 'EDF+ Review • Eye Blink (Fp1/Fp2) vs True Spike',
      conceptTitleKey: 'edu_l5_c_t',
      conceptBodyKey: 'edu_l5_c_b',
      keyFactKeys: ['edu_l5_f1', 'edu_l5_f2', 'edu_l5_f3'],
      protocolTitleKey: 'edu_l5_p_t',
      protocolStepKeys: ['edu_l5_p1', 'edu_l5_p2', 'edu_l5_p3'],
      pearlKey: 'edu_l5_pearl',
      quizPromptKey: 'edu_l5_q',
      quizOptionKeys: ['edu_l5_o0', 'edu_l5_o1', 'edu_l5_o2'],
      quizCorrectIndex: 1,
      quizExplanationKey: 'edu_l5_exp',
      practiceTarget: TrainingPracticeTarget.edfWorkstation,
      practiceBtnKey: 'edu_l5_lab_btn',
    ),
    TrainingLesson(
      id: 'lesson_emg_ncs',
      number: 6,
      titleKey: 'edu_l6_title',
      subtitleKey: 'edu_l6_sub',
      categoryKey: 'edu_cat_ncs',
      minutes: 3,
      xpReward: 60,
      coinReward: 25,
      icon: Icons.bolt_rounded,
      accent: AppColors.cyan,
      waveformVisual: WaveformVisualType.ncsMedianNormalCalc,
      waveformReadout: 'NCV = Δd (mm) / Δt (ms) • Upper Limb ≥50 m/s',
      conceptTitleKey: 'edu_l6_c_t',
      conceptBodyKey: 'edu_l6_c_b',
      keyFactKeys: ['edu_l6_f1', 'edu_l6_f2', 'edu_l6_f3'],
      protocolTitleKey: 'edu_l6_p_t',
      protocolStepKeys: ['edu_l6_p1', 'edu_l6_p2', 'edu_l6_p3'],
      pearlKey: 'edu_l6_pearl',
      quizPromptKey: 'edu_l6_q',
      quizOptionKeys: ['edu_l6_o0', 'edu_l6_o1', 'edu_l6_o2'],
      quizCorrectIndex: 2,
      quizExplanationKey: 'edu_l6_exp',
      practiceTarget: TrainingPracticeTarget.ncsLab,
      practiceBtnKey: 'edu_l6_lab_btn',
    ),
    TrainingLesson(
      id: 'lesson_psg_sleep',
      number: 7,
      titleKey: 'edu_l7_title',
      subtitleKey: 'edu_l7_sub',
      categoryKey: 'edu_cat_psg',
      minutes: 3,
      xpReward: 60,
      coinReward: 25,
      icon: Icons.bedtime_outlined,
      accent: AppColors.amber,
      waveformVisual: WaveformVisualType.eegSpindleKComplex,
      waveformReadout: 'AASM 30s Epoch • N2: 11–16 Hz Spindles & K-Complex',
      conceptTitleKey: 'edu_l7_c_t',
      conceptBodyKey: 'edu_l7_c_b',
      keyFactKeys: ['edu_l7_f1', 'edu_l7_f2', 'edu_l7_f3'],
      protocolTitleKey: 'edu_l7_p_t',
      protocolStepKeys: ['edu_l7_p1', 'edu_l7_p2', 'edu_l7_p3'],
      pearlKey: 'edu_l7_pearl',
      quizPromptKey: 'edu_l7_q',
      quizOptionKeys: ['edu_l7_o0', 'edu_l7_o1', 'edu_l7_o2'],
      quizCorrectIndex: 0,
      quizExplanationKey: 'edu_l7_exp',
      practiceTarget: TrainingPracticeTarget.psgLab,
      practiceBtnKey: 'edu_l7_lab_btn',
    ),
    TrainingLesson(
      id: 'lesson_ep_ionm_safety',
      number: 8,
      titleKey: 'edu_l8_title',
      subtitleKey: 'edu_l8_sub',
      categoryKey: 'edu_cat_ionm',
      minutes: 3,
      xpReward: 80,
      coinReward: 35,
      icon: Icons.monitor_heart_rounded,
      accent: AppColors.coral,
      waveformVisual: WaveformVisualType.epSsepN20,
      waveformReadout: 'IONM Alarm • ≥50% Amp Drop / ≥10% Latency Delay',
      conceptTitleKey: 'edu_l8_c_t',
      conceptBodyKey: 'edu_l8_c_b',
      keyFactKeys: ['edu_l8_f1', 'edu_l8_f2', 'edu_l8_f3'],
      protocolTitleKey: 'edu_l8_p_t',
      protocolStepKeys: ['edu_l8_p1', 'edu_l8_p2', 'edu_l8_p3'],
      pearlKey: 'edu_l8_pearl',
      quizPromptKey: 'edu_l8_q',
      quizOptionKeys: ['edu_l8_o0', 'edu_l8_o1', 'edu_l8_o2'],
      quizCorrectIndex: 1,
      quizExplanationKey: 'edu_l8_exp',
      practiceTarget: TrainingPracticeTarget.ionmLab,
      practiceBtnKey: 'edu_l8_lab_btn',
    ),
  ];

  static TrainingLesson? byId(String id) {
    for (final l in lessons) {
      if (l.id == id) return l;
    }
    return null;
  }
}
