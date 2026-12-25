import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import '../config/billing_config.dart';
import '../services/sound_service.dart';
import '../state/game_state.dart';

enum BillingFeedbackType {
  none,
  storeUnavailable,
  purchasePending,
  purchaseSuccess,
  purchaseRestored,
  restoreChecked,
  purchaseCancelled,
  purchaseError,
  webPreviewOnly,
}

/// Singleton Google Play Billing service (`in_app_purchase`) managing:
/// - `remove_ads_forever` (non-consumable one-time unlock)
/// - `neuropulse_pro_monthly` & `neuropulse_pro_yearly` (subscriptions)
/// - `np_coins_500` & `np_coins_2000` (consumable NP Coin bundles)
/// Gracefully degrades on Web and headless widget tests without throwing.
class BillingService extends ChangeNotifier {
  BillingService._();
  static final BillingService instance = BillingService._();

  StreamSubscription<List<PurchaseDetails>>? _purchaseSub;
  Timer? _busyTimeout;
  GameState? _gameState;

  bool _initialized = false;
  bool _storeAvailable = false;
  bool _busy = false;
  BillingFeedbackType _lastFeedback = BillingFeedbackType.none;
  String? _lastErrorMessage;
  final Map<String, ProductDetails> _products = {};

  bool get isInitialized => _initialized;
  bool get isStoreAvailable => _storeAvailable;
  bool get isBusy => _busy;
  BillingFeedbackType get lastFeedback => _lastFeedback;
  String? get lastErrorMessage => _lastErrorMessage;
  Map<String, ProductDetails> get products => Map.unmodifiable(_products);

  /// Maps a [BillingFeedbackType] to its exact localized i18n key (or null if none).
  static String? feedbackKeyFor(BillingFeedbackType type) {
    switch (type) {
      case BillingFeedbackType.none:
        return null;
      case BillingFeedbackType.purchasePending:
        return 'iap_status_pending';
      case BillingFeedbackType.purchaseSuccess:
        return 'iap_status_success';
      case BillingFeedbackType.purchaseRestored:
        return 'iap_status_restored';
      case BillingFeedbackType.restoreChecked:
        return 'iap_status_restore_checked';
      case BillingFeedbackType.purchaseCancelled:
        return 'iap_status_cancelled';
      case BillingFeedbackType.webPreviewOnly:
        return 'iap_status_web_only';
      case BillingFeedbackType.storeUnavailable:
        return 'iap_status_unavailable';
      case BillingFeedbackType.purchaseError:
        return 'iap_status_error';
    }
  }

  bool get _isTestEnvironment {
    try {
      return ServicesBinding.instance.runtimeType.toString().contains('Test');
    } catch (_) {
      return false;
    }
  }

  /// Returns live localized Play Store price (e.g. "₺149,99" / "$4.99") when loaded,
  /// falling back to catalog display pricing on Web or when offline.
  String localizedPriceFor(String productId) {
    final live = _products[productId];
    if (live != null && live.price.isNotEmpty) {
      return live.price;
    }
    return BillingConfig.specById(productId)?.fallbackPrice ?? '';
  }

  void clearFeedback() {
    if (_lastFeedback != BillingFeedbackType.none || _lastErrorMessage != null) {
      _lastFeedback = BillingFeedbackType.none;
      _lastErrorMessage = null;
      notifyListeners();
    }
  }

  void _startBusyWatchdog() {
    _busyTimeout?.cancel();
    _busyTimeout = Timer(const Duration(seconds: 30), () {
      if (_busy) {
        _busy = false;
        notifyListeners();
      }
    });
  }

  void _clearBusy() {
    _busyTimeout?.cancel();
    _busyTimeout = null;
    _busy = false;
  }

  Future<void> initialize(GameState gameState) async {
    _gameState = gameState;
    if (_initialized) return;
    _initialized = true;

    if (!BillingConfig.isPlayBillingSupported || _isTestEnvironment) {
      _storeAvailable = false;
      notifyListeners();
      return;
    }

    try {
      final available = await InAppPurchase.instance.isAvailable();
      _storeAvailable = available;
      if (!available) {
        notifyListeners();
        return;
      }

      _purchaseSub?.cancel();
      _purchaseSub = InAppPurchase.instance.purchaseStream.listen(
        _handlePurchaseUpdates,
        onDone: () => _purchaseSub?.cancel(),
        onError: (Object error) {
          debugPrint('BillingService stream error: $error');
          _clearBusy();
          _setFeedback(BillingFeedbackType.purchaseError, error.toString());
        },
      );

      await _loadCatalog();
    } catch (e) {
      debugPrint('BillingService init warning: $e');
      _storeAvailable = false;
    }
    notifyListeners();
  }

  Future<void> _loadCatalog() async {
    if (!_storeAvailable) return;
    try {
      final response = await InAppPurchase.instance
          .queryProductDetails(BillingConfig.allProductIds);
      _products.clear();
      for (final p in response.productDetails) {
        _products[p.id] = p;
      }
      if (response.notFoundIDs.isNotEmpty) {
        debugPrint(
          'BillingService products not yet configured in Play Console: ${response.notFoundIDs}',
        );
      }
      notifyListeners();
    } catch (e) {
      debugPrint('BillingService catalog query warning: $e');
    }
  }

  /// Launches Google Play Billing sheet for [productId].
  Future<bool> purchaseProduct(String productId) async {
    if (_busy) return false;
    if (!BillingConfig.isPlayBillingSupported) {
      _setFeedback(BillingFeedbackType.webPreviewOnly);
      return false;
    }
    if (!_storeAvailable) {
      _setFeedback(BillingFeedbackType.storeUnavailable);
      return false;
    }

    final spec = BillingConfig.specById(productId);
    if (spec == null) return false;

    if (!_products.containsKey(productId)) {
      await _loadCatalog();
    }
    final details = _products[productId];
    if (details == null) {
      _setFeedback(BillingFeedbackType.storeUnavailable);
      return false;
    }

    _busy = true;
    _startBusyWatchdog();
    _lastFeedback = BillingFeedbackType.purchasePending;
    _lastErrorMessage = null;
    notifyListeners();

    try {
      final param = PurchaseParam(productDetails: details);
      final started = spec.isConsumable
          ? await InAppPurchase.instance.buyConsumable(purchaseParam: param)
          : await InAppPurchase.instance.buyNonConsumable(purchaseParam: param);
      if (!started) {
        _clearBusy();
        _setFeedback(BillingFeedbackType.purchaseError);
      }
      return started;
    } catch (e) {
      _clearBusy();
      _setFeedback(BillingFeedbackType.purchaseError, e.toString());
      return false;
    }
  }

  /// Restores previously purchased Remove Ads / Pro Subscription items from Google Play.
  Future<void> restorePurchases() async {
    if (_busy) return;
    if (!BillingConfig.isPlayBillingSupported) {
      _setFeedback(BillingFeedbackType.webPreviewOnly);
      return;
    }
    if (!_storeAvailable) {
      _setFeedback(BillingFeedbackType.storeUnavailable);
      return;
    }
    _busy = true;
    _startBusyWatchdog();
    _lastFeedback = BillingFeedbackType.none;
    _lastErrorMessage = null;
    notifyListeners();
    try {
      await InAppPurchase.instance.restorePurchases();
      if (_lastFeedback == BillingFeedbackType.none) {
        _lastFeedback = BillingFeedbackType.restoreChecked;
      }
    } catch (e) {
      _setFeedback(BillingFeedbackType.purchaseError, e.toString());
    } finally {
      _clearBusy();
      notifyListeners();
    }
  }

  Future<void> _handlePurchaseUpdates(List<PurchaseDetails> updates) async {
    for (final purchase in updates) {
      switch (purchase.status) {
        case PurchaseStatus.pending:
          _busy = true;
          _startBusyWatchdog();
          _setFeedback(BillingFeedbackType.purchasePending);
        case PurchaseStatus.canceled:
          _clearBusy();
          _setFeedback(BillingFeedbackType.purchaseCancelled);
        case PurchaseStatus.error:
          _clearBusy();
          _setFeedback(
            BillingFeedbackType.purchaseError,
            purchase.error?.message,
          );
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          await _deliverProduct(purchase);
          _clearBusy();
          _setFeedback(
            purchase.status == PurchaseStatus.restored
                ? BillingFeedbackType.purchaseRestored
                : BillingFeedbackType.purchaseSuccess,
          );
      }

      if (purchase.pendingCompletePurchase) {
        try {
          await InAppPurchase.instance.completePurchase(purchase);
        } catch (e) {
          debugPrint('BillingService completePurchase warning: $e');
        }
      }
    }
  }

  /// Delivers verified entitlement or consumable NP Coins into [GameState].
  @visibleForTesting
  Future<bool> deliverPurchaseForTest({
    required String productId,
    String? transactionId,
    GameState? targetState,
  }) async {
    final state = targetState ?? _gameState;
    if (state == null) return false;
    return _applyEntitlementToState(
      state: state,
      productId: productId,
      transactionId: transactionId,
    );
  }

  Future<void> _deliverProduct(PurchaseDetails purchase) async {
    final state = _gameState;
    if (state == null) return;
    final delivered = await _applyEntitlementToState(
      state: state,
      productId: purchase.productID,
      transactionId: purchase.purchaseID,
    );
    if (delivered) {
      SoundService.instance.playVictory();
    }
  }

  Future<bool> _applyEntitlementToState({
    required GameState state,
    required String productId,
    String? transactionId,
  }) async {
    if (productId == BillingConfig.removeAdsForeverId) {
      await state.applyRemoveAdsEntitlement();
      return true;
    }
    if (productId == BillingConfig.proMonthlyId ||
        productId == BillingConfig.proYearlyId) {
      await state.applyProSubscriptionEntitlement(productId);
      return true;
    }
    final spec = BillingConfig.specById(productId);
    if (spec != null && spec.isConsumable && spec.coinsReward > 0) {
      return state.grantPurchasedCoinPack(
        productId: productId,
        coins: spec.coinsReward,
        transactionId: transactionId,
      );
    }
    return false;
  }

  void _setFeedback(BillingFeedbackType type, [String? error]) {
    _lastFeedback = type;
    _lastErrorMessage = error;
    notifyListeners();
  }

  @override
  void dispose() {
    _busyTimeout?.cancel();
    _purchaseSub?.cancel();
    super.dispose();
  }
}
