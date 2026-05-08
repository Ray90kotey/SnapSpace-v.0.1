import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../models/subscription_plan.dart';
import '../providers/subscription_provider.dart';
import '../../../core/theme/app_theme.dart';

/// Wrap any feature widget with this to gate it behind a plan.
///
/// Usage:
/// ```dart
/// FeatureGate(
///   requiredPlan: SnapPlan.creator,
///   featureName: 'AI Captions',
///   child: AiCaptionButton(),
/// )
/// ```
class FeatureGate extends ConsumerWidget {
  const FeatureGate({
    super.key,
    required this.requiredPlan,
    required this.child,
    required this.featureName,
    this.lockedWidget,
  });

  final SnapPlan requiredPlan;
  final Widget child;
  final String featureName;

  /// Optional custom widget shown when locked. Defaults to a lock badge.
  final Widget? lockedWidget;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plan = ref.watch(currentPlanProvider).value ?? SnapPlan.free;
    final hasAccess = _hasAccess(plan);

    if (hasAccess) return child;

    return lockedWidget ??
        _DefaultLockedWidget(
          featureName: featureName,
          requiredPlan: requiredPlan,
        );
  }

  bool _hasAccess(SnapPlan userPlan) {
    switch (requiredPlan) {
      case SnapPlan.free:
        return true;
      case SnapPlan.creator:
        return userPlan == SnapPlan.creator || userPlan == SnapPlan.pro;
      case SnapPlan.pro:
        return userPlan == SnapPlan.pro;
    }
  }
}

class _DefaultLockedWidget extends StatelessWidget {
  const _DefaultLockedWidget({
    required this.featureName,
    required this.requiredPlan,
  });

  final String featureName;
  final SnapPlan requiredPlan;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.push('/paywall',
          extra: {'highlight': requiredPlan.name}),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.primary.withOpacity(0.06),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
              color: AppColors.primary.withOpacity(0.2), width: 1),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.lock_outline,
                  color: AppColors.primary, size: 14),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    featureName,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    '${requiredPlan.displayName} plan required',
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Text(
                'Upgrade',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Inline upgrade banner — use at top of a screen that has mixed free/paid
/// content to nudge free users without fully blocking them.
class UpgradeBanner extends ConsumerWidget {
  const UpgradeBanner({
    super.key,
    this.message = 'Upgrade to unlock all features',
    this.targetPlan = SnapPlan.creator,
  });

  final String message;
  final SnapPlan targetPlan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plan = ref.watch(currentPlanProvider).value ?? SnapPlan.free;
    if (plan != SnapPlan.free) return const SizedBox.shrink();

    return GestureDetector(
      onTap: () => context.push('/paywall'),
      child: Container(
        width: double.infinity,
        padding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              AppColors.primary,
              AppColors.secondary,
            ],
          ),
        ),
        child: Row(
          children: [
            const Icon(Icons.star_rounded, color: Colors.white, size: 18),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            const Text(
              'See plans →',
              style: TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
