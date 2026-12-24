import 'package:flutter/foundation.dart';

/// Product catalog specification for Google Play Billing (IAP & Subscriptions).
class BillingProductSpec {
  final String id;
  final String titleKey;
  final String descKey;
  final String? badgeKey;
  final String fallbackPrice;
  final bool isConsumable;
  final bool isSubscription;
  final int coinsReward;

  const BillingProductSpec({
    required this.id,
    required this.titleKey,
    required this.descKey,
    this.badgeKey,
    required this.fallbackPrice,
    required this.isConsumable,
    required this.isSubscription,
    this.coinsReward = 0,
  });
}

/// Canonical Google Play Store SKU IDs for NeuroPulse Lab (com.kuralgames.neuropulselab).
/// Configure these exact Product IDs in Google Play Console → Monetize → Products / Subscriptions.
class BillingConfig {
  static const String removeAdsForeverId = 'remove_ads_forever';
  static const String proMonthlyId = 'neuropulse_pro_monthly';
  static const String proYearlyId = 'neuropulse_pro_yearly';
  static const String coinsPack500Id = 'np_coins_500';
  static const String coinsPack2000Id = 'np_coins_2000';

  static const String manageSubscriptionsUrl =
      'https://play.google.com/store/account/subscriptions';

  static const List<BillingProductSpec> catalog = [
    BillingProductSpec(
      id: proYearlyId,
      titleKey: 'iap_pro_yearly_t',
      descKey: 'iap_pro_yearly_d',
      badgeKey: 'iap_badge_best_value',
      fallbackPrice: '\$19.99 / yr',
      isConsumable: false,
      isSubscription: true,
    ),
    BillingProductSpec(
      id: proMonthlyId,
      titleKey: 'iap_pro_monthly_t',
      descKey: 'iap_pro_monthly_d',
      badgeKey: 'iap_badge_flexible',
      fallbackPrice: '\$2.99 / mo',
      isConsumable: false,
      isSubscription: true,
    ),
    BillingProductSpec(
      id: removeAdsForeverId,
      titleKey: 'iap_remove_ads_t',
      descKey: 'iap_remove_ads_d',
      badgeKey: 'iap_badge_onetime',
      fallbackPrice: '\$4.99',
      isConsumable: false,
      isSubscription: false,
    ),
    BillingProductSpec(
      id: coinsPack500Id,
      titleKey: 'iap_coins_500_t',
      descKey: 'iap_coins_500_d',
      fallbackPrice: '\$1.99',
      isConsumable: true,
      isSubscription: false,
      coinsReward: 500,
    ),
    BillingProductSpec(
      id: coinsPack2000Id,
      titleKey: 'iap_coins_2000_t',
      descKey: 'iap_coins_2000_d',
      badgeKey: 'iap_badge_bonus',
      fallbackPrice: '\$4.99',
      isConsumable: true,
      isSubscription: false,
      coinsReward: 2000,
    ),
  ];

  static Set<String> get allProductIds => catalog.map((e) => e.id).toSet();

  static BillingProductSpec? specById(String id) {
    for (final spec in catalog) {
      if (spec.id == id) return spec;
    }
    return null;
  }

  static bool get isPlayBillingSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);
}
