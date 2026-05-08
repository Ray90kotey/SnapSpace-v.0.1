import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/subscription_plan.dart';
import '../../../core/constants/app_constants.dart';

/// Mirrors the active plan to Firestore so backend/security rules
/// can gate features without trusting the client.
class SubscriptionRepository {
  SubscriptionRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  DocumentReference _userDoc(String uid) =>
      _firestore.collection(AppConstants.usersCollection).doc(uid);

  /// Write the current plan + expiry to the user document.
  /// Called every time CustomerInfo updates.
  Future<void> syncPlan({
    required String uid,
    required SnapPlan plan,
    DateTime? expiresAt,
  }) async {
    await _userDoc(uid).update({
      'plan': plan.name,
      'planExpiresAt':
          expiresAt != null ? Timestamp.fromDate(expiresAt) : null,
      'planUpdatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Read the cached plan from Firestore (used for offline fallback).
  Future<SnapPlan> fetchCachedPlan(String uid) async {
    final doc = await _userDoc(uid).get();
    final data = doc.data() as Map<String, dynamic>?;
    if (data == null) return SnapPlan.free;
    final planName = data['plan'] as String?;
    return SnapPlan.values.firstWhere(
      (p) => p.name == planName,
      orElse: () => SnapPlan.free,
    );
  }

  /// Record a consumable purchase in Firestore for audit trail.
  Future<void> recordConsumablePurchase({
    required String uid,
    required String productId,
    required String transactionId,
  }) async {
    await _firestore
        .collection(AppConstants.usersCollection)
        .doc(uid)
        .collection('purchases')
        .add({
      'productId': productId,
      'transactionId': transactionId,
      'purchasedAt': FieldValue.serverTimestamp(),
    });
  }
}
