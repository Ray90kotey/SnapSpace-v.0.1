/// All product identifiers must exactly match what you create in
/// App Store Connect and Google Play Console.
class SnapEntitlements {
  SnapEntitlements._();
  static const String creator = 'snapspace_creator';
  static const String pro = 'snapspace_pro';
}

/// RevenueCat product IDs — must match App Store / Play Console exactly.
class SnapProductIds {
  SnapProductIds._();

  // Monthly
  static const String creatorMonthly = 'snapspace_creator_monthly';
  static const String proMonthly = 'snapspace_pro_monthly';

  // Annual (discounted)
  static const String creatorAnnual = 'snapspace_creator_annual';
  static const String proAnnual = 'snapspace_pro_annual';

  // Consumables (one-time)
  static const String storagePackSmall = 'snapspace_storage_1000';
  static const String highlightReelToken = 'snapspace_reel_token';
  static const String slideshowExport = 'snapspace_slideshow_export';
  static const String guestBookFeature = 'snapspace_guest_book';
}

enum SnapPlan { free, creator, pro }

extension SnapPlanExtension on SnapPlan {
  String get displayName {
    switch (this) {
      case SnapPlan.free:
        return 'Guest';
      case SnapPlan.creator:
        return 'Creator';
      case SnapPlan.pro:
        return 'Pro';
    }
  }

  // ── Limits ────────────────────────────────────────────────────────────

  int get maxSpaces {
    switch (this) {
      case SnapPlan.free:
        return 3;
      case SnapPlan.creator:
        return 999; // unlimited
      case SnapPlan.pro:
        return 999;
    }
  }

  int get maxPhotosPerSpace {
    switch (this) {
      case SnapPlan.free:
        return 50;
      case SnapPlan.creator:
        return 500;
      case SnapPlan.pro:
        return 9999; // unlimited
    }
  }

  bool get canHostSpaces => true;

  bool get hasAiCaptions => this != SnapPlan.free;
  bool get hasSmartAlbums => this != SnapPlan.free;
  bool get hasBulkDownload => this != SnapPlan.free;
  bool get hasCustomThemes => this != SnapPlan.free;
  bool get hasAnalytics => this != SnapPlan.free;
  bool get hasFaceGrouping => this == SnapPlan.pro;
  bool get hasHighlightReel => this == SnapPlan.pro;
  bool get hasBrandedPages => this == SnapPlan.pro;
  bool get hasWhiteLabelQr => this == SnapPlan.pro;
  bool get hasSemanticSearch => this == SnapPlan.pro;
  bool get hasPrioritySupport => this == SnapPlan.pro;

  // ── Pricing display ──────────────────────────────────────────────────

  String get monthlyPriceLabel {
    switch (this) {
      case SnapPlan.free:
        return 'Free';
      case SnapPlan.creator:
        return '\$6.99/mo';
      case SnapPlan.pro:
        return '\$16.99/mo';
    }
  }

  String get annualPriceLabel {
    switch (this) {
      case SnapPlan.free:
        return '';
      case SnapPlan.creator:
        return '\$59/yr';
      case SnapPlan.pro:
        return '\$149/yr';
    }
  }

  String get annualSavingsLabel {
    switch (this) {
      case SnapPlan.creator:
        return 'Save 30%';
      case SnapPlan.pro:
        return 'Save 27%';
      default:
        return '';
    }
  }

  List<PlanFeature> get features {
    switch (this) {
      case SnapPlan.free:
        return [
          PlanFeature('Join up to 3 spaces', included: true),
          PlanFeature('Host up to 3 spaces', included: true),
          PlanFeature('Upload up to 50 photos/space', included: true),
          PlanFeature('Basic reactions', included: true),
          PlanFeature('Download own photos', included: true),
          PlanFeature('AI features', included: false),
          PlanFeature('Bulk download', included: false),
        ];
      case SnapPlan.creator:
        return [
          PlanFeature('Unlimited spaces (host)', included: true),
          PlanFeature('500 photos per space', included: true),
          PlanFeature('AI Caption suggestions', included: true),
          PlanFeature('Smart Album auto-sort', included: true),
          PlanFeature('Bulk ZIP download', included: true),
          PlanFeature('Custom space themes', included: true),
          PlanFeature('Analytics dashboard', included: true),
        ];
      case SnapPlan.pro:
        return [
          PlanFeature('Everything in Creator', included: true),
          PlanFeature('Unlimited photos per space', included: true),
          PlanFeature('AI Face grouping', included: true),
          PlanFeature('AI Highlight reel video', included: true),
          PlanFeature('Branded sharing pages', included: true),
          PlanFeature('White-label QR codes', included: true),
          PlanFeature('Priority support', included: true),
        ];
    }
  }
}

class PlanFeature {
  const PlanFeature(this.label, {required this.included});
  final String label;
  final bool included;
}

/// Consumable add-on product
class ConsumableProduct {
  const ConsumableProduct({
    required this.id,
    required this.title,
    required this.description,
    required this.price,
  });

  final String id;
  final String title;
  final String description;
  final String price;

  static const List<ConsumableProduct> all = [
    ConsumableProduct(
      id: SnapProductIds.storagePackSmall,
      title: 'Storage Pack',
      description: '+1,000 photos across your spaces',
      price: '\$2.99',
    ),
    ConsumableProduct(
      id: SnapProductIds.highlightReelToken,
      title: 'Highlight Reel',
      description: 'AI-generated video from any space',
      price: '\$1.99',
    ),
    ConsumableProduct(
      id: SnapProductIds.slideshowExport,
      title: 'Slideshow Export',
      description: 'AI-curated MP4 or PDF slideshow',
      price: '\$3.99',
    ),
    ConsumableProduct(
      id: SnapProductIds.guestBookFeature,
      title: 'Guest Book',
      description: 'Digital guest book for one space',
      price: '\$4.99',
    ),
  ];
}
