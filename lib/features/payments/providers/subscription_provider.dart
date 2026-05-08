import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import '../models/subscription_plan.dart';
import '../services/revenuecat_service.dart';
import '../repositories/subscription_repository.dart';
import '../../auth/providers/auth_provider.dart';

// ── Repository ──────────────────────────────────────────────────────────

final subscriptionRepositoryProvider =
    Provider<SubscriptionRepository>((ref) => SubscriptionRepository());

// ── Current plan (live stream from RevenueCat) ───────────────────────────

final currentPlanProvider = StreamProvider<SnapPlan>((ref) async* {
  final user = ref.watch(authStateProvider).value;
  if (user == null) {
    yield SnapPlan.free;
    return;
  }

  final rc = RevenueCatService.instance;
  final repo = ref.read(subscriptionRepositoryProvider);

  // Emit cached value immediately for instant UI
  yield await repo.fetchCachedPlan(user.uid);

  // Then stream live updates
  await for (final info in rc.customerInfoStream) {
    final plan = rc.planFromCustomerInfo(info);

    // Determine expiry from the active entitlement
    DateTime? expiresAt;
    final ent = info.entitlements.active[SnapEntitlements.pro] ??
        info.entitlements.active[SnapEntitlements.creator];
    if (ent?.expirationDate != null) {
      expiresAt = DateTime.tryParse(ent!.expirationDate!);
    }

    // Mirror to Firestore for server-side verification
    await repo.syncPlan(uid: user.uid, plan: plan, expiresAt: expiresAt);

    yield plan;
  }
});

// ── Available offerings from RevenueCat ─────────────────────────────────

final offeringsProvider = FutureProvider<Offerings?>((ref) async {
  return RevenueCatService.instance.getOfferings();
});

// ── Customer info (snapshot) ─────────────────────────────────────────────

final customerInfoProvider = FutureProvider<CustomerInfo?>((ref) async {
  try {
    return await RevenueCatService.instance.getCustomerInfo();
  } catch (_) {
    return null;
  }
});

// ── Convenience selectors ────────────────────────────────────────────────

/// True if the user has at least Creator plan
final isCreatorOrProProvider = Provider<bool>((ref) {
  final plan = ref.watch(currentPlanProvider).value ?? SnapPlan.free;
  return plan != SnapPlan.free;
});

/// True if the user has Pro plan
final isProProvider = Provider<bool>((ref) {
  final plan = ref.watch(currentPlanProvider).value ?? SnapPlan.free;
  return plan == SnapPlan.pro;
});

// ── Purchase notifier ────────────────────────────────────────────────────

class PurchaseState {
  const PurchaseState({
    this.isLoading = false,
    this.error,
    this.successMessage,
  });

  final bool isLoading;
  final String? error;
  final String? successMessage;

  PurchaseState copyWith({
    bool? isLoading,
    String? error,
    String? successMessage,
  }) {
    return PurchaseState(
      isLoading: isLoading ?? this.isLoading,
      error: error,
      successMessage: successMessage,
    );
  }
}

class PurchaseNotifier extends StateNotifier<PurchaseState> {
  PurchaseNotifier() : super(const PurchaseState());

  final _rc = RevenueCatService.instance;

  Future<bool> purchasePackage(Package package) async {
    state = state.copyWith(isLoading: true);
    try {
      await _rc.purchasePackage(package);
      state = const PurchaseState(successMessage: 'Subscription activated!');
      return true;
    } on PurchasesErrorCode catch (e) {
      if (e == PurchasesErrorCode.purchaseCancelledError) {
        state = const PurchaseState(); // user cancelled — no error shown
      } else {
        state = PurchaseState(error: _friendlyError(e));
      }
      return false;
    } catch (e) {
      state = PurchaseState(error: 'Purchase failed. Please try again.');
      return false;
    }
  }

  Future<bool> restorePurchases() async {
    state = state.copyWith(isLoading: true);
    try {
      final info = await _rc.restorePurchases();
      final plan = _rc.planFromCustomerInfo(info);
      if (plan != SnapPlan.free) {
        state = const PurchaseState(successMessage: 'Purchases restored!');
        return true;
      } else {
        state = const PurchaseState(error: 'No active subscriptions found.');
        return false;
      }
    } catch (_) {
      state = const PurchaseState(error: 'Restore failed. Please try again.');
      return false;
    }
  }

  Future<bool> purchaseConsumable(String productId) async {
    state = state.copyWith(isLoading: true);
    try {
      await _rc.purchaseProduct(productId);
      state = const PurchaseState(successMessage: 'Purchase complete!');
      return true;
    } on PurchasesErrorCode catch (e) {
      if (e == PurchasesErrorCode.purchaseCancelledError) {
        state = const PurchaseState();
      } else {
        state = PurchaseState(error: _friendlyError(e));
      }
      return false;
    } catch (_) {
      state = const PurchaseState(error: 'Purchase failed.');
      return false;
    }
  }

  void clearState() => state = const PurchaseState();

  String _friendlyError(PurchasesErrorCode code) {
    switch (code) {
      case PurchasesErrorCode.networkError:
        return 'No internet connection. Check your network and try again.';
      case PurchasesErrorCode.purchaseNotAllowedError:
        return 'Purchases are not allowed on this device.';
      case PurchasesErrorCode.paymentPendingError:
        return 'Payment is pending. Check your payment method.';
      case PurchasesErrorCode.productAlreadyPurchasedError:
        return 'You already have this subscription.';
      default:
        return 'Something went wrong. Please try again.';
    }
  }
}

final purchaseNotifierProvider =
    StateNotifierProvider<PurchaseNotifier, PurchaseState>((ref) {
  return PurchaseNotifier();
});
