import 'dart:async';
import 'dart:io';
import 'package:purchases_flutter/purchases_flutter.dart';
import '../models/subscription_plan.dart';

/// All RevenueCat interactions go through this service.
/// API keys are stored here — replace with your real keys after
/// completing the RevenueCat dashboard setup (see SETUP.md).
class RevenueCatService {
  RevenueCatService._();
  static final RevenueCatService instance = RevenueCatService._();

  // ── TODO: Replace with real keys from RevenueCat dashboard ──────────
  // Dashboard → Project settings → API keys
  static const String _appleApiKey = 'appl_REPLACE_WITH_YOUR_KEY';
  static const String _googleApiKey = 'goog_REPLACE_WITH_YOUR_KEY';
  // ─────────────────────────────────────────────────────────────────────

  /// Call this once in main() AFTER Firebase.initializeApp()
  Future<void> initialize({required String userId}) async {
    await Purchases.setLogLevel(LogLevel.info);

    final String apiKey =
        Platform.isIOS ? _appleApiKey : _googleApiKey;

    final config = PurchasesConfiguration(apiKey)
      ..appUserID = userId;

    await Purchases.configure(config);
  }

  /// Update the RevenueCat user ID when auth state changes.
  Future<void> setUserId(String userId) async {
    try {
      await Purchases.logIn(userId);
    } catch (_) {}
  }

  /// Clear user on sign-out (important for shared devices).
  Future<void> logOut() async {
    try {
      await Purchases.logOut();
    } catch (_) {}
  }

  /// Fetch the current customer info (cached + remote).
  Future<CustomerInfo> getCustomerInfo() async {
    return Purchases.getCustomerInfo();
  }

  /// Stream of customer info updates (real-time).
  late final StreamController<CustomerInfo> _customerInfoController =
      StreamController<CustomerInfo>.broadcast(
    onListen: () {
      Purchases.addCustomerInfoUpdateListener(_customerInfoListener);
    },
    onCancel: () {
      Purchases.removeCustomerInfoUpdateListener(_customerInfoListener);
    },
  );

  Stream<CustomerInfo> get customerInfoStream => _customerInfoController.stream;

  void _customerInfoListener(CustomerInfo info) {
    if (!_customerInfoController.isClosed) {
      _customerInfoController.add(info);
    }
  }

  /// Determine the active plan from entitlements.
  SnapPlan planFromCustomerInfo(CustomerInfo info) {
    final entitlements = info.entitlements.active;
    if (entitlements.containsKey(SnapEntitlements.pro)) {
      return SnapPlan.pro;
    }
    if (entitlements.containsKey(SnapEntitlements.creator)) {
      return SnapPlan.creator;
    }
    return SnapPlan.free;
  }

  /// Fetch available offerings from RevenueCat
  /// (configured in RC dashboard → Offerings).
  Future<Offerings?> getOfferings() async {
    try {
      return await Purchases.getOfferings();
    } catch (_) {
      return null;
    }
  }

  /// Purchase a subscription package.
  /// Returns the updated CustomerInfo on success.
  /// Throws [PurchasesErrorCode] on failure.
  Future<CustomerInfo> purchasePackage(Package package) async {
    return Purchases.purchasePackage(package);
  }

  /// Restore purchases (required by App Store guidelines).
  Future<CustomerInfo> restorePurchases() async {
    return Purchases.restorePurchases();
  }

  /// Purchase a consumable product by ID.
  Future<CustomerInfo> purchaseProduct(String productId) async {
    return Purchases.purchaseStoreProduct(
      StoreProduct(productId, '', '', 0, '', ''),
    );
  }
}
