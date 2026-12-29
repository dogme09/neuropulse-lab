import 'package:material_ui/material_ui.dart';
import '../l10n/app_localizations.dart';
import '../models/clinical_models.dart';
import '../state/game_state.dart';
import '../theme/app_theme.dart';
import '../widgets/neuro_waveform_canvas.dart';
import 'training_academy_screen.dart';

class AtlasScreen extends StatefulWidget {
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
  State<AtlasScreen> createState() => _AtlasScreenState();
}

class _AtlasScreenState extends State<AtlasScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';
  String? _selectedCategoryKey;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final q = _query.trim().toLowerCase();

    final filteredCategories = <({_AtlasCategory cat, List<_AtlasItem> items})>[];
    for (final cat in AtlasScreen._categories) {
      if (_selectedCategoryKey != null && cat.titleKey != _selectedCategoryKey) {
        continue;
      }
      if (q.isEmpty) {
        filteredCategories.add((cat: cat, items: cat.items));
      } else {
        final catTitle = l10n.tr(cat.titleKey).toLowerCase();
        if (catTitle.contains(q)) {
          filteredCategories.add((cat: cat, items: cat.items));
        } else {
          final matchingItems = cat.items.where((it) {
            final t = l10n.tr(it.titleKey).toLowerCase();
            final b = l10n.tr(it.bodyKey).toLowerCase();
            final r = (it.readout ?? '').toLowerCase();
            return t.contains(q) || b.contains(q) || r.contains(q);
          }).toList();
          if (matchingItems.isNotEmpty) {
            filteredCategories.add((cat: cat, items: matchingItems));
          }
        }
      }
    }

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
        if (widget.gameState != null) ...[
          const SizedBox(height: 14),
          InkWell(
            key: const Key('atlas_academy_banner'),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) =>
                      TrainingAcademyScreen(gameState: widget.gameState!),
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
                            'done': '${widget.gameState!.completedLessonsCount}',
                            'total': '${widget.gameState!.totalTrainingLessons}',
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
        const SizedBox(height: 14),

        // 4 Live ENP Clinical Pocket Calculators
        const _ClinicalPocketCalculatorsCard(),
        const SizedBox(height: 14),

        // Real-time Search Field
        TextField(
          key: const Key('atlas_search_field'),
          controller: _searchCtrl,
          onChanged: (v) => setState(() => _query = v),
          style: const TextStyle(fontSize: 13.5, color: AppColors.textPrimary),
          decoration: InputDecoration(
            hintText: l10n.tr('atlas_search_hint'),
            hintStyle: const TextStyle(
              fontSize: 13,
              color: AppColors.textMuted,
            ),
            prefixIcon: const Icon(
              Icons.search_rounded,
              color: AppColors.cyan,
              size: 20,
            ),
            suffixIcon: _query.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.close_rounded, size: 18),
                    onPressed: () {
                      _searchCtrl.clear();
                      setState(() => _query = '');
                    },
                  )
                : null,
            filled: true,
            fillColor: AppColors.surface,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 10,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: AppColors.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: AppColors.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: AppColors.cyan, width: 1.4),
            ),
          ),
        ),
        const SizedBox(height: 10),

        // Category Filter Chips
        SizedBox(
          height: 36,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: ChoiceChip(
                  label: Text(l10n.tr('atlas_filter_all')),
                  selected: _selectedCategoryKey == null,
                  selectedColor: AppColors.teal.withValues(alpha: 0.2),
                  backgroundColor: AppColors.surface,
                  labelStyle: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: _selectedCategoryKey == null
                        ? AppColors.teal
                        : AppColors.textSecondary,
                  ),
                  onSelected: (_) =>
                      setState(() => _selectedCategoryKey = null),
                ),
              ),
              ...AtlasScreen._categories.map((cat) {
                final sel = _selectedCategoryKey == cat.titleKey;
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    label: Text(l10n.tr(cat.titleKey)),
                    selected: sel,
                    selectedColor: cat.color.withValues(alpha: 0.2),
                    backgroundColor: AppColors.surface,
                    labelStyle: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: sel ? cat.color : AppColors.textSecondary,
                    ),
                    onSelected: (_) => setState(
                      () => _selectedCategoryKey = sel ? null : cat.titleKey,
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
        const SizedBox(height: 12),

        if (filteredCategories.isEmpty)
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: Text(
              l10n.tr('atlas_no_results'),
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
          )
        else
          ...filteredCategories.map((entry) {
            final cat = entry.cat;
            final items = entry.items;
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
                    key: ValueKey('${cat.titleKey}_${q.isNotEmpty}'),
                    initiallyExpanded:
                        q.isNotEmpty ||
                        _selectedCategoryKey != null ||
                        cat == AtlasScreen._categories.first,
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
                    children: items.map((item) {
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

/// Interactive 4-in-1 Bedside ENP Pocket Calculators:
/// 10-20 Tape Measure | EEG Frequency & Voltage | NCS Velocity + Temp | PSG AHI
class _ClinicalPocketCalculatorsCard extends StatefulWidget {
  const _ClinicalPocketCalculatorsCard();

  @override
  State<_ClinicalPocketCalculatorsCard> createState() =>
      _ClinicalPocketCalculatorsCardState();
}

class _ClinicalPocketCalculatorsCardState
    extends State<_ClinicalPocketCalculatorsCard> {
  int _tab = 0;

  // 10-20 Tape Measure state (cm)
  double _nasionInion = 36.0;
  double _preauricular = 35.0;
  double _circumference = 56.0;

  // EEG Frequency / Voltage state
  double _durationMs = 100.0;
  double _deflectionMm = 10.0;
  double _sensitivityUvMm = 7.0;

  // NCS Velocity & Temp Correction state
  double _ncsDistMm = 240.0;
  double _ncsDeltaLatMs = 4.6;
  double _ncsTempC = 32.0;

  // PSG AHI state
  double _apneas = 45.0;
  double _hypopneas = 35.0;
  double _sleepMins = 360.0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Material(
      key: const Key('atlas_calculators_card'),
      color: AppColors.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: AppColors.cyan.withValues(alpha: 0.5)),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          leading: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AppColors.cyan.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.calculate_rounded,
              color: AppColors.cyan,
              size: 22,
            ),
          ),
          title: Text(
            l10n.tr('calc_title'),
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 14.5,
              color: AppColors.textPrimary,
            ),
          ),
          subtitle: Text(
            l10n.tr('calc_subtitle'),
            style: const TextStyle(
              fontSize: 11.5,
              color: AppColors.textSecondary,
            ),
          ),
          childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _CalcTabChip(
                    key: const Key('calc_tab_1020'),
                    label: l10n.tr('calc_tab_1020'),
                    selected: _tab == 0,
                    onTap: () => setState(() => _tab = 0),
                  ),
                  const SizedBox(width: 6),
                  _CalcTabChip(
                    key: const Key('calc_tab_eeg'),
                    label: l10n.tr('calc_tab_eeg'),
                    selected: _tab == 1,
                    onTap: () => setState(() => _tab = 1),
                  ),
                  const SizedBox(width: 6),
                  _CalcTabChip(
                    key: const Key('calc_tab_ncs'),
                    label: l10n.tr('calc_tab_ncs'),
                    selected: _tab == 2,
                    onTap: () => setState(() => _tab = 2),
                  ),
                  const SizedBox(width: 6),
                  _CalcTabChip(
                    key: const Key('calc_tab_ahi'),
                    label: l10n.tr('calc_tab_ahi'),
                    selected: _tab == 3,
                    onTap: () => setState(() => _tab = 3),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            if (_tab == 0) _build1020Calc(l10n),
            if (_tab == 1) _buildEegCalc(l10n),
            if (_tab == 2) _buildNcsCalc(l10n),
            if (_tab == 3) _buildAhiCalc(l10n),
          ],
        ),
      ),
    );
  }

  Widget _build1020Calc(AppLocalizations l10n) {
    final ni10 = (_nasionInion * 0.10).toStringAsFixed(1);
    final ni20 = (_nasionInion * 0.20).toStringAsFixed(1);
    final pa10 = (_preauricular * 0.10).toStringAsFixed(1);
    final pa20 = (_preauricular * 0.20).toStringAsFixed(1);
    final c10 = (_circumference * 0.10).toStringAsFixed(1);
    final c5 = (_circumference * 0.05).toStringAsFixed(1);

    return Column(
      children: [
        _CalcSlider(
          label: 'Nasion–Inion',
          valueText: '${_nasionInion.toStringAsFixed(0)} cm',
          value: _nasionInion,
          min: 28,
          max: 42,
          divisions: 28,
          onChanged: (v) => setState(() => _nasionInion = v),
        ),
        _CalcSlider(
          label: 'A1–A2 (Preauricular)',
          valueText: '${_preauricular.toStringAsFixed(0)} cm',
          value: _preauricular,
          min: 28,
          max: 42,
          divisions: 28,
          onChanged: (v) => setState(() => _preauricular = v),
        ),
        _CalcSlider(
          label: l10n.tr('calc_circumference'),
          valueText: '${_circumference.toStringAsFixed(0)} cm',
          value: _circumference,
          min: 46,
          max: 64,
          divisions: 36,
          onChanged: (v) => setState(() => _circumference = v),
        ),
        _CalcResultBox(
          lines: [
            'N–I: 10% = $ni10 cm  •  20% = $ni20 cm',
            'A1–A2: 10% = $pa10 cm  •  20% = $pa20 cm',
            'Ring: 5% = $c5 cm  •  10% = $c10 cm',
          ],
          accent: AppColors.teal,
        ),
      ],
    );
  }

  Widget _buildEegCalc(AppLocalizations l10n) {
    final hz = 1000.0 / _durationMs;
    final band = hz < 4
        ? 'Delta (<4 Hz)'
        : hz < 8
            ? 'Theta (4–7.9 Hz)'
            : hz <= 13
                ? 'Alpha (8–13 Hz)'
                : 'Beta (>13 Hz)';
    final uv = _deflectionMm * _sensitivityUvMm;

    return Column(
      children: [
        _CalcSlider(
          label: l10n.tr('calc_wave_dur'),
          valueText: '${_durationMs.toStringAsFixed(0)} ms',
          value: _durationMs,
          min: 25,
          max: 500,
          divisions: 95,
          onChanged: (v) => setState(() => _durationMs = v),
        ),
        _CalcSlider(
          label: l10n.tr('calc_deflection'),
          valueText: '${_deflectionMm.toStringAsFixed(0)} mm',
          value: _deflectionMm,
          min: 2,
          max: 25,
          divisions: 23,
          onChanged: (v) => setState(() => _deflectionMm = v),
        ),
        _CalcSlider(
          label: l10n.tr('calc_sensitivity'),
          valueText: '${_sensitivityUvMm.toStringAsFixed(0)} µV/mm',
          value: _sensitivityUvMm,
          min: 2,
          max: 15,
          divisions: 13,
          onChanged: (v) => setState(() => _sensitivityUvMm = v),
        ),
        _CalcResultBox(
          lines: [
            'f = 1000 / ${_durationMs.toStringAsFixed(0)} = ${hz.toStringAsFixed(1)} Hz ($band)',
            'V = ${_deflectionMm.toStringAsFixed(0)} × ${_sensitivityUvMm.toStringAsFixed(0)} = ${uv.toStringAsFixed(0)} µV',
          ],
          accent: AppColors.phosphorGreen,
        ),
      ],
    );
  }

  Widget _buildNcsCalc(AppLocalizations l10n) {
    final rawNcv = _ncsDistMm / _ncsDeltaLatMs;
    final tempDiff = (32.0 - _ncsTempC).clamp(0.0, 12.0);
    final corrNcv = rawNcv + (tempDiff * 2.0);
    return Column(
      children: [
        _CalcSlider(
          label: l10n.tr('calc_distance'),
          valueText: '${_ncsDistMm.toStringAsFixed(0)} mm',
          value: _ncsDistMm,
          min: 150,
          max: 350,
          divisions: 40,
          onChanged: (v) => setState(() => _ncsDistMm = v),
        ),
        _CalcSlider(
          label: 'Δ Latency',
          valueText: '${_ncsDeltaLatMs.toStringAsFixed(1)} ms',
          value: _ncsDeltaLatMs,
          min: 2.5,
          max: 12.0,
          divisions: 95,
          onChanged: (v) => setState(() => _ncsDeltaLatMs = v),
        ),
        _CalcSlider(
          label: l10n.tr('calc_skin_temp'),
          valueText: '${_ncsTempC.toStringAsFixed(1)} °C',
          value: _ncsTempC,
          min: 24.0,
          max: 35.0,
          divisions: 22,
          onChanged: (v) => setState(() => _ncsTempC = v),
        ),
        _CalcResultBox(
          lines: [
            'NCV = ${rawNcv.toStringAsFixed(1)} m/s',
            if (tempDiff > 0)
              '32°C Corr (+${(tempDiff * 2.0).toStringAsFixed(1)}): ${corrNcv.toStringAsFixed(1)} m/s'
            else
              'Normothermic (≥32°C) • ${corrNcv >= 50 ? "Upper-Limb Normal (≥50)" : "Slowed (<50 m/s)"}',
          ],
          accent: AppColors.cyan,
        ),
      ],
    );
  }

  Widget _buildAhiCalc(AppLocalizations l10n) {
    final hours = _sleepMins / 60.0;
    final ahi = (_apneas + _hypopneas) / hours;
    final grade = ahi < 5
        ? 'Normal (<5)'
        : ahi < 15
            ? 'Mild (5–14.9)'
            : ahi < 30
                ? 'Moderate (15–29.9)'
                : 'Severe (≥30)';
    return Column(
      children: [
        _CalcSlider(
          label: 'Apneas',
          valueText: _apneas.toStringAsFixed(0),
          value: _apneas,
          min: 0,
          max: 150,
          divisions: 150,
          onChanged: (v) => setState(() => _apneas = v),
        ),
        _CalcSlider(
          label: 'Hypopneas',
          valueText: _hypopneas.toStringAsFixed(0),
          value: _hypopneas,
          min: 0,
          max: 150,
          divisions: 150,
          onChanged: (v) => setState(() => _hypopneas = v),
        ),
        _CalcSlider(
          label: l10n.tr('calc_sleep_time'),
          valueText: '${_sleepMins.toStringAsFixed(0)} min (${hours.toStringAsFixed(1)}h)',
          value: _sleepMins,
          min: 120,
          max: 540,
          divisions: 42,
          onChanged: (v) => setState(() => _sleepMins = v),
        ),
        _CalcResultBox(
          lines: [
            'AHI = ${ahi.toStringAsFixed(1)} / hr  •  $grade',
          ],
          accent: ahi >= 30 ? AppColors.coral : AppColors.amber,
        ),
      ],
    );
  }
}

class _CalcTabChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _CalcTabChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      selectedColor: AppColors.cyan.withValues(alpha: 0.22),
      backgroundColor: AppColors.bg,
      labelStyle: TextStyle(
        fontFamily: 'monospace',
        fontSize: 11.5,
        fontWeight: FontWeight.w800,
        color: selected ? AppColors.cyan : AppColors.textSecondary,
      ),
      onSelected: (_) => onTap(),
    );
  }
}

class _CalcSlider extends StatelessWidget {
  final String label;
  final String valueText;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final ValueChanged<double> onChanged;

  const _CalcSlider({
    required this.label,
    required this.valueText,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Text(
              valueText,
              style: const TextStyle(
                fontFamily: 'monospace',
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
        Slider(
          value: value.clamp(min, max),
          min: min,
          max: max,
          divisions: divisions,
          activeColor: AppColors.cyan,
          onChanged: onChanged,
        ),
      ],
    );
  }
}

class _CalcResultBox extends StatelessWidget {
  final List<String> lines;
  final Color accent;

  const _CalcResultBox({required this.lines, required this.accent});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accent.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: lines
            .map(
              (line) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Text(
                  line,
                  style: TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: accent,
                  ),
                ),
              ),
            )
            .toList(),
      ),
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
