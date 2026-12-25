import 'package:material_ui/material_ui.dart';
import '../config/ad_config.dart';
import '../l10n/app_localizations.dart';
import '../services/ad_service.dart';
import '../services/billing_service.dart';
import '../services/firebase_cloud_service.dart';
import '../state/game_state.dart';
import '../theme/app_theme.dart';
import 'legal_compliance_screen.dart';
import 'pro_store_sheet.dart';

class SettingsScreen extends StatelessWidget {
  final GameState gameState;

  const SettingsScreen({super.key, required this.gameState});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        Text(
          l10n.tr('settings_title'),
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 16),

        // Language Picker (Extensible from SupportedLanguage.all)
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.translate_rounded,
                      color: AppColors.teal, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    l10n.tr('settings_language'),
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                l10n.tr('settings_language_desc'),
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                children: SupportedLanguage.all.map((lang) {
                  final active = gameState.languageCode == lang.code;
                  return ChoiceChip(
                    label: Text('${lang.flagLabel}  ${lang.nativeName}'),
                    selected: active,
                    selectedColor: AppColors.teal.withValues(alpha: 0.24),
                    backgroundColor: AppColors.bg,
                    checkmarkColor: AppColors.teal,
                    side: BorderSide(
                      color: active ? AppColors.teal : AppColors.border,
                    ),
                    labelStyle: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: active ? AppColors.teal : AppColors.textPrimary,
                    ),
                    onSelected: (_) => gameState.setLanguage(lang.code),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Gameplay Toggles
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
                key: const Key('settings_sound_switch'),
                value: gameState.soundEnabled,
                onChanged: gameState.setSoundEnabled,
                activeThumbColor: AppColors.phosphorGreen,
                title: Text(
                  l10n.tr('settings_sound'),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  l10n.tr('settings_sound_desc'),
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              const Divider(height: 1),
              SwitchListTile(
                value: gameState.hapticsEnabled,
                onChanged: gameState.setHapticsEnabled,
                activeThumbColor: AppColors.teal,
                title: Text(
                  l10n.tr('settings_haptics'),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  l10n.tr('settings_haptics_desc'),
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              const Divider(height: 1),
              SwitchListTile(
                value: gameState.hide1020Labels,
                onChanged: gameState.setHide1020Labels,
                activeThumbColor: AppColors.amber,
                title: Text(
                  l10n.tr('settings_pro_labels'),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  l10n.tr('settings_pro_labels_desc'),
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // AdMob & Privacy Card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.monetization_on_outlined,
                      color: AppColors.amber, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    l10n.tr('settings_admob_section'),
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Text(
                    '${l10n.tr('settings_admob_status')}: ',
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      gameState.isAdFree
                          ? l10n.tr('settings_admob_adfree')
                          : AdConfig.useTestAds
                              ? l10n.tr('settings_admob_test')
                              : l10n.tr('settings_admob_prod'),
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: gameState.isAdFree
                            ? AppColors.phosphorGreen
                            : AdConfig.useTestAds
                                ? AppColors.amber
                                : AppColors.phosphorGreen,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  key: const Key('settings_pro_store_btn'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.gold,
                    foregroundColor: const Color(0xFF0A121F),
                  ),
                  onPressed: () => ProStoreSheet.open(context, gameState),
                  icon: const Icon(Icons.workspace_premium_rounded, size: 18),
                  label: Text(
                    gameState.isProSubscriber
                        ? l10n.tr('iap_pro_active_banner')
                        : l10n.tr('iap_store_title'),
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  key: const Key('settings_restore_purchases_btn'),
                  onPressed: () async {
                    await BillingService.instance.restorePurchases();
                    if (context.mounted) {
                      final key = BillingService.feedbackKeyFor(
                            BillingService.instance.lastFeedback,
                          ) ??
                          'iap_status_restore_checked';
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(l10n.tr(key))),
                      );
                    }
                  },
                  icon: const Icon(Icons.restore_rounded, size: 18),
                  label: Text(l10n.tr('iap_restore_btn')),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) =>
                            LegalComplianceScreen(gameState: gameState),
                      ),
                    );
                  },
                  icon: const Icon(Icons.verified_user_outlined, size: 18),
                  label: Text(l10n.tr('legal_center_title')),
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: () {
                      showDialog<void>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          backgroundColor: AppColors.surface,
                          title: Text(l10n.tr('settings_privacy_btn')),
                          content: Text(
                            l10n.tr('settings_privacy_body'),
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              height: 1.45,
                            ),
                          ),
                          actions: [
                            ElevatedButton(
                              onPressed: () => Navigator.of(ctx).pop(),
                              child: const Text('OK'),
                            ),
                          ],
                        ),
                      );
                    },
                    icon: const Icon(Icons.privacy_tip_outlined, size: 18),
                    label: Text(l10n.tr('settings_privacy_btn')),
                  ),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final shown =
                          await AdService.instance.showPrivacyOptionsForm();
                      if (!shown && context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(l10n.tr('settings_consent_not_req')),
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.gpp_good_outlined, size: 18),
                    label: Text(l10n.tr('settings_manage_consent')),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Kuralgames Studio Credit & About Card
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.surfaceElevated,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.teal.withValues(alpha: 0.45)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.asset(
                      'assets/icon/app_icon.png',
                      width: 48,
                      height: 48,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.tr('settings_about_title'),
                          style: const TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          l10n.tr('developed_by'),
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.teal,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                l10n.tr('settings_about_body'),
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppColors.textSecondary,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                l10n.tr('settings_version'),
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 11,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Reset progress button
        OutlinedButton.icon(
          onPressed: () async {
            final ok = await showDialog<bool>(
              context: context,
              builder: (ctx) => AlertDialog(
                backgroundColor: AppColors.surface,
                title: Text(l10n.tr('settings_reset_progress')),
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
              await gameState.resetAllProgress();
              if (FirebaseCloudService.instance.isSignedIn) {
                await FirebaseCloudService.instance.deleteCloudUserData();
              }
            }
          },
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.coral,
            side: BorderSide(color: AppColors.coral.withValues(alpha: 0.5)),
          ),
          icon: const Icon(Icons.restart_alt_rounded, size: 18),
          label: Text(l10n.tr('settings_reset_progress')),
        ),
      ],
    );
  }
}
