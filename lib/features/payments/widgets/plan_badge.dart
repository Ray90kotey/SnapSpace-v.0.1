import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/subscription_plan.dart';
import '../providers/subscription_provider.dart';
import '../../../core/theme/app_theme.dart';

class PlanBadge extends ConsumerWidget {
  const PlanBadge({super.key, this.small = false});
  final bool small;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plan = ref.watch(currentPlanProvider).value ?? SnapPlan.free;
    if (plan == SnapPlan.free) return const SizedBox.shrink();

    final isPro = plan == SnapPlan.pro;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: small ? 6 : 8,
        vertical: small ? 2 : 3,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isPro
              ? [const Color(0xFF1D9E75), const Color(0xFF0F6E56)]
              : [AppColors.primary, AppColors.primaryDark],
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isPro ? Icons.workspace_premium : Icons.star_rounded,
            color: Colors.white,
            size: small ? 10 : 12,
          ),
          const SizedBox(width: 3),
          Text(
            plan.displayName,
            style: TextStyle(
              color: Colors.white,
              fontSize: small ? 10 : 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
