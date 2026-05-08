import 'dart:io';
import 'dart:ui';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/loading_indicator.dart';
import '../../../../core/widgets/snap_space_card.dart';
import '../models/subscription_plan.dart';
import '../providers/subscription_provider.dart';

class SubscriptionManageScreen extends ConsumerWidget {
  const SubscriptionManageScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final planAsync = ref.watch(currentPlanProvider);
    final purchaseState = ref.watch(purchaseNotifierProvider);

    return Theme(
      data: AppTheme.dark,
      child: Scaffold(
        backgroundColor: AppColors.darkBg,
        body: Stack(
          children: [
            // Ambient glows
            Positioned(
              top: -100,
              right: -80,
              child: Container(
                width: 280,
                height: 280,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.secondary.withOpacity(0.15),
                ),
              ),
            ),
            Positioned(
              bottom: 0,
              left: -60,
              child: Container(
                width: 200,
                height: 200,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.primary.withOpacity(0.12),
                ),
              ),
            ),

            SafeArea(
              child: Column(
                children: [
                  // AppBar
                  Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 4),
                    child: Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.arrow_back_ios_new_rounded,
                              color: Colors.white70),
                          onPressed: () => context.pop(),
                        ),
                        const Expanded(
                          child: Text(
                            'Subscription',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                              letterSpacing: -0.3,
                            ),
                          ),
                        ),
                        const SizedBox(width: 48), // balance icon
                      ],
                    ),
                  ),

                  Expanded(
                    child: planAsync.when(
                      loading: () =>
                          const AppLoadingIndicator(),
                      error: (e, _) =>
                          AppErrorView(message: e.toString()),
                      data: (plan) => _Body(
                        plan: plan,
                        purchaseIsLoading: purchaseState.isLoading,
                        purchaseError: purchaseState.error,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({
    required this.plan,
    required this.purchaseIsLoading,
    this.purchaseError,
  });

  final SnapPlan plan;
  final bool purchaseIsLoading;
  final String? purchaseError;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        children: [
          const SizedBox(height: 12),

          // ── Hero card centred ─────────────────────────────────────────
          Center(
            child: SnapSpaceCard(
              title: plan.displayName,
              subtitle: plan == SnapPlan.free
                  ? 'Free plan'
                  : 'Active',
              tag: 'SnapSpace',
              year: '2025',
              width: 220,
              height: 320,
              isSelected: true,
              accentColor: plan == SnapPlan.pro
                  ? const Color(0xFF1D9E75)
                  : plan == SnapPlan.creator
                      ? AppColors.secondary
                      : AppColors.textSecondary,
              orbColor1: plan == SnapPlan.pro
                  ? const Color(0xFF1D9E75)
                  : plan == SnapPlan.creator
                      ? AppColors.secondary
                      : AppColors.textHint,
              orbColor2: plan == SnapPlan.pro
                  ? AppColors.primary
                  : AppColors.accent,
            ),
          ),
          const SizedBox(height: 28),

          // ── Plan status label ─────────────────────────────────────────
          Text(
            plan == SnapPlan.free
                ? 'You are on the free plan'
                : '${plan.displayName} subscription active',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),

          // ── Limits glass card ─────────────────────────────────────────
          _GlassSection(
            title: 'Your limits',
            child: Column(
              children: [
                _LimitRow(
                    icon: Icons.photo_library_outlined,
                    label: 'Spaces',
                    value: plan.maxSpaces >= 999
                        ? 'Unlimited'
                        : plan.maxSpaces.toString()),
                _Divider(),
                _LimitRow(
                    icon: Icons.image_outlined,
                    label: 'Photos / space',
                    value: plan.maxPhotosPerSpace >= 999
                        ? 'Unlimited'
                        : plan.maxPhotosPerSpace.toString()),
                _Divider(),
                _LimitRow(
                    icon: Icons.auto_awesome_outlined,
                    label: 'AI features',
                    value: plan.hasAiCaptions ? 'Included' : 'Locked',
                    highlight: plan.hasAiCaptions),
                _Divider(),
                _LimitRow(
                    icon: Icons.face_outlined,
                    label: 'Face grouping',
                    value: plan.hasFaceGrouping ? 'Included' : 'Pro only',
                    highlight: plan.hasFaceGrouping),
                _Divider(),
                _LimitRow(
                    icon: Icons.movie_outlined,
                    label: 'Highlight reel',
                    value: plan.hasHighlightReel ? 'Included' : 'Pro only',
                    highlight: plan.hasHighlightReel),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // ── Add-ons ───────────────────────────────────────────────────
          _GlassSection(
            title: 'Add-ons',
            child: Column(
              children: ConsumableProduct.all
                  .map((p) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: _AddOnTile(
                          product: p,
                          loading: purchaseIsLoading,
                          onBuy: () async {
                            final ok = await ref
                                .read(purchaseNotifierProvider.notifier)
                                .purchaseConsumable(p.id);
                            if (context.mounted && ok) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('${p.title} purchased!'),
                                  backgroundColor: AppColors.success,
                                ),
                              );
                            }
                          },
                        ),
                      ))
                  .toList(),
            ),
          ),
          const SizedBox(height: 20),

          // ── Upgrade CTA ───────────────────────────────────────────────
          if (plan == SnapPlan.free)
            _GradientButton(
              label: 'Upgrade plan',
              gradient: AppColors.brandGradient,
              onTap: () => context.push('/paywall'),
            ),
          if (plan == SnapPlan.creator)
            _GradientButton(
              label: 'Upgrade to Pro',
              gradient: AppColors.proGradient,
              onTap: () =>
                  context.push('/paywall', extra: {'highlight': 'pro'}),
            ),

          const SizedBox(height: 12),

          // ── Manage in store ───────────────────────────────────────────
          if (plan != SnapPlan.free && !kIsWeb)
            TextButton.icon(
              icon: Icon(
                !kIsWeb && Platform.isIOS
                    ? Icons.apple
                    : Icons.android,
                size: 16,
                color: Colors.white54,
              ),
              label: Text(
                !kIsWeb && Platform.isIOS
                    ? 'Manage in App Store'
                    : 'Manage in Google Play',
                style: const TextStyle(
                    color: Colors.white54, fontSize: 13),
              ),
              onPressed: () async {
                final url = !kIsWeb && Platform.isIOS
                    ? 'https://apps.apple.com/account/subscriptions'
                    : 'https://play.google.com/store/account/subscriptions';
                await launchUrl(Uri.parse(url),
                    mode: LaunchMode.externalApplication);
              },
            ),

          // ── Restore ───────────────────────────────────────────────────
          TextButton(
            onPressed: purchaseIsLoading
                ? null
                : () async {
                    final ok = await ref
                        .read(purchaseNotifierProvider.notifier)
                        .restorePurchases();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        content: Text(
                            ok ? 'Purchases restored!' : 'Nothing to restore.'),
                        backgroundColor:
                            ok ? AppColors.success : AppColors.textSecondary,
                      ));
                    }
                  },
            child: const Text('Restore Purchases',
                style: TextStyle(color: Colors.white38, fontSize: 13)),
          ),

          if (purchaseError != null)
            Text(purchaseError!,
                style: const TextStyle(
                    color: AppColors.error, fontSize: 12)),

          const SizedBox(height: 32),
        ],
      ),
    );
  }
}

// ── Helpers ────────────────────────────────────────────────────────────────

class _GlassSection extends StatelessWidget {
  const _GlassSection({required this.title, required this.child});
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.07),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withOpacity(0.12)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title.toUpperCase(),
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: Colors.white38,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 12),
              child,
            ],
          ),
        ),
      ),
    );
  }
}

class _LimitRow extends StatelessWidget {
  const _LimitRow({
    required this.icon,
    required this.label,
    required this.value,
    this.highlight = false,
  });
  final IconData icon;
  final String label;
  final String value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        children: [
          Icon(icon, size: 18, color: Colors.white38),
          const SizedBox(width: 10),
          Expanded(
            child: Text(label,
                style: const TextStyle(
                    color: Colors.white70, fontSize: 13)),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: highlight ? AppColors.success : Colors.white38,
            ),
          ),
        ],
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      Divider(color: Colors.white.withOpacity(0.08), height: 1);
}

class _AddOnTile extends StatelessWidget {
  const _AddOnTile({
    required this.product,
    required this.loading,
    required this.onBuy,
  });
  final ConsumableProduct product;
  final bool loading;
  final VoidCallback onBuy;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(product.title,
                  style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Colors.white)),
              Text(product.description,
                  style: const TextStyle(
                      fontSize: 12, color: Colors.white38)),
            ],
          ),
        ),
        GestureDetector(
          onTap: loading ? null : onBuy,
          child: Container(
            padding: const EdgeInsets.symmetric(
                horizontal: 14, vertical: 7),
            decoration: BoxDecoration(
              gradient: AppColors.brandGradient,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              product.price,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _GradientButton extends StatelessWidget {
  const _GradientButton({
    required this.label,
    required this.gradient,
    required this.onTap,
  });
  final String label;
  final LinearGradient gradient;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        height: 52,
        decoration: BoxDecoration(
          gradient: gradient,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: AppColors.secondary.withOpacity(0.3),
              blurRadius: 16,
              offset: const Offset(0, 4),
            )
          ],
        ),
        child: Center(
          child: Text(label,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w700)),
        ),
      ),
    );
  }
}
