import 'dart:async';
import 'package:material_ui/material_ui.dart';
import '../l10n/app_localizations.dart';
import '../services/ad_service.dart';
import '../services/firebase_cloud_service.dart';
import '../state/game_state.dart';
import '../theme/app_theme.dart';

/// First-launch neutral Age, Medical Disclaimer & Ad Privacy gate
/// enforcing US COPPA/CCPA, EU/UK GDPR Art. 8, and Türkiye 6698 KVKK.
class LegalOnboardingDialog extends StatefulWidget {
  final GameState gameState;

  const LegalOnboardingDialog({super.key, required this.gameState});

  @override
  State<LegalOnboardingDialog> createState() => _LegalOnboardingDialogState();
}

class _LegalOnboardingDialogState extends State<LegalOnboardingDialog> {
  bool _isMinor = false;
  bool _nonPersonalized = false;
  bool _medicalAck = true;
  bool _submitting = false;

  Future<void> _submit() async {
    if (_submitting) return;
    setState(() => _submitting = true);
    try {
      await widget.gameState.completeLegalOnboarding(
        isMinor: _isMinor,
        nonPersonalizedAds: _nonPersonalized,
      );
      unawaited(
        FirebaseCloudService.instance.ensureAnonymousSession(widget.gameState),
      );
      if (!widget.gameState.isAdFree) {
        unawaited(
          AdService.instance.initialize(
            isMinorProtected: widget.gameState.isMinorProtected,
            nonPersonalizedAdsOnly: widget.gameState.nonPersonalizedAdsOnly,
          ),
        );
      }
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: const BorderSide(color: AppColors.teal, width: 1.2),
      ),
      title: Row(
        children: [
          const Icon(Icons.verified_user_outlined, color: AppColors.teal),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              l10n.tr('legal_gate_title'),
              style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.tr('legal_gate_subtitle'),
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.textSecondary,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 12),

            // Neutral age selection (COPPA / GDPR Art. 8)
            Text(
              l10n.tr('legal_age_label'),
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                ChoiceChip(
                  label: Text(l10n.tr('legal_age_adult')),
                  selected: !_isMinor,
                  selectedColor: AppColors.teal.withValues(alpha: 0.22),
                  backgroundColor: AppColors.bg,
                  checkmarkColor: AppColors.teal,
                  side: BorderSide(
                    color: !_isMinor ? AppColors.teal : AppColors.border,
                  ),
                  labelStyle: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                    color: !_isMinor ? AppColors.teal : AppColors.textPrimary,
                  ),
                  onSelected: (_) => setState(() => _isMinor = false),
                ),
                ChoiceChip(
                  label: Text(l10n.tr('legal_age_minor')),
                  selected: _isMinor,
                  selectedColor: AppColors.amber.withValues(alpha: 0.22),
                  backgroundColor: AppColors.bg,
                  checkmarkColor: AppColors.amber,
                  side: BorderSide(
                    color: _isMinor ? AppColors.amber : AppColors.border,
                  ),
                  labelStyle: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                    color: _isMinor ? AppColors.amber : AppColors.textPrimary,
                  ),
                  onSelected: (_) => setState(() {
                    _isMinor = true;
                    _nonPersonalized = true;
                  }),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // CCPA / GDPR / KVKK Ad Personalization choice
            Material(
              color: AppColors.bg,
              clipBehavior: Clip.antiAlias,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: const BorderSide(color: AppColors.border),
              ),
              child: SwitchListTile(
                dense: true,
                value: _isMinor || _nonPersonalized,
                activeThumbColor: AppColors.cyan,
                onChanged: _isMinor
                    ? null
                    : (v) => setState(() => _nonPersonalized = v),
                title: Text(
                  l10n.tr('legal_npa_title'),
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: Text(
                  l10n.tr('legal_npa_desc'),
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),

            // FDA / EU MDR / TITCK Non-Medical-Device acknowledgement
            Material(
              color: AppColors.amber.withValues(alpha: 0.1),
              clipBehavior: Clip.antiAlias,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: AppColors.amber.withValues(alpha: 0.5)),
              ),
              child: CheckboxListTile(
                dense: true,
                value: _medicalAck,
                activeColor: AppColors.amber,
                onChanged: (v) => setState(() => _medicalAck = v ?? false),
                title: Text(
                  l10n.tr('legal_med_ack'),
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.amber,
                    height: 1.35,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) =>
                        LegalComplianceScreen(gameState: widget.gameState),
                  ),
                );
              },
              icon: const Icon(Icons.description_outlined, size: 16),
              label: Text(
                l10n.tr('legal_open_center'),
                style: const TextStyle(fontSize: 12),
              ),
            ),
          ],
        ),
      ),
      actions: [
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: (_medicalAck && !_submitting) ? _submit : null,
            child: Text(l10n.tr('legal_gate_continue')),
          ),
        ),
      ],
    );
  }
}

/// Comprehensive In-App Legal & Regulatory Compliance Center
/// covering USA (CCPA/CPRA/COPPA/FDA), EU/UK (GDPR/ePrivacy/MDR),
/// and Türkiye (6698 KVKK Md. 9-10-11 & TİTCK).
class LegalComplianceScreen extends StatelessWidget {
  final GameState gameState;

  const LegalComplianceScreen({super.key, required this.gameState});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return ListenableBuilder(
      listenable: gameState,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(
            title: Text(l10n.tr('legal_center_title')),
          ),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
              children: [
                // Jurisdiction compliance badges
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: const [
                    _JurisdictionBadge('EU / UK GDPR', AppColors.teal),
                    _JurisdictionBadge('US CCPA / COPPA', AppColors.cyan),
                    _JurisdictionBadge('TR 6698 KVKK', AppColors.phosphorGreen),
                    _JurisdictionBadge('NON-MEDICAL SIM', AppColors.amber),
                  ],
                ),
                const SizedBox(height: 14),

                // Interactive Privacy Controls Card
                Material(
                  color: AppColors.surface,
                  clipBehavior: Clip.antiAlias,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: const BorderSide(color: AppColors.border),
                  ),
                  child: Column(
                    children: [
                      SwitchListTile(
                        value: gameState.nonPersonalizedAdsOnly,
                        activeThumbColor: AppColors.cyan,
                        onChanged: gameState.isMinorProtected
                            ? null
                            : (v) async {
                                await gameState.setNonPersonalizedAds(v);
                                await AdService.instance
                                    .applyComplianceConfiguration(
                                  isMinorProtected: gameState.isMinorProtected,
                                  nonPersonalizedAdsOnly:
                                      gameState.nonPersonalizedAdsOnly,
                                );
                              },
                        title: Text(
                          l10n.tr('legal_npa_title'),
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        subtitle: Text(
                          gameState.isMinorProtected
                              ? l10n.tr('legal_minor_locked')
                              : l10n.tr('legal_npa_desc'),
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.gpp_good_outlined,
                            color: AppColors.teal),
                        title: Text(
                          l10n.tr('settings_manage_consent'),
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () async {
                          final shown = await AdService.instance
                              .showPrivacyOptionsForm(
                            allowInitialize: gameState.legalAccepted,
                          );
                          if (!shown && context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content:
                                    Text(l10n.tr('settings_consent_not_req')),
                              ),
                            );
                          }
                        },
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.delete_forever_outlined,
                            color: AppColors.coral),
                        title: Text(
                          l10n.tr('legal_delete_data'),
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.coral,
                          ),
                        ),
                        subtitle: Text(
                          l10n.tr('legal_delete_data_desc'),
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        onTap: () async {
                          final ok = await showDialog<bool>(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              backgroundColor: AppColors.surface,
                              title: Text(l10n.tr('legal_delete_data')),
                              content: Text(l10n.tr('settings_reset_confirm')),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.of(ctx).pop(false),
                                  child: Text(l10n.tr('settings_cancel')),
                                ),
                                ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.coral,
                                    foregroundColor: Colors.white,
                                  ),
                                  onPressed: () => Navigator.of(ctx).pop(true),
                                  child: Text(l10n.tr('settings_confirm')),
                                ),
                              ],
                            ),
                          );
                          if (ok == true) {
                            final deletedCloud = await FirebaseCloudService
                                .instance
                                .deleteCloudUserData(signOutAfterDelete: true);
                            await gameState.resetAllProgress();
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    deletedCloud
                                        ? l10n.tr('legal_data_deleted')
                                        : l10n.tr('cloud_sync_failed'),
                                  ),
                                ),
                              );
                            }
                          }
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                _LegalExpansionCard(
                  title: l10n.tr('legal_sec_gdpr_t'),
                  body: l10n.tr('legal_sec_gdpr_b'),
                  icon: Icons.public_outlined,
                  accent: AppColors.teal,
                  initiallyExpanded: true,
                ),
                _LegalExpansionCard(
                  title: l10n.tr('legal_sec_us_t'),
                  body: l10n.tr('legal_sec_us_b'),
                  icon: Icons.shield_outlined,
                  accent: AppColors.cyan,
                ),
                _LegalExpansionCard(
                  title: l10n.tr('legal_sec_kvkk_t'),
                  body: l10n.tr('legal_sec_kvkk_b'),
                  icon: Icons.balance_outlined,
                  accent: AppColors.phosphorGreen,
                ),
                _LegalExpansionCard(
                  title: l10n.tr('legal_sec_med_t'),
                  body: l10n.tr('legal_sec_med_b'),
                  icon: Icons.medical_information_outlined,
                  accent: AppColors.amber,
                ),

                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.bg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.tr('legal_hosted_urls_title'),
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const SelectableText(
                        '• https://dogme09.github.io/neuropulse-lab/privacy-policy.html\n'
                        '• https://dogme09.github.io/neuropulse-lab/kvkk.html\n'
                        '• https://dogme09.github.io/neuropulse-lab/terms-of-use.html',
                        style: TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 11,
                          color: AppColors.cyan,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _JurisdictionBadge extends StatelessWidget {
  final String label;
  final Color color;

  const _JurisdictionBadge(this.label, this.color);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(10),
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

class _LegalExpansionCard extends StatelessWidget {
  final String title;
  final String body;
  final IconData icon;
  final Color accent;
  final bool initiallyExpanded;

  const _LegalExpansionCard({
    required this.title,
    required this.body,
    required this.icon,
    required this.accent,
    this.initiallyExpanded = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: AppColors.surface,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.border),
        ),
        child: Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            initiallyExpanded: initiallyExpanded,
            leading: Icon(icon, color: accent, size: 22),
            title: Text(
              title,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
            childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
            children: [
              Text(
                body,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppColors.textSecondary,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
