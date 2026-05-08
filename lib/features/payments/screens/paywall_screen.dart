import 'dart:ui';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/snap_space_card.dart';
import '../models/subscription_plan.dart';
import '../providers/subscription_provider.dart';

class PaywallScreen extends ConsumerStatefulWidget {
  const PaywallScreen({super.key, this.highlightPlan});
  final String? highlightPlan;

  @override
  ConsumerState<PaywallScreen> createState() => _PaywallScreenState();
}

class _PaywallScreenState extends ConsumerState<PaywallScreen>
    with SingleTickerProviderStateMixin {
  bool _isAnnual = true;
  SnapPlan _selected = SnapPlan.creator;
  late AnimationController _fadeCtrl;
  late Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    if (widget.highlightPlan == 'pro') _selected = SnapPlan.pro;
    _fadeCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 600));
    _fade = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeOut);
    _fadeCtrl.forward();
  }

  @override
  void dispose() {
    _fadeCtrl.dispose();
    super.dispose();
  }

  Future<void> _purchase() async {
    if (kIsWeb) {
      _showWebBillingNote();
      return;
    }
    final offerings = ref.read(offeringsProvider).value;
    final current = offerings?.current;
    if (current == null) {
      _snack('Store unavailable. Try again later.', error: true);
      return;
    }

    Package? pkg;
    if (_selected == SnapPlan.creator) {
      pkg = _isAnnual ? current.annual : current.monthly;
    } else {
      pkg = current.availablePackages.firstWhere(
        (p) => p.storeProduct.identifier
            .contains(_isAnnual ? 'pro_annual' : 'pro_monthly'),
        orElse: () => current.availablePackages.first,
      );
    }
    if (pkg == null) return;

    final ok = await ref
        .read(purchaseNotifierProvider.notifier)
        .purchasePackage(pkg);
    if (ok && mounted) {
      _snack('${_selected.displayName} plan activated! 🎉');
      context.pop();
    }
  }

  Future<void> _restore() async {
    if (kIsWeb) { _showWebBillingNote(); return; }
    final ok = await ref
        .read(purchaseNotifierProvider.notifier)
        .restorePurchases();
    _snack(ok ? 'Purchases restored!' : 'No active subscriptions found.',
        error: !ok);
    if (ok && mounted) context.pop();
  }

  void _snack(String msg, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor:
          error ? AppColors.error : AppColors.success,
    ));
  }

  void _showWebBillingNote() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.darkSurface,
        title: const Text('Subscriptions',
            style: TextStyle(color: Colors.white)),
        content: const Text(
          'Subscriptions are processed through the iOS App Store or Google Play. '
          'Please use the mobile app to subscribe.',
          style: TextStyle(color: AppColors.darkSubtext),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Got it'),
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final purchaseState = ref.watch(purchaseNotifierProvider);

    return Theme(
      data: AppTheme.dark,
      child: Scaffold(
        backgroundColor: AppColors.darkBg,
        body: Stack(
          children: [
            // ── Ambient glow background ─────────────────────────────────
            Positioned(
              top: -80,
              left: -60,
              child: Container(
                width: 300,
                height: 300,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.secondary.withOpacity(0.18),
                ),
              ),
            ),
            Positioned(
              bottom: 60,
              right: -80,
              child: Container(
                width: 260,
                height: 260,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.accent.withOpacity(0.12),
                ),
              ),
            ),

            // ── Main content ─────────────────────────────────────────────
            SafeArea(
              child: FadeTransition(
                opacity: _fade,
                child: Column(
                  children: [
                    // ── App bar ─────────────────────────────────────────
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      child: Row(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.close,
                                color: Colors.white70),
                            onPressed: () => context.pop(),
                          ),
                          const Spacer(),
                          TextButton(
                            onPressed:
                                purchaseState.isLoading ? null : _restore,
                            child: const Text('Restore',
                                style: TextStyle(
                                    color: Colors.white54, fontSize: 13)),
                          ),
                        ],
                      ),
                    ),

                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: Column(
                          children: [
                            const SizedBox(height: 8),

                            // ── Hero text ───────────────────────────────
                            const Text(
                              'Unlock SnapSpace',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 28,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.5,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'Choose the plan that fits your events',
                              style: TextStyle(
                                  color: AppColors.darkSubtext, fontSize: 14),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 32),

                            // ── Card row ─────────────────────────────────
                            _CardRow(
                              selected: _selected,
                              isAnnual: _isAnnual,
                              onSelect: (p) =>
                                  setState(() => _selected = p),
                            ),
                            const SizedBox(height: 28),

                            // ── Annual / Monthly toggle ───────────────────
                            _BillingToggle(
                              isAnnual: _isAnnual,
                              onChanged: (v) =>
                                  setState(() => _isAnnual = v),
                            ),
                            const SizedBox(height: 24),

                            // ── Feature list ─────────────────────────────
                            _FeatureList(plan: _selected),
                            const SizedBox(height: 28),

                            // ── Error ────────────────────────────────────
                            if (purchaseState.error != null)
                              _ErrorBanner(
                                  message: purchaseState.error!),
                            const SizedBox(height: 12),

                            // ── CTA ──────────────────────────────────────
                            _CtaButton(
                              plan: _selected,
                              isAnnual: _isAnnual,
                              loading: purchaseState.isLoading,
                              onTap: _purchase,
                            ),
                            const SizedBox(height: 16),

                            // ── Legal ────────────────────────────────────
                            const _LegalFooter(),
                            const SizedBox(height: 32),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Card row: two SnapSpaceCards side by side ──────────────────────────────

class _CardRow extends StatelessWidget {
  const _CardRow({
    required this.selected,
    required this.isAnnual,
    required this.onSelect,
  });

  final SnapPlan selected;
  final bool isAnnual;
  final ValueChanged<SnapPlan> onSelect;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        SnapSpaceCard(
          title: 'Creator',
          subtitle: isAnnual ? '\$4.92/mo' : '\$6.99/mo',
          tag: isAnnual ? 'Save 30%' : 'Monthly',
          year: isAnnual ? '\$59/yr' : '',
          isSelected: selected == SnapPlan.creator,
          accentColor: AppColors.secondary,
          orbColor1: AppColors.secondary,
          orbColor2: AppColors.accent,
          onTap: () => onSelect(SnapPlan.creator),
        ),
        const SizedBox(width: 16),
        SnapSpaceCard(
          title: 'Pro',
          subtitle: isAnnual ? '\$12.42/mo' : '\$16.99/mo',
          tag: isAnnual ? 'Best deal' : 'Monthly',
          year: isAnnual ? '\$149/yr' : '',
          isSelected: selected == SnapPlan.pro,
          accentColor: const Color(0xFF1D9E75),   // green for pro
          orbColor1: const Color(0xFF1D9E75),
          orbColor2: AppColors.primary,
          onTap: () => onSelect(SnapPlan.pro),
        ),
      ],
    );
  }
}

// ── Annual / Monthly glass toggle ──────────────────────────────────────────

class _BillingToggle extends StatelessWidget {
  const _BillingToggle(
      {required this.isAnnual, required this.onChanged});
  final bool isAnnual;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.08),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.white.withOpacity(0.15)),
          ),
          padding: const EdgeInsets.all(4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _Option('Monthly', !isAnnual, () => onChanged(false)),
              _Option('Annual  ·  Save 30%', isAnnual, () => onChanged(true),
                  accent: true),
            ],
          ),
        ),
      ),
    );
  }
}

class _Option extends StatelessWidget {
  const _Option(this.label, this.active, this.onTap,
      {this.accent = false});
  final String label;
  final bool active;
  final VoidCallback onTap;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding:
            const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
        decoration: BoxDecoration(
          gradient: active
              ? (accent
                  ? const LinearGradient(
                      colors: [Color(0xFF22C55E), Color(0xFF16A34A)])
                  : AppColors.brandGradient)
              : null,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight:
                active ? FontWeight.w600 : FontWeight.w400,
            color: active ? Colors.white : AppColors.darkSubtext,
          ),
        ),
      ),
    );
  }
}

// ── Feature checklist ──────────────────────────────────────────────────────

class _FeatureList extends StatelessWidget {
  const _FeatureList({required this.plan});
  final SnapPlan plan;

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
            children: plan.features
                .map((f) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      child: Row(
                        children: [
                          Icon(
                            f.included
                                ? Icons.check_circle_rounded
                                : Icons.remove_circle_outline,
                            size: 18,
                            color: f.included
                                ? AppColors.success
                                : Colors.white24,
                          ),
                          const SizedBox(width: 10),
                          Text(
                            f.label,
                            style: TextStyle(
                              fontSize: 13,
                              color: f.included
                                  ? Colors.white
                                  : Colors.white38,
                            ),
                          ),
                        ],
                      ),
                    ))
                .toList(),
          ),
        ),
      ),
    );
  }
}

// ── CTA button ─────────────────────────────────────────────────────────────

class _CtaButton extends StatelessWidget {
  const _CtaButton({
    required this.plan,
    required this.isAnnual,
    required this.loading,
    required this.onTap,
  });
  final SnapPlan plan;
  final bool isAnnual;
  final bool loading;
  final VoidCallback onTap;

  String get _price => isAnnual ? plan.annualPriceLabel : plan.monthlyPriceLabel;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: loading ? null : onTap,
      child: Container(
        width: double.infinity,
        height: 56,
        decoration: BoxDecoration(
          gradient: plan == SnapPlan.pro
              ? AppColors.proGradient
              : AppColors.brandGradient,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: AppColors.secondary.withOpacity(0.35),
              blurRadius: 20,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: loading
            ? const Center(
                child: SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: Colors.white),
                ),
              )
            : Center(
                child: Text(
                  'Start ${plan.displayName}  ·  $_price',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.2,
                  ),
                ),
              ),
      ),
    );
  }
}

// ── Error banner ───────────────────────────────────────────────────────────

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      margin: const EdgeInsets.only(bottom: 4),
      decoration: BoxDecoration(
        color: AppColors.error.withOpacity(0.15),
        borderRadius: BorderRadius.circular(10),
        border:
            Border.all(color: AppColors.error.withOpacity(0.4)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline,
              color: AppColors.error, size: 16),
          const SizedBox(width: 8),
          Expanded(
            child: Text(message,
                style: const TextStyle(
                    color: AppColors.error, fontSize: 13)),
          ),
        ],
      ),
    );
  }
}

// ── Legal footer ───────────────────────────────────────────────────────────

class _LegalFooter extends StatelessWidget {
  const _LegalFooter();

  @override
  Widget build(BuildContext context) {
    return const Text(
      'Cancel anytime. Auto-renews unless cancelled 24h before renewal. '
      'Billed through App Store or Google Play.',
      style: TextStyle(
          fontSize: 11, color: Colors.white30, height: 1.5),
      textAlign: TextAlign.center,
    );
  }
}
