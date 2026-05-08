# SnapSpace Setup — Quick Reference

## 🚀 5-Minute Setup

```bash
# 1. Install dependencies
flutter pub get

# 2. Configure Firebase (auto-generates all config files)
flutterfire configure
# When prompted: com.snapspace.app

# 3. Run
flutter run
```

That's it for local development! 🎉

---

## 💳 Payment Setup (Before Production)

### RevenueCat (15 minutes)
1. Create account: https://app.revenuecat.com
2. Add iOS + Android apps: `com.snapspace.app`
3. Create 2 entitlements: `snapspace_creator`, `snapspace_pro`
4. Create 8 products (see product IDs below)
5. Copy API keys → paste in `lib/features/payments/services/revenuecat_service.dart` lines 12-13

### App Store Connect (30 minutes)
1. Enroll in Apple Developer Program: $99/year
2. Create app: Bundle ID `com.snapspace.app`
3. Create subscription group: "SnapSpace Plans"
4. Add 8 in-app products (IDs must match exactly — see below)
5. Sign Paid Apps agreement + add banking

### Google Play Console (20 minutes)
1. Create account: $25 one-time
2. Upload internal test AAB
3. Create 4 subscriptions + 4 consumables (see IDs below)
4. Link bank account

---

## 📋 Product IDs (Must Match Exactly)

Copy-paste these when creating products:

**Subscriptions:**
```
snapspace_creator_monthly   $6.99/month
snapspace_creator_annual    $59.00/year
snapspace_pro_monthly       $16.99/month
snapspace_pro_annual        $149.00/year
```

**Consumables:**
```
snapspace_storage_1000      $2.99
snapspace_reel_token        $1.99
snapspace_slideshow_export  $3.99
snapspace_guest_book        $4.99
```

---

## 🔐 Security Before Launch

```bash
# Deploy Firebase rules
firebase deploy --only firestore:rules
firebase deploy --only storage
firebase deploy --only firestore:indexes
```

**Create RevenueCat webhook:**
- Deploy Cloud Function to verify purchases server-side
- RevenueCat Dashboard → Webhooks → paste function URL

**Update Firestore rule:**
```javascript
// Block client writes to 'plan' field
allow update: if !request.resource.data.diff(resource.data)
                 .affectedKeys().hasAny(['plan', 'planExpiresAt']);
```

---

## 📱 Build Commands

```bash
# Android
flutter build appbundle --release   # For Play Store

# iOS  
flutter build ios --release         # After Xcode setup

# Web
flutter build web --release
```

---

## ⚠️ Files to Replace

Before production, replace these placeholder files:

1. **lib/firebase_options.dart** → Run `flutterfire configure`
2. **android/app/google-services.json** → Download from Firebase Console
3. **ios/Runner/GoogleService-Info.plist** → Download from Firebase Console
4. **lib/features/payments/services/revenuecat_service.dart** lines 12-13 → Add RC API keys

---

## ✅ Launch Checklist

- [ ] `flutterfire configure` completed
- [ ] RevenueCat API keys added
- [ ] 8 products created in App Store Connect
- [ ] 8 products created in Google Play Console
- [ ] RevenueCat connected to both stores
- [ ] Paid Apps agreement signed (Apple)
- [ ] Firestore rules deployed
- [ ] RevenueCat webhook deployed
- [ ] Sandbox testing passed (iOS)
- [ ] License testing passed (Android)
- [ ] App submitted to App Review
- [ ] App submitted to Play Review

---

**Full docs:** See README.md for detailed instructions
