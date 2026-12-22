import 'package:material_ui/material_ui.dart';
import '../l10n/app_localizations.dart';
import '../theme/app_theme.dart';

class AtlasScreen extends StatelessWidget {
  const AtlasScreen({super.key});

  static const List<_AtlasCategory> _categories = [
    _AtlasCategory(
      titleKey: 'atlas_cat_1020',
      icon: Icons.hub_outlined,
      color: AppColors.teal,
      items: [
        ('atlas_1020_1_t', 'atlas_1020_1_b'),
        ('atlas_1020_2_t', 'atlas_1020_2_b'),
        ('atlas_1020_3_t', 'atlas_1020_3_b'),
      ],
    ),
    _AtlasCategory(
      titleKey: 'atlas_cat_eeg',
      icon: Icons.show_chart_rounded,
      color: AppColors.phosphorGreen,
      items: [
        ('atlas_eeg_1_t', 'atlas_eeg_1_b'),
        ('atlas_eeg_2_t', 'atlas_eeg_2_b'),
        ('atlas_eeg_3_t', 'atlas_eeg_3_b'),
        ('atlas_eeg_4_t', 'atlas_eeg_4_b'),
      ],
    ),
    _AtlasCategory(
      titleKey: 'atlas_cat_ncs',
      icon: Icons.bolt_rounded,
      color: AppColors.cyan,
      items: [
        ('atlas_ncs_1_t', 'atlas_ncs_1_b'),
        ('atlas_ncs_2_t', 'atlas_ncs_2_b'),
        ('atlas_ncs_3_t', 'atlas_ncs_3_b'),
      ],
    ),
    _AtlasCategory(
      titleKey: 'atlas_cat_psg',
      icon: Icons.bedtime_outlined,
      color: AppColors.amber,
      items: [
        ('atlas_psg_1_t', 'atlas_psg_1_b'),
        ('atlas_psg_2_t', 'atlas_psg_2_b'),
        ('atlas_psg_3_t', 'atlas_psg_3_b'),
      ],
    ),
    _AtlasCategory(
      titleKey: 'atlas_cat_filters',
      icon: Icons.tune_rounded,
      color: AppColors.coral,
      items: [
        ('atlas_flt_1_t', 'atlas_flt_1_b'),
        ('atlas_flt_2_t', 'atlas_flt_2_b'),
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
                children: cat.items.map((pair) {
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
                          l10n.tr(pair.$1),
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: cat.color,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          l10n.tr(pair.$2),
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppColors.textSecondary,
                            height: 1.45,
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
  final List<(String, String)> items;

  const _AtlasCategory({
    required this.titleKey,
    required this.icon,
    required this.color,
    required this.items,
  });
}
