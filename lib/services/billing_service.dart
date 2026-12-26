import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/billing_client_wrappers.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';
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
/// - `neuropulse_pro_monthly` & `neuropulse_pro_yearly` (subscriptions with plan proration)
/// - `np_coins_500` & `np_coins_2000` (consumable NP Coin bundles with safe consumption)
/// Gracefully degrades on Web and headless widget tests without throwing.
class BillingService extends ChangeNotifier {
  BillingService._();
  static final BillingService instance = BillingService._();

  StreamSubscription<List<PurchaseDetails>>? _purchaseSub;
  Timer? _busyTimeout;
  Future<void>? _initInFlight;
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

  bool get _isAndroidBilling =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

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

  Future<void> initialize(GameState gameState) {
    _gameState = gameState;
    if (_initialized && _storeAvailable) return Future.value();
    return _initInFlight ??= _runInitialize();
  }

  Future<void> _runInitialize() async {
    try {
      if (!BillingConfig.isPlayBillingSupported || _isTestEnvironment) {
        _initialized = true;
        _storeAvailable = false;
        notifyListeners();
        return;
      }

      final available = await InAppPurchase.instance.isAvailable();
      _storeAvailable = available;
      if (!available) {
        // Keep _initialized false so ProStoreSheet can retry once Play Store recovers.
        _initialized = false;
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

      _initialized = true;
      await _loadCatalog();
      if (_isAndroidBilling) {
        await _reconcileAndroidPastPurchases(emitFeedback: false);
      }
    } catch (e) {
      debugPrint('BillingService init warning: $e');
      _storeAvailable = false;
      _initialized = false;
    } finally {
      _initInFlight = null;
      notifyListeners();
    }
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

  /// Queries Google Play directly on Android to:
  /// 1. Deliver any verified paid entitlements or unconsumed coin packs,
  /// 2. Revoke expired/cancelled/refunded Pro subscriptions cleanly.
  Future<GooglePlayPurchaseDetails?> _findActiveAndroidSubscription() async {
    if (!_isAndroidBilling || !_storeAvailable) return null;
    try {
      final androidAddition = InAppPurchase.instance
          .getPlatformAddition<InAppPurchaseAndroidPlatformAddition>();
      final past = await androidAddition.queryPastPurchases();
      if (past.error != null) return null;
      for (final p in past.pastPurchases) {
        if (p.billingClientPurchase.purchaseState ==
                PurchaseStateWrapper.purchased &&
            (p.productID == BillingConfig.proMonthlyId ||
                p.productID == BillingConfig.proYearlyId)) {
          return p;
        }
      }
    } catch (e) {
      debugPrint('BillingService active sub query warning: $e');
    }
    return null;
  }

  Future<bool> _reconcileAndroidPastPurchases({
    required bool emitFeedback,
  }) async {
    final state = _gameState;
    if (state == null || !_isAndroidBilling || !_storeAvailable) return false;
    try {
      final androidAddition = InAppPurchase.instance
          .getPlatformAddition<InAppPurchaseAndroidPlatformAddition>();
      final response = await androidAddition.queryPastPurchases();
      if (response.error != null) {
        if (emitFeedback) {
          _setFeedback(
            BillingFeedbackType.purchaseError,
            response.error?.message,
          );
        }
        return false;
      }

      bool restoredAny = false;
      bool hasActivePro = false;

      for (final purchase in response.pastPurchases) {
        if (purchase.billingClientPurchase.purchaseState !=
            PurchaseStateWrapper.purchased) {
          continue; // Never grant unpaid/pending purchases
        }
        final pid = purchase.productID;
        if (pid == BillingConfig.proMonthlyId ||
            pid == BillingConfig.proYearlyId) {
          hasActivePro = true;
        }
        final delivered = await _applyEntitlementToState(
          state: state,
          productId: pid,
          transactionId: purchase.purchaseID,
        );
        if (delivered) {
          restoredAny = true;
        }
        await _finalizeAndroidPurchase(purchase);
      }

      // Revoke expired/cancelled/refunded Pro subscription when Play confirms none active
      if (!hasActivePro && state.isProSubscriber) {
        await state.revokeProSubscriptionEntitlement();
      }

      if (emitFeedback) {
        if (restoredAny) {
          SoundService.instance.playVictory();
          _setFeedback(BillingFeedbackType.purchaseRestored);
        } else {
          _setFeedback(BillingFeedbackType.restoreChecked);
        }
      }
      return restoredAny;
    } catch (e) {
      debugPrint('BillingService reconcile warning: $e');
      if (emitFeedback) {
        _setFeedback(BillingFeedbackType.purchaseError, e.toString());
      }
      return false;
    }
  }

  Future<void> _finalizeAndroidPurchase(PurchaseDetails purchase) async {
    final spec = BillingConfig.specById(purchase.productID);
    if (spec == null) return;
    if (spec.isConsumable &&
        _isAndroidBilling &&
        purchase is GooglePlayPurchaseDetails) {
      try {
        final androidAddition = InAppPurchase.instance
            .getPlatformAddition<InAppPurchaseAndroidPlatformAddition>();
        await androidAddition.consumePurchase(purchase);
      } catch (e) {
        debugPrint('BillingService consumePurchase warning: $e');
      }
      return;
    }
    if (purchase.pendingCompletePurchase) {
      try {
        await InAppPurchase.instance.completePurchase(purchase);
      } catch (e) {
        debugPrint('BillingService completePurchase warning: $e');
      }
    }
  }

  /// Launches Google Play Billing sheet for [productId].
  Future<bool> purchaseProduct(String productId) async {
    if (_busy) return false;
    if (!BillingConfig.isPlayBillingSupported) {
      _setFeedback(BillingFeedbackType.webPreviewOnly);
      return false;
    }
    if (!_storeAvailable && _gameState != null) {
      await initialize(_gameState!);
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
      PurchaseParam param = PurchaseParam(productDetails: details);
      if (spec.isSubscription && _isAndroidBilling) {
        final oldSub = await _findActiveAndroidSubscription();
        if (oldSub != null && oldSub.productID != productId) {
          param = GooglePlayPurchaseParam(
            productDetails: details,
            changeSubscriptionParam: ChangeSubscriptionParam(
              oldPurchaseDetails: oldSub,
              replacementMode: ReplacementMode.withTimeProration,
            ),
          );
        }
      }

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
    if (!_storeAvailable && _gameState != null) {
      await initialize(_gameState!);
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
      if (_isAndroidBilling) {
        await _reconcileAndroidPastPurchases(emitFeedback: true);
      } else {
        await InAppPurchase.instance.restorePurchases();
        if (_lastFeedback == BillingFeedbackType.none) {
          _lastFeedback = BillingFeedbackType.restoreChecked;
        }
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
      if (purchase is GooglePlayPurchaseDetails &&
          purchase.billingClientPurchase.purchaseState ==
              PurchaseStateWrapper.pending) {
        _busy = true;
        _startBusyWatchdog();
        _setFeedback(BillingFeedbackType.purchasePending);
        continue;
      }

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
          if (purchase.productID.isEmpty) {
            _clearBusy();
            continue;
          }
          final delivered = await _deliverProduct(purchase);
          await _finalizeAndroidPurchase(purchase);
          _clearBusy();
          if (delivered) {
            _setFeedback(
              purchase.status == PurchaseStatus.restored
                  ? BillingFeedbackType.purchaseRestored
                  : BillingFeedbackType.purchaseSuccess,
            );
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

  Future<bool> _deliverProduct(PurchaseDetails purchase) async {
    final state = _gameState;
    if (state == null) return false;
    final delivered = await _applyEntitlementToState(
      state: state,
      productId: purchase.productID,
      transactionId: purchase.purchaseID,
    );
    if (delivered) {
      SoundService.instance.playVictory();
    }
    return delivered;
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
