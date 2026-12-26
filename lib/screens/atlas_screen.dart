import 'package:material_ui/material_ui.dart';
import '../l10n/app_localizations.dart';
import '../models/clinical_models.dart';
import '../state/game_state.dart';
import '../theme/app_theme.dart';
import '../widgets/neuro_waveform_canvas.dart';
import 'training_academy_screen.dart';

class AtlasScreen extends StatelessWidget {
  final GameState? gameState;

  const AtlasScreen({super.key, this.gameState});

  static const List<_AtlasCategory> _categories = [
    _AtlasCategory(
      titleKey: 'atlas_cat_1020',
      icon: Icons.hub_outlined,
      color: AppColors.teal,
      items: [
        _AtlasItem('atlas_1020_1_t', 'atlas_1020_1_b'),
        _AtlasItem('atlas_1020_2_t', 'atlas_1020_2_b'),
        _AtlasItem('atlas_1020_3_t', 'atlas_1020_3_b'),
      ],
    ),
    _AtlasCategory(
      titleKey: 'atlas_cat_eeg',
      icon: Icons.show_chart_rounded,
      color: AppColors.phosphorGreen,
      items: [
        _AtlasItem('atlas_eeg_1_t', 'atlas_eeg_1_b'),
        _AtlasItem('atlas_eeg_2_t', 'atlas_eeg_2_b'),
        _AtlasItem('atlas_eeg_3_t', 'atlas_eeg_3_b'),
        _AtlasItem('atlas_eeg_4_t', 'atlas_eeg_4_b'),
      ],
    ),
    _AtlasCategory(
      titleKey: 'atlas_cat_ncs',
      icon: Icons.bolt_rounded,
      color: AppColors.cyan,
      items: [
        _AtlasItem('atlas_ncs_1_t', 'atlas_ncs_1_b'),
        _AtlasItem('atlas_ncs_2_t', 'atlas_ncs_2_b'),
        _AtlasItem('atlas_ncs_3_t', 'atlas_ncs_3_b'),
      ],
    ),
    _AtlasCategory(
      titleKey: 'atlas_cat_ep',
      icon: Icons.waves_rounded,
      color: AppColors.gold,
      items: [
        _AtlasItem(
          'atlas_ep_1_t',
          'atlas_ep_1_b',
          visual: WaveformVisualType.epBaepWaves,
          readout: 'BAEP • E-C-O-L-I (Waves I–V)',
        ),
        _AtlasItem(
          'atlas_ep_2_t',
          'atlas_ep_2_b',
          visual: WaveformVisualType.epVepP100Delayed,
          readout: 'VEP • N75–P100–N145 (Oz-Fz)',
        ),
        _AtlasItem(
          'atlas_ep_3_t',
          'atlas_ep_3_b',
          visual: WaveformVisualType.epSsepN20,
          readout: 'SSEP • N9 / N13 / N20 / P37 • IONM 50%/10%',
        ),
      ],
    ),
    _AtlasCategory(
      titleKey: 'atlas_cat_acoustics',
      icon: Icons.graphic_eq_rounded,
      color: AppColors.coral,
      items: [
        _AtlasItem(
          'atlas_ac_1_t',
          'atlas_ac_1_b',
          visual: WaveformVisualType.emgMyotonicDischarge,
          readout: 'EMG Audio • Rain / Dive-Bomber / Machine Gun',
        ),
        _AtlasItem(
          'atlas_ac_2_t',
          'atlas_ac_2_b',
          visual: WaveformVisualType.eegBrainDeathEci,
          readout: 'ACNS ECI • 2 µV/mm • ≥10 cm • ≥30 min',
        ),
      ],
    ),
    _AtlasCategory(
      titleKey: 'atlas_cat_psg',
      icon: Icons.bedtime_outlined,
      color: AppColors.amber,
      items: [
        _AtlasItem('atlas_psg_1_t', 'atlas_psg_1_b'),
        _AtlasItem('atlas_psg_2_t', 'atlas_psg_2_b'),
        _AtlasItem('atlas_psg_3_t', 'atlas_psg_3_b'),
      ],
    ),
    _AtlasCategory(
      titleKey: 'atlas_cat_filters',
      icon: Icons.tune_rounded,
      color: AppColors.teal,
      items: [
        _AtlasItem('atlas_flt_1_t', 'atlas_flt_1_b'),
        _AtlasItem('atlas_flt_2_t', 'atlas_flt_2_b'),
      ],
    ),
    _AtlasCategory(
      titleKey: 'atlas_cat_ionm',
      icon: Icons.monitor_heart_rounded,
      color: AppColors.coral,
      items: [
        _AtlasItem(
          'atlas_ionm_1_t',
          'atlas_ionm_1_b',
          visual: WaveformVisualType.ionmTcMepTiva,
          readout: 'TcMEP • TIVA Preferred • Bite Block • TOF 4/4',
        ),
        _AtlasItem(
          'atlas_ionm_2_t',
          'atlas_ionm_2_b',
          visual: WaveformVisualType.ionmPedicleTemg,
          readout: 'Pedicle tEMG • <8 mA Breach • CN VII A-Train',
        ),
        _AtlasItem(
          'atlas_ionm_3_t',
          'atlas_ionm_3_b',
          visual: WaveformVisualType.ionmCentralSulcusPr,
          readout: 'Central Sulcus • N20 (S1) / P20 (M1) Flip',
        ),
      ],
    ),
    _AtlasCategory(
      titleKey: 'atlas_cat_autonomic',
      icon: Icons.favorite_border_rounded,
      color: AppColors.cyan,
      items: [
        _AtlasItem(
          'atlas_auto_1_t',
          'atlas_auto_1_b',
          visual: WaveformVisualType.reflexBlinkR1R2,
          readout: 'Blink Reflex • CN V1 → R1 (Pons) & R2 (Medulla)',
        ),
        _AtlasItem(
          'atlas_auto_2_t',
          'atlas_auto_2_b',
          visual: WaveformVisualType.autoSsrSudomotor,
          readout: 'SSR • C-Fiber Sudomotor • Lat ~1.4s Palm',
        ),
        _AtlasItem(
          'atlas_auto_3_t',
          'atlas_auto_3_b',
          visual: WaveformVisualType.autoRrivVagal,
          readout: 'RRIV • Deep Breathing 6/min • Vagal Tone',
        ),
      ],
    ),
    _AtlasCategory(
      titleKey: 'atlas_cat_vestibular',
      icon: Icons.visibility_outlined,
      color: AppColors.amber,
      items: [
        _AtlasItem(
          'atlas_vest_1_t',
          'atlas_vest_1_b',
          visual: WaveformVisualType.vngCaloricCows,
          readout: 'VNG Caloric • COWS Rule • Jongkees >25%',
        ),
        _AtlasItem(
          'atlas_vest_2_t',
          'atlas_vest_2_b',
          visual: WaveformVisualType.psgMsltSoremp,
          readout: 'MSLT Narcolepsy • MSL ≤8 min & ≥2 SOREMPs',
        ),
      ],
    ),
    _AtlasCategory(
      titleKey: 'atlas_cat_advanced',
      icon: Icons.science_outlined,
      color: AppColors.phosphorGreen,
      items: [
        _AtlasItem(
          'atlas_adv_1_t',
          'atlas_adv_1_b',
          visual: WaveformVisualType.emgSingleFiberJitter,
          readout: 'SFEMG • MCD Jitter & Impulse Blocking (>95% MG)',
        ),
        _AtlasItem(
          'atlas_adv_2_t',
          'atlas_adv_2_b',
          visual: WaveformVisualType.tmsCmctMotor,
          readout: 'TMS • CMCT = Cortical MEP − Spinal Latency',
        ),
        _AtlasItem(
          'atlas_adv_3_t',
          'atlas_adv_3_b',
          visual: WaveformVisualType.eegNeonatalTraceAlternant,
          readout: 'Neonatal EEG • Tracé Alternant & Delta Brushes',
        ),
      ],
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        Text(
          l10n.tr('atlas_title'),
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          l10n.tr('atlas_subtitle'),
          style: const TextStyle(
            fontSize: 13,
            color: AppColors.textSecondary,
          ),
        ),
        if (gameState != null) ...[
          const SizedBox(height: 14),
          InkWell(
            key: const Key('atlas_academy_banner'),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) =>
                      TrainingAcademyScreen(gameState: gameState!),
                ),
              );
            },
            borderRadius: BorderRadius.circular(16),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.teal.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: AppColors.teal.withValues(alpha: 0.55),
                ),
              ),
              child: Row(
                children: [
                  const Icon(Icons.school_rounded,
                      color: AppColors.teal, size: 26),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.tr('edu_academy_title'),
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          l10n.tr('edu_progress_label', {
                            'done': '${gameState!.completedLessonsCount}',
                            'total': '${gameState!.totalTrainingLessons}',
                          }),
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.teal,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.arrow_forward_rounded,
                      color: AppColors.teal, size: 20),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: 16),
        ..._categories.map((cat) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Material(
              color: AppColors.surface,
              clipBehavior: Clip.antiAlias,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: const BorderSide(color: AppColors.border),
              ),
              child: Theme(
                data: Theme.of(context)
                    .copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  initiallyExpanded: cat == _categories.first,
                  leading: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: cat.color.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(cat.icon, color: cat.color, size: 20),
                  ),
                  title: Text(
                    l10n.tr(cat.titleKey),
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                  childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                  children: cat.items.map((item) {
                    return Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(top: 8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.bg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.tr(item.titleKey),
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: cat.color,
                            ),
                          ),
                          if (item.visual != null) ...[
                            const SizedBox(height: 8),
                            NeuroWaveformMonitor(
                              visual: item.visual!,
                              height: 112,
                              readoutTag: item.readout,
                            ),
                          ],
                          const SizedBox(height: 6),
                          Text(
                            l10n.tr(item.bodyKey),
                            style: const TextStyle(
                              fontSize: 12.5,
                              height: 1.45,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
          );
        }),
      ],
    );
  }
}

class _AtlasCategory {
  final String titleKey;
  final IconData icon;
  final Color color;
  final List<_AtlasItem> items;

  const _AtlasCategory({
    required this.titleKey,
    required this.icon,
    required this.color,
    required this.items,
  });
}

class _AtlasItem {
  final String titleKey;
  final String bodyKey;
  final WaveformVisualType? visual;
  final String? readout;

  const _AtlasItem(
    this.titleKey,
    this.bodyKey, {
    this.visual,
    this.readout,
  });
}
