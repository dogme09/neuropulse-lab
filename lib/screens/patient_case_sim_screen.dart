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
import '../widgets/neuro_waveform_canvas.dart';

class _CaseStage {
  final String promptKey;
  final List<String> optionKeys;
  final String feedbackKey;
  final WaveformVisualType? visual;
  final String? readoutTag;

  const _CaseStage({
    required this.promptKey,
    required this.optionKeys,
    required this.feedbackKey,
    this.visual,
    this.readoutTag,
  });
}

class _PatientCaseDef {
  final String id;
  final String titleKey;
  final String intakeKey;
  final String specialtyTag;
  final Color accent;
  final IconData icon;
  final List<_CaseStage> stages;

  const _PatientCaseDef({
    required this.id,
    required this.titleKey,
    required this.intakeKey,
    required this.specialtyTag,
    required this.accent,
    required this.icon,
    required this.stages,
  });
}

/// Full Code / Prognosis-inspired Multi-Stage Hospital Patient Workup Simulator.
/// Players guide 5 real patients through 3 linked stages (Intake/Order -> Live
/// Waveform Acquisition -> Final Clinical Verdict) while protecting Patient
/// Diagnostic Stability (100% HP) to earn 1-3 Stars, XP, and NP Coins.
class PatientCaseSimScreen extends StatelessWidget {
  final GameState gameState;

  const PatientCaseSimScreen({super.key, required this.gameState});

  static const List<_PatientCaseDef> _cases = [
    _PatientCaseDef(
      id: 'pcase_1',
      titleKey: 'pcase_1_t',
      intakeKey: 'pcase_1_intake',
      specialtyTag: 'PEDIATRIC EEG',
      accent: AppColors.phosphorGreen,
      icon: Icons.show_chart_rounded,
      stages: [
        _CaseStage(
          promptKey: 'pcase_1_s1_p',
          optionKeys: ['pcase_1_s1_o1', 'pcase_1_s1_o2', 'pcase_1_s1_o3'],
          feedbackKey: 'pcase_1_s1_f',
        ),
        _CaseStage(
          promptKey: 'pcase_1_s2_p',
          optionKeys: ['pcase_1_s2_o1', 'pcase_1_s2_o2', 'pcase_1_s2_o3'],
          feedbackKey: 'pcase_1_s2_f',
          visual: WaveformVisualType.eegSpikeWave3Hz,
          readoutTag: 'HV Minute 2 • 3 Hz Gen Spike-Wave',
        ),
        _CaseStage(
          promptKey: 'pcase_1_s3_p',
          optionKeys: ['pcase_1_s3_o1', 'pcase_1_s3_o2', 'pcase_1_s3_o3'],
          feedbackKey: 'pcase_1_s3_f',
          visual: WaveformVisualType.eegSpikeWave3Hz,
          readoutTag: '3 Hz Spike-Wave • Clinical Staring',
        ),
      ],
    ),
    _PatientCaseDef(
      id: 'pcase_2',
      titleKey: 'pcase_2_t',
      intakeKey: 'pcase_2_intake',
      specialtyTag: 'EMG / NCS',
      accent: AppColors.cyan,
      icon: Icons.bolt_rounded,
      stages: [
        _CaseStage(
          promptKey: 'pcase_2_s1_p',
          optionKeys: ['pcase_2_s1_o1', 'pcase_2_s1_o2', 'pcase_2_s1_o3'],
          feedbackKey: 'pcase_2_s1_f',
        ),
        _CaseStage(
          promptKey: 'pcase_2_s2_p',
          optionKeys: ['pcase_2_s2_o1', 'pcase_2_s2_o2', 'pcase_2_s2_o3'],
          feedbackKey: 'pcase_2_s2_f',
          visual: WaveformVisualType.ncsCarpalTunnel,
          readoutTag: 'Median DML 6.4 ms • Ulnar Normal',
        ),
        _CaseStage(
          promptKey: 'pcase_2_s3_p',
          optionKeys: ['pcase_2_s3_o1', 'pcase_2_s3_o2', 'pcase_2_s3_o3'],
          feedbackKey: 'pcase_2_s3_f',
          visual: WaveformVisualType.ncsCarpalTunnel,
          readoutTag: 'Hand Temp 33.2 °C • Median Compression',
        ),
      ],
    ),
    _PatientCaseDef(
      id: 'pcase_3',
      titleKey: 'pcase_3_t',
      intakeKey: 'pcase_3_intake',
      specialtyTag: 'SLEEP PSG',
      accent: AppColors.amber,
      icon: Icons.nights_stay_outlined,
      stages: [
        _CaseStage(
          promptKey: 'pcase_3_s1_p',
          optionKeys: ['pcase_3_s1_o1', 'pcase_3_s1_o2', 'pcase_3_s1_o3'],
          feedbackKey: 'pcase_3_s1_f',
        ),
        _CaseStage(
          promptKey: 'pcase_3_s2_p',
          optionKeys: ['pcase_3_s2_o1', 'pcase_3_s2_o2', 'pcase_3_s2_o3'],
          feedbackKey: 'pcase_3_s2_f',
          visual: WaveformVisualType.psgObstructiveApnea,
          readoutTag: 'Flow Flat 26s • Paradoxical Effort',
        ),
        _CaseStage(
          promptKey: 'pcase_3_s3_p',
          optionKeys: ['pcase_3_s3_o1', 'pcase_3_s3_o2', 'pcase_3_s3_o3'],
          feedbackKey: 'pcase_3_s3_f',
          visual: WaveformVisualType.psgObstructiveApnea,
          readoutTag: 'AHI 44/hr • SpO₂ Nadir 81%',
        ),
      ],
    ),
    _PatientCaseDef(
      id: 'pcase_4',
      titleKey: 'pcase_4_t',
      intakeKey: 'pcase_4_intake',
      specialtyTag: 'NMJ / SFEMG',
      accent: AppColors.coral,
      icon: Icons.science_outlined,
      stages: [
        _CaseStage(
          promptKey: 'pcase_4_s1_p',
          optionKeys: ['pcase_4_s1_o1', 'pcase_4_s1_o2', 'pcase_4_s1_o3'],
          feedbackKey: 'pcase_4_s1_f',
        ),
        _CaseStage(
          promptKey: 'pcase_4_s2_p',
          optionKeys: ['pcase_4_s2_o1', 'pcase_4_s2_o2', 'pcase_4_s2_o3'],
          feedbackKey: 'pcase_4_s2_f',
          visual: WaveformVisualType.ncsRnsDecrement,
          readoutTag: '3 Hz RNS • 24% U-Shaped Decrement',
        ),
        _CaseStage(
          promptKey: 'pcase_4_s3_p',
          optionKeys: ['pcase_4_s3_o1', 'pcase_4_s3_o2', 'pcase_4_s3_o3'],
          feedbackKey: 'pcase_4_s3_f',
          visual: WaveformVisualType.emgSingleFiberJitter,
          readoutTag: 'SFEMG Confirm • MCD 92 µs + Blocking',
        ),
      ],
    ),
    _PatientCaseDef(
      id: 'pcase_5',
      titleKey: 'pcase_5_t',
      intakeKey: 'pcase_5_intake',
      specialtyTag: 'EP / IONM',
      accent: AppColors.gold,
      icon: Icons.waves_rounded,
      stages: [
        _CaseStage(
          promptKey: 'pcase_5_s1_p',
          optionKeys: ['pcase_5_s1_o1', 'pcase_5_s1_o2', 'pcase_5_s1_o3'],
          feedbackKey: 'pcase_5_s1_f',
        ),
        _CaseStage(
          promptKey: 'pcase_5_s2_p',
          optionKeys: ['pcase_5_s2_o1', 'pcase_5_s2_o2', 'pcase_5_s2_o3'],
          feedbackKey: 'pcase_5_s2_f',
          visual: WaveformVisualType.epBaepRetrocochlear,
          readoutTag: 'Right BAEP • Wave I OK • I–III 3.1ms',
        ),
        _CaseStage(
          promptKey: 'pcase_5_s3_p',
          optionKeys: ['pcase_5_s3_o1', 'pcase_5_s3_o2', 'pcase_5_s3_o3'],
          feedbackKey: 'pcase_5_s3_f',
          visual: WaveformVisualType.ionmCn7ATrain,
          readoutTag: 'CPA Surgery Plan • BAEP + CN VII EMG',
        ),
      ],
    ),
    _PatientCaseDef(
      id: 'pcase_6',
      titleKey: 'pcase_6_t',
      intakeKey: 'pcase_6_intake',
      specialtyTag: 'ICU cEEG',
      accent: AppColors.coral,
      icon: Icons.monitor_heart_rounded,
      stages: [
        _CaseStage(
          promptKey: 'pcase_6_s1_p',
          optionKeys: ['pcase_6_s1_o1', 'pcase_6_s1_o2', 'pcase_6_s1_o3'],
          feedbackKey: 'pcase_6_s1_f',
        ),
        _CaseStage(
          promptKey: 'pcase_6_s2_p',
          optionKeys: ['pcase_6_s2_o1', 'pcase_6_s2_o2', 'pcase_6_s2_o3'],
          feedbackKey: 'pcase_6_s2_f',
          visual: WaveformVisualType.eegLpdPled,
          readoutTag: 'ICU cEEG • 1.5 Hz Right-Hemisphere LPDs',
        ),
        _CaseStage(
          promptKey: 'pcase_6_s3_p',
          optionKeys: ['pcase_6_s3_o1', 'pcase_6_s3_o2', 'pcase_6_s3_o3'],
          feedbackKey: 'pcase_6_s3_f',
          visual: WaveformVisualType.eegBurstSuppression,
          readoutTag: 'Post-Sedation Target • Burst-Suppression',
        ),
      ],
    ),
    _PatientCaseDef(
      id: 'pcase_7',
      titleKey: 'pcase_7_t',
      intakeKey: 'pcase_7_intake',
      specialtyTag: 'EMG / NCS',
      accent: AppColors.cyan,
      icon: Icons.bolt_rounded,
      stages: [
        _CaseStage(
          promptKey: 'pcase_7_s1_p',
          optionKeys: ['pcase_7_s1_o1', 'pcase_7_s1_o2', 'pcase_7_s1_o3'],
          feedbackKey: 'pcase_7_s1_f',
        ),
        _CaseStage(
          promptKey: 'pcase_7_s2_p',
          optionKeys: ['pcase_7_s2_o1', 'pcase_7_s2_o2', 'pcase_7_s2_o3'],
          feedbackKey: 'pcase_7_s2_f',
          visual: WaveformVisualType.ncsFwaveProlonged,
          readoutTag: 'Early AIDP • Absent/Prolonged F-Waves (64 ms)',
        ),
        _CaseStage(
          promptKey: 'pcase_7_s3_p',
          optionKeys: ['pcase_7_s3_o1', 'pcase_7_s3_o2', 'pcase_7_s3_o3'],
          feedbackKey: 'pcase_7_s3_f',
          visual: WaveformVisualType.ncsUlnarConductionBlock,
          readoutTag: 'Demyelinating Pattern • >50% CMAP Drop',
        ),
      ],
    ),
    _PatientCaseDef(
      id: 'pcase_8',
      titleKey: 'pcase_8_t',
      intakeKey: 'pcase_8_intake',
      specialtyTag: 'PSG / MSLT',
      accent: AppColors.amber,
      icon: Icons.bedtime_outlined,
      stages: [
        _CaseStage(
          promptKey: 'pcase_8_s1_p',
          optionKeys: ['pcase_8_s1_o1', 'pcase_8_s1_o2', 'pcase_8_s1_o3'],
          feedbackKey: 'pcase_8_s1_f',
        ),
        _CaseStage(
          promptKey: 'pcase_8_s2_p',
          optionKeys: ['pcase_8_s2_o1', 'pcase_8_s2_o2', 'pcase_8_s2_o3'],
          feedbackKey: 'pcase_8_s2_f',
          visual: WaveformVisualType.psgRemStage,
          readoutTag: 'MSLT • Mean SL 3.8 min • 3/5 SOREMPs',
        ),
        _CaseStage(
          promptKey: 'pcase_8_s3_p',
          optionKeys: ['pcase_8_s3_o1', 'pcase_8_s3_o2', 'pcase_8_s3_o3'],
          feedbackKey: 'pcase_8_s3_f',
          visual: WaveformVisualType.psgN3SlowWave,
          readoutTag: 'AASM MSLT Quality • ≥6h Prior PSG Verified',
        ),
      ],
    ),
    _PatientCaseDef(
      id: 'pcase_9',
      titleKey: 'pcase_9_t',
      intakeKey: 'pcase_9_intake',
      specialtyTag: 'IONM / OR',
      accent: AppColors.coral,
      icon: Icons.medical_services_rounded,
      stages: [
        _CaseStage(
          promptKey: 'pcase_9_s1_p',
          optionKeys: ['pcase_9_s1_o1', 'pcase_9_s1_o2', 'pcase_9_s1_o3'],
          feedbackKey: 'pcase_9_s1_f',
        ),
        _CaseStage(
          promptKey: 'pcase_9_s2_p',
          optionKeys: ['pcase_9_s2_o1', 'pcase_9_s2_o2', 'pcase_9_s2_o3'],
          feedbackKey: 'pcase_9_s2_f',
          visual: WaveformVisualType.epSsepN20,
          readoutTag: 'OR ALARM • Tibial P37 Amp -62% • Lat +14%',
        ),
        _CaseStage(
          promptKey: 'pcase_9_s3_p',
          optionKeys: ['pcase_9_s3_o1', 'pcase_9_s3_o2', 'pcase_9_s3_o3'],
          feedbackKey: 'pcase_9_s3_f',
          visual: WaveformVisualType.ionmTcMepTiva,
          readoutTag: 'Rod Release + MAP >85 mmHg • TcMEP Recovery',
        ),
      ],
    ),
    _PatientCaseDef(
      id: 'pcase_10',
      titleKey: 'pcase_10_t',
      intakeKey: 'pcase_10_intake',
      specialtyTag: 'VEP / EP',
      accent: AppColors.teal,
      icon: Icons.visibility_rounded,
      stages: [
        _CaseStage(
          promptKey: 'pcase_10_s1_p',
          optionKeys: ['pcase_10_s1_o1', 'pcase_10_s1_o2', 'pcase_10_s1_o3'],
          feedbackKey: 'pcase_10_s1_f',
        ),
        _CaseStage(
          promptKey: 'pcase_10_s2_p',
          optionKeys: ['pcase_10_s2_o1', 'pcase_10_s2_o2', 'pcase_10_s2_o3'],
          feedbackKey: 'pcase_10_s2_f',
          visual: WaveformVisualType.epVepP100Delayed,
          readoutTag: 'Monocular PR-VEP • OS P100 = 136 ms (OD 99 ms)',
        ),
        _CaseStage(
          promptKey: 'pcase_10_s3_p',
          optionKeys: ['pcase_10_s3_o1', 'pcase_10_s3_o2', 'pcase_10_s3_o3'],
          feedbackKey: 'pcase_10_s3_f',
          visual: WaveformVisualType.eegAlpha,
          readoutTag: 'Pre-Chiasmal Localization • Optometry Verified',
        ),
      ],
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: gameState,
      builder: (context, _) {
        final totalStars = gameState.totalCaseStars;
        final maxStars = gameState.maxTotalCaseStars;
        return Scaffold(
          bottomNavigationBar: const SafeArea(top: false, child: AdBannerSlot()),
          appBar: AppBar(
            title: Text(l10n.tr('casesim_title')),
          ),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
              children: [
                // Hospital Ward Stars & Badge Progress Banner
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF102A3A), Color(0xFF111C31)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                        color: AppColors.gold.withValues(alpha: 0.55)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.local_hospital_rounded,
                              color: AppColors.gold, size: 22),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              l10n.tr('casesim_banner_title'),
                              style: const TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 9, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppColors.gold.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.star_rounded,
                                    color: AppColors.gold, size: 15),
                                const SizedBox(width: 3),
                                Text(
                                  '$totalStars/$maxStars',
                                  style: const TextStyle(
                                    fontFamily: 'monospace',
                                    fontSize: 12,
                                    fontWeight: FontWeight.w900,
                                    color: AppColors.gold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        l10n.tr('casesim_banner_desc'),
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textSecondary,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: maxStars == 0 ? 0 : totalStars / maxStars,
                          minHeight: 7,
                          backgroundColor: AppColors.bg,
                          valueColor: const AlwaysStoppedAnimation<Color>(
                              AppColors.gold),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // 5 Hospital Patient Case Cards
                ..._cases.map((c) {
                  final stars = gameState.caseStarsFor(c.id);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Material(
                      color: AppColors.surface,
                      clipBehavior: Clip.antiAlias,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: BorderSide(
                          color: stars == 3
                              ? AppColors.gold.withValues(alpha: 0.6)
                              : c.accent.withValues(alpha: 0.4),
                        ),
                      ),
                      child: InkWell(
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => _PatientWorkupScreen(
                                gameState: gameState,
                                caseDef: c,
                              ),
                            ),
                          );
                        },
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            children: [
                              Container(
                                width: 46,
                                height: 46,
                                decoration: BoxDecoration(
                                  color: c.accent.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(13),
                                ),
                                child: Icon(c.icon, color: c.accent, size: 24),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Flexible(
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 6, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: c.accent
                                                  .withValues(alpha: 0.16),
                                              borderRadius:
                                                  BorderRadius.circular(5),
                                            ),
                                            child: Text(
                                              c.specialtyTag,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontFamily: 'monospace',
                                                fontSize: 9.5,
                                                fontWeight: FontWeight.w800,
                                                color: c.accent,
                                              ),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: List.generate(
                                            3,
                                            (i) => Icon(
                                              i < stars
                                                  ? Icons.star_rounded
                                                  : Icons.star_border_rounded,
                                              size: 16,
                                              color: i < stars
                                                  ? AppColors.gold
                                                  : AppColors.textMuted,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 5),
                                    Text(
                                      l10n.tr(c.titleKey),
                                      style: const TextStyle(
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      l10n.tr(c.intakeKey),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColors.textSecondary,
                                        height: 1.35,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 6),
                              const Icon(Icons.chevron_right_rounded,
                                  color: AppColors.textMuted),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _PatientWorkupScreen extends StatefulWidget {
  final GameState gameState;
  final _PatientCaseDef caseDef;

  const _PatientWorkupScreen({
    required this.gameState,
    required this.caseDef,
  });

  @override
  State<_PatientWorkupScreen> createState() => _PatientWorkupScreenState();
}

class _PatientWorkupScreenState extends State<_PatientWorkupScreen> {
  late final List<List<int>> _shuffledOrders;
  int _stageIdx = 0;
  int _stability = 100; // 100% -> 3 stars, 75% -> 2 stars, <=50% -> 1 star
  int? _selectedIdx;
  bool _stageAnswered = false;
  bool _completed = false;
  bool _doubledReward = false;
  int _earnedXp = 0;
  int _earnedCoins = 0;
  int _finalStars = 1;

  @override
  void initState() {
    super.initState();
    final rng = Random();
    _shuffledOrders = widget.caseDef.stages.map((st) {
      final order = List<int>.generate(st.optionKeys.length, (i) => i);
      order.shuffle(rng);
      return order;
    }).toList();
  }

  _CaseStage get _stage => widget.caseDef.stages[_stageIdx];
  List<int> get _order => _shuffledOrders[_stageIdx];
  int get _correctShuffledIdx => _order.indexOf(0);

  int get _starsEarned {
    if (_stability >= 100) return 3;
    if (_stability >= 75) return 2;
    return 1;
  }

  void _choose(int idx) {
    if (_stageAnswered) return;
    final isCorrect = idx == _correctShuffledIdx;

    if (isCorrect) {
      SoundService.instance.playCorrect();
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

    setState(() {
      _selectedIdx = idx;
      _stageAnswered = true;
      if (!isCorrect) {
        _stability = max(25, _stability - 25);
      }
    });
  }

  bool _advancing = false;
  bool _loadingAd = false;
  bool _stabilizerUsed = false;

  Future<void> _stabilizeWithAd() async {
    if (_advancing ||
        _completed ||
        _stabilizerUsed ||
        _loadingAd ||
        _stability >= 100) {
      return;
    }
    setState(() => _loadingAd = true);
    try {
      final earned = await AdService.instance.showRewardedAd(context);
      if (earned && mounted && !_advancing && !_completed) {
        SoundService.instance.playLifeline();
        setState(() {
          _stabilizerUsed = true;
          _stability = min(100, _stability + 40);
        });
      }
    } finally {
      if (mounted) {
        setState(() => _loadingAd = false);
      } else {
        _loadingAd = false;
      }
    }
  }

  Future<void> _advance() async {
    if (_advancing || _loadingAd || !_stageAnswered) return;
    if (_stageIdx + 1 < widget.caseDef.stages.length) {
      SoundService.instance.playClick();
      setState(() {
        _stageIdx++;
        _selectedIdx = null;
        _stageAnswered = false;
      });
      return;
    }

    _advancing = true;
    final stars = _starsEarned;
    _finalStars = stars;
    _earnedXp = stars * 45;
    _earnedCoins = stars * 15 + 10;
    await widget.gameState.recordPatientCaseResult(
      caseId: widget.caseDef.id,
      stars: stars,
      earnedXp: _earnedXp,
      earnedCoins: _earnedCoins,
    );
    if (mounted) {
      SoundService.instance.playVictory();
      setState(() => _completed = true);
    }
  }

  Future<void> _doubleRewardWithAd() async {
    if (_doubledReward || _loadingAd) return;
    setState(() => _loadingAd = true);
    try {
      final earned = await AdService.instance.showRewardedAd(context);
      if (earned && mounted) {
        await widget.gameState.addBonusXp(_earnedXp);
        await widget.gameState.addBonusCoins(GameState.adCoinChestReward);
        if (mounted) {
          SoundService.instance.playCoin();
          setState(() => _doubledReward = true);
        }
      }
    } finally {
      if (mounted) {
        setState(() => _loadingAd = false);
      } else {
        _loadingAd = false;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final stabilityColor = _stability >= 75
        ? AppColors.phosphorGreen
        : (_stability >= 50 ? AppColors.amber : AppColors.coral);

    if (_completed) {
      final stars = _finalStars;
      return Scaffold(
        bottomNavigationBar: const SafeArea(top: false, child: AdBannerSlot()),
        appBar: AppBar(title: Text(l10n.tr(widget.caseDef.titleKey))),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: AppColors.gold.withValues(alpha: 0.65)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(
                        3,
                        (i) => Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: Icon(
                            i < stars
                                ? Icons.star_rounded
                                : Icons.star_border_rounded,
                            size: 44,
                            color: i < stars
                                ? AppColors.gold
                                : AppColors.textMuted,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      l10n.tr('casesim_complete_title'),
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      l10n.tr('casesim_stability_result',
                          {'pct': '$_stability'}),
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: stabilityColor,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _RewardChip(
                          icon: Icons.bolt_rounded,
                          label: '+${_doubledReward ? _earnedXp * 2 : _earnedXp} XP',
                          color: AppColors.teal,
                        ),
                        const SizedBox(width: 10),
                        _RewardChip(
                          icon: Icons.monetization_on_rounded,
                          label:
                              '+${_doubledReward ? _earnedCoins + GameState.adCoinChestReward : _earnedCoins}',
                          color: AppColors.gold,
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    if (!_doubledReward) ...[
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: _loadingAd ? null : _doubleRewardWithAd,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.gold,
                            side: const BorderSide(color: AppColors.gold),
                          ),
                          icon: const Icon(Icons.play_circle_fill, size: 18),
                          label: Text(l10n.tr('casesim_double_ad_btn')),
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: Text(l10n.tr('casesim_back_ward')),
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

    final isHit = _selectedIdx == _correctShuffledIdx;

    return Scaffold(
      bottomNavigationBar: const SafeArea(top: false, child: AdBannerSlot()),
      appBar: AppBar(
        title: Text(l10n.tr(widget.caseDef.titleKey)),
        actions: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 14),
            child: Center(
              child: Text(
                '${l10n.tr('casesim_stage_short')} ${_stageIdx + 1}/3',
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontWeight: FontWeight.w800,
                  color: AppColors.gold,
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
            // Patient Chart + Diagnostic Stability HP Bar
            Container(
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: AppColors.surfaceElevated,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                    color: stabilityColor.withValues(alpha: 0.5)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(widget.caseDef.icon,
                          color: widget.caseDef.accent, size: 18),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          l10n.tr('casesim_stability_label'),
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                      Text(
                        '$_stability%',
                        style: TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                          color: stabilityColor,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: _stability / 100.0,
                      minHeight: 7,
                      backgroundColor: AppColors.bg,
                      valueColor: AlwaysStoppedAnimation<Color>(stabilityColor),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    l10n.tr(widget.caseDef.intakeKey),
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textPrimary,
                      height: 1.38,
                    ),
                  ),
                  if (_stability < 100 && !_stabilizerUsed) ...[
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        key: const Key('casesim_stabilize_ad_btn'),
                        onPressed: _stabilizeWithAd,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.phosphorGreen,
                          side: const BorderSide(color: AppColors.phosphorGreen),
                          padding: const EdgeInsets.symmetric(vertical: 8),
                        ),
                        icon: const Icon(Icons.play_circle_fill, size: 17),
                        label: Text(
                          l10n.tr('casesim_stabilize_ad_btn'),
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Live Waveform Monitor (Stages 2 & 3)
            if (_stage.visual != null) ...[
              NeuroWaveformMonitor(
                visual: _stage.visual!,
                readoutTag: _stage.readoutTag,
                height: 185,
              ),
              const SizedBox(height: 12),
            ],

            // Stage Prompt
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Text(
                l10n.tr(_stage.promptKey),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  height: 1.4,
                ),
              ),
            ),
            const SizedBox(height: 10),

            // 3 Clinical Action Choices
            ...List.generate(_order.length, (i) {
              final optKey = _stage.optionKeys[_order[i]];
              final isSelected = _selectedIdx == i;
              final isCorrectOpt = i == _correctShuffledIdx;

              Color border = AppColors.border;
              Color bg = AppColors.surface;
              if (_stageAnswered) {
                if (isCorrectOpt) {
                  border = AppColors.phosphorGreen;
                  bg = AppColors.phosphorGreen.withValues(alpha: 0.14);
                } else if (isSelected) {
                  border = AppColors.coral;
                  bg = AppColors.coral.withValues(alpha: 0.14);
                }
              }

              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Material(
                  color: bg,
                  clipBehavior: Clip.antiAlias,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(13),
                    side: BorderSide(color: border, width: 1.2),
                  ),
                  child: InkWell(
                    onTap: _stageAnswered ? null : () => _choose(i),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 13),
                      child: Row(
                        children: [
                          Container(
                            width: 24,
                            height: 24,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: AppColors.bg,
                              borderRadius: BorderRadius.circular(7),
                              border: Border.all(color: border),
                            ),
                            child: Text(
                              '${i + 1}',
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
                                fontSize: 13.2,
                                fontWeight: FontWeight.w600,
                                height: 1.35,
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

            // Chief Attending Debrief Drawer
            if (_stageAnswered) ...[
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
                          isHit ? Icons.check_circle : Icons.error_outline,
                          color:
                              isHit ? AppColors.phosphorGreen : AppColors.coral,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            isHit
                                ? l10n.tr('game_correct')
                                : l10n.tr('casesim_stability_drop'),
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
                      l10n.tr(_stage.feedbackKey),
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
                        onPressed: _advance,
                        child: Text(
                          _stageIdx + 1 >= widget.caseDef.stages.length
                              ? l10n.tr('casesim_finish_btn')
                              : l10n.tr('casesim_next_stage_btn'),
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

class _RewardChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _RewardChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.55)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 17),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontFamily: 'monospace',
              fontWeight: FontWeight.w900,
              fontSize: 13.5,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
