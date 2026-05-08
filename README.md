# SnapSpace — Complete Setup Guide

**Shared photo spaces for events** with Firebase backend, RevenueCat payments, and dark glassmorphism UI.

Package name: `com.snapspace.app` (Android, iOS, Web)

---

## 📦 What's Included

✅ Complete Flutter app (55+ files)  
✅ Firebase integration (Auth, Firestore, Storage)  
✅ RevenueCat payment system (3 tiers + consumables)  
✅ Dark glassmorphism UI (SnapSpaceCard widget)  
✅ Platform configs (Android, iOS, Web ready)  
✅ Security rules + indexes  
✅ 3-tier monetization ($0 / $6.99 / $16.99)

---

## 🚀 Quick Start

### 1. Install Dependencies
```bash
cd snapspace
flutter pub get
```

### 2. Firebase Setup (REQUIRED)

**Option A: FlutterFire CLI (recommended)**
```bash
# Install CLI
dart pub global activate flutterfire_cli

# Configure
flutterfire configure
```

When prompted:
- **Android application id:** `com.snapspace.app`
- **iOS bundle id:** `com.snapspace.app`

This auto-generates:
- `lib/firebase_options.dart` (replaces placeholders)
- `android/app/google-services.json`
- `ios/Runner/GoogleService-Info.plist`

**Option B: Manual**
1. Firebase Console → Add Android app: `com.snapspace.app`
2. Firebase Console → Add iOS app: `com.snapspace.app`
3. Download `google-services.json` → replace `android/app/google-services.json`
4. Download `GoogleService-Info.plist` → replace `ios/Runner/GoogleService-Info.plist`
5. Update `lib/firebase_options.dart` with your project values

---

## 📱 Build & Run

### Android
```bash
flutter run                          # Debug on device/emulator
flutter build apk --release          # Release APK
flutter build appbundle --release    # Play Store AAB
```

### iOS
```bash
# First: Open ios/Runner.xcworkspace in Xcode
# → Set Team, Bundle ID (com.snapspace.app)
# → Drag GoogleService-Info.plist into Runner/

flutter run                          # Debug on device/simulator
flutter build ios --release          # Release build
```

### Web
```bash
flutter run -d chrome                # Debug
flutter build web --release          # Production build
```

---

## 💳 RevenueCat Payment Setup

### Step 1: Create Account
1. https://app.revenuecat.com → Sign Up
2. Create project: **SnapSpace**
3. Add iOS app: `com.snapspace.app`
4. Add Android app: `com.snapspace.app`

### Step 2: Connect Stores

**iOS (App Store):**
- App Store Connect → App Store Server Notifications → set RC webhook URL
- Generate .p8 API key → upload to RevenueCat

**Android (Google Play):**
- Google Cloud Console → Create service account (role: Financial data viewer)
- Download JSON key → upload to RevenueCat

### Step 3: Create Products

**In RevenueCat Dashboard:**

**Entitlements:**
- `snapspace_creator`
- `snapspace_pro`

**Products (must match exactly):**
```
snapspace_creator_monthly   $6.99/month
snapspace_creator_annual    $59/year
snapspace_pro_monthly       $16.99/month
snapspace_pro_annual        $149/year
snapspace_storage_1000      $2.99 (consumable)
snapspace_reel_token        $1.99 (consumable)
snapspace_slideshow_export  $3.99 (consumable)
snapspace_guest_book        $4.99 (consumable)
```

**Offerings:**
- Create "default" offering
- Add Monthly + Annual packages

### Step 4: Add API Keys

**Edit:** `lib/features/payments/services/revenuecat_service.dart`

```dart
// Lines 12-13: Get from RevenueCat → Project Settings → API Keys
static const String _appleApiKey  = 'appl_XXXXXXXXXX';
static const String _googleApiKey = 'goog_XXXXXXXXXX';
```

⚠️ Never commit real keys to public repos

---

## 🏪 App Store Setup

### Apple ($99/year)

1. **Enroll:** https://developer.apple.com/programs/enroll
2. **App Store Connect** → My Apps → Create App
   - Bundle ID: `com.snapspace.app`
3. **In-App Purchases** → Create subscription group
   - Add all 8 products (IDs must match code)
4. **Agreements, Tax, Banking** → Sign Paid Apps agreement
5. **Sandbox Testers** → Add test emails

### Google ($25 one-time)

1. **Sign up:** https://play.google.com/console
2. **Create app** → Upload internal test AAB
3. **Monetize → Subscriptions** → Create 4 subscriptions
4. **Monetize → In-App Products** → Create 4 consumables
5. **Setup → Payments** → Link bank account
6. **License Testing** → Add Gmail accounts

---

## 🔐 Security (CRITICAL)

### 1. Deploy Firebase Rules
```bash
firebase deploy --only firestore:rules
firebase deploy --only storage
firebase deploy --only firestore:indexes
```

Files already included:
- `firestore.rules` — role-based access control
- `storage.rules` — 10MB limit, images only
- `firestore.indexes.json` — composite queries

### 2. RevenueCat Webhook (Required)

**Why:** Client-side checks can be bypassed. Server verification is mandatory.

**Create Cloud Function:**
```javascript
exports.rcWebhook = functions.https.onRequest(async (req, res) => {
  const sig = req.headers['x-revenuecat-signature'];
  // 1. Verify signature
  // 2. Parse event (INITIAL_PURCHASE, RENEWAL, CANCELLATION)
  // 3. Update Firestore: users/{uid}.plan
  res.sendStatus(200);
});
```

**Add to RevenueCat:**
- Dashboard → Integrations → Webhooks → paste function URL

### 3. Block Client Plan Writes

**Update `firestore.rules`:**
```javascript
match /users/{userId} {
  allow update: if request.auth.uid == userId 
    && !request.resource.data.diff(resource.data).affectedKeys()
       .hasAny(['plan', 'planExpiresAt']);
  // Only server can write 'plan'
}
```

### 4. Additional Security

- ✅ Use `--dart-define` for API keys in CI
- ✅ Add `*.env` and `lib/secrets.dart` to `.gitignore`
- ✅ HTTPS only for backend
- ✅ Rate limit AI endpoints

---

## 🎨 UI Design — SnapSpaceCard

Signature glassmorphism card (UIverse monkey_8812) implemented as Flutter widget.

**Usage:**
```dart
SnapSpaceCard(
  title: 'Creator',
  subtitle: '\$6.99/mo',
  tag: 'Save 30%',
  year: '\$59/yr',
  isSelected: true,
  onTap: () => print('tapped'),
)
```

**Where it's used:**
- Paywall screen (plan cards)
- Subscription screen (hero card)
- Profile screen (user card)
- Splash screen (animated logo)

**Colors:**
```dart
AppColors.primary    = #6366F1  // Indigo
AppColors.secondary  = #A855F7  // Purple (card accent)
AppColors.darkBg     = #0F0F1A  // Deep dark
AppColors.darkCard   = #222222  // Card inner bg
```

---

## 📊 Monetization

| Plan | Price | Limits | Features |
|------|-------|--------|----------|
| Free | $0 | 3 spaces, 50 photos/space | Basic |
| Creator | $6.99/mo<br>$59/yr | ∞ spaces, 500 photos/space | AI captions, smart albums, bulk download |
| Pro | $16.99/mo<br>$149/yr | ∞ photos | Face grouping, highlight reel, branded pages |

**Consumables:**
- Storage Pack (+1,000 photos): $2.99
- Highlight Reel: $1.99
- Slideshow Export: $3.99
- Guest Book: $4.99

**Year 1 projections:**
- 5K MAU, 12% paid → $4,200 MRR + $800 consumables
- AI costs: ~$0.04/user/month
- Margin: >80%

---

## 🤖 AI Features (Phase 2)

Requires backend API (Node/Python on Railway/Fly.io):

1. **AI Captions** → Anthropic Claude
2. **Smart Albums** → Google Vision / Clarifai
3. **Face Grouping** → AWS Rekognition
4. **Highlight Reel** → Stability AI / Runway
5. **Semantic Search** → OpenAI CLIP + Pinecone
6. **Auto Enhance** → Cloudinary AI
7. **Moderation** → Google SafeSearch
8. **Space Recap** → Claude API

Not included in this package — see monetization guide for integration plan.

---

## 🧪 Testing

### iOS Sandbox
1. App Store Connect → Sandbox Testers → add email
2. Device: Settings → App Store → Sign Out
3. Run app → purchase → sign in with test account
4. ✅ Free, instant purchase

### Android License
1. Play Console → License Testing → add Gmail
2. Install internal test build on real device
3. Sign in → purchase
4. ✅ Free, auto-refunded

### Web
Payments NOT supported (mobile only). Show dialog: "Subscribe on mobile app."

---

## 📁 Structure

```
lib/
├── core/
│   ├── theme/app_theme.dart
│   ├── router/app_router.dart
│   ├── widgets/snap_space_card.dart  ⭐ Glassmorphism card
│   └── constants/
├── features/
│   ├── auth/
│   ├── spaces/
│   ├── gallery/
│   ├── uploads/
│   ├── profile/
│   └── payments/                      ⭐ NEW
│       ├── models/subscription_plan.dart
│       ├── services/revenuecat_service.dart
│       ├── providers/subscription_provider.dart
│       ├── screens/
│       │   ├── paywall_screen.dart
│       │   └── subscription_manage_screen.dart
│       └── widgets/
│           ├── feature_gate.dart
│           └── plan_badge.dart
├── firebase_options.dart              ⚠️ Replace
└── main.dart

android/app/
├── build.gradle                       ✅ Package: com.snapspace.app
├── google-services.json               ⚠️ Replace
└── src/main/AndroidManifest.xml       ✅ Permissions + deep links

ios/Runner/
├── Info.plist                         ✅ Bundle: com.snapspace.app
└── GoogleService-Info.plist           ⚠️ Replace

web/
├── index.html                         ✅ Firebase SDK
└── manifest.json                      ✅ PWA config
```

---

## ⚠️ Manual Steps (Cannot Be Automated)

1. ❌ Apple Developer enrollment ($99/yr)
2. ❌ Google Play account ($25)
3. ❌ Create 8 products in App Store Connect (exact IDs)
4. ❌ Create 8 products in Google Play Console (exact IDs)
5. ❌ Sign Apple Paid Apps agreement + banking
6. ❌ RevenueCat webhook Cloud Function
7. ❌ Firestore rule update (block client plan writes)
8. ❌ App signing keys (Android)
9. ❌ Xcode signing setup (iOS)

---

## 🐛 Troubleshooting

**"FirebaseOptions not configured"**  
→ Run `flutterfire configure`

**"RevenueCat SDK not initialized"**  
→ Add API keys to `revenuecat_service.dart`

**"Purchase failed"**  
→ Check all 8 products exist in stores with exact IDs

**"No active subscriptions" (restore)**  
→ Sandbox purchases don't persist across sessions

**Android build fails**  
→ Check `google-services.json` exists and is valid

**iOS build fails**  
→ Xcode: drag `GoogleService-Info.plist` into Runner/

---

## ✅ Pre-Launch Checklist

- [ ] `flutterfire configure` → `com.snapspace.app`
- [ ] Replace `google-services.json` (Android)
- [ ] Replace `GoogleService-Info.plist` (iOS)
- [ ] Add RevenueCat API keys
- [ ] Create 8 products in App Store Connect
- [ ] Create 8 products in Google Play Console
- [ ] Connect RevenueCat to stores
- [ ] Sign Apple Paid Apps agreement
- [ ] Deploy Firestore rules
- [ ] Deploy RevenueCat webhook
- [ ] Update Firestore rule (block plan writes)
- [ ] Test sandbox (iOS) + license (Android)
- [ ] Submit to App Review (both stores)

---

**Built with Flutter • Firebase • RevenueCat**

**UI inspired by:** UIverse glassmorphism card by monkey_8812
