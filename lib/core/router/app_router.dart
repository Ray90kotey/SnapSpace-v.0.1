import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/auth/providers/auth_provider.dart';
import '../../features/auth/screens/splash_screen.dart';
import '../../features/auth/screens/login_screen.dart';
import '../../features/auth/screens/signup_screen.dart';
import '../../features/auth/screens/forgot_password_screen.dart';
import '../../features/shell/screens/main_shell.dart';
import '../../features/spaces/screens/home_screen.dart';
import '../../features/spaces/screens/create_space_screen.dart';
import '../../features/spaces/screens/join_space_screen.dart';
import '../../features/spaces/screens/qr_scanner_screen.dart';
import '../../features/spaces/screens/space_settings_screen.dart';
import '../../features/spaces/screens/members_screen.dart';
import '../../features/gallery/screens/gallery_screen.dart';
import '../../features/gallery/screens/photo_detail_screen.dart';
import '../../features/gallery/screens/approvals_screen.dart';
import '../../features/uploads/screens/camera_screen.dart';
import '../../features/uploads/screens/preview_screen.dart';
import '../../features/profile/screens/profile_screen.dart';
import '../../features/payments/screens/paywall_screen.dart';
import '../../features/payments/screens/subscription_manage_screen.dart';

final _rootKey = GlobalKey<NavigatorState>();
final _shellKey = GlobalKey<NavigatorState>();

final routerProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authStateProvider);

  return GoRouter(
    navigatorKey: _rootKey,
    initialLocation: '/splash',
    redirect: (context, state) {
      final isLoggedIn = authState.value != null;
      final isLoading = authState.isLoading;
      if (isLoading) return '/splash';

      final onAuth = state.matchedLocation.startsWith('/login') ||
          state.matchedLocation.startsWith('/signup') ||
          state.matchedLocation.startsWith('/forgot-password') ||
          state.matchedLocation == '/splash';

      if (!isLoggedIn && !onAuth) return '/login';
      if (isLoggedIn && onAuth && state.matchedLocation != '/splash') {
        return '/home';
      }
      return null;
    },
    routes: [
      // ── Auth ─────────────────────────────────────────────────────────
      GoRoute(path: '/splash', builder: (_, __) => const SplashScreen()),
      GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
      GoRoute(path: '/signup', builder: (_, __) => const SignupScreen()),
      GoRoute(
          path: '/forgot-password',
          builder: (_, __) => const ForgotPasswordScreen()),

      // ── Shell (bottom nav) ────────────────────────────────────────────
      ShellRoute(
        navigatorKey: _shellKey,
        builder: (context, state, child) => MainShell(child: child),
        routes: [
          GoRoute(path: '/home', builder: (_, __) => const HomeScreen()),
          GoRoute(path: '/profile', builder: (_, __) => const ProfileScreen()),
        ],
      ),

      // ── Spaces ────────────────────────────────────────────────────────
      GoRoute(
        path: '/spaces/create',
        parentNavigatorKey: _rootKey,
        builder: (_, __) => const CreateSpaceScreen(),
      ),
      GoRoute(
        path: '/spaces/join',
        parentNavigatorKey: _rootKey,
        builder: (_, __) => const JoinSpaceScreen(),
      ),
      GoRoute(
        path: '/spaces/scan',
        parentNavigatorKey: _rootKey,
        builder: (_, __) => const QrScannerScreen(),
      ),
      GoRoute(
        path: '/spaces/:spaceId/gallery',
        parentNavigatorKey: _rootKey,
        builder: (_, state) =>
            GalleryScreen(spaceId: state.pathParameters['spaceId']!),
      ),
      GoRoute(
        path: '/spaces/:spaceId/photo/:photoId',
        parentNavigatorKey: _rootKey,
        builder: (_, state) => PhotoDetailScreen(
          spaceId: state.pathParameters['spaceId']!,
          photoId: state.pathParameters['photoId']!,
        ),
      ),
      GoRoute(
        path: '/spaces/:spaceId/settings',
        parentNavigatorKey: _rootKey,
        builder: (_, state) =>
            SpaceSettingsScreen(spaceId: state.pathParameters['spaceId']!),
      ),
      GoRoute(
        path: '/spaces/:spaceId/members',
        parentNavigatorKey: _rootKey,
        builder: (_, state) =>
            MembersScreen(spaceId: state.pathParameters['spaceId']!),
      ),
      GoRoute(
        path: '/spaces/:spaceId/approvals',
        parentNavigatorKey: _rootKey,
        builder: (_, state) =>
            ApprovalsScreen(spaceId: state.pathParameters['spaceId']!),
      ),
      GoRoute(
        path: '/spaces/:spaceId/camera',
        parentNavigatorKey: _rootKey,
        builder: (_, state) =>
            CameraScreen(spaceId: state.pathParameters['spaceId']!),
      ),
      GoRoute(
        path: '/spaces/:spaceId/preview',
        parentNavigatorKey: _rootKey,
        builder: (_, state) => PreviewScreen(
          spaceId: state.pathParameters['spaceId']!,
          extra: state.extra as Map<String, dynamic>? ?? {},
        ),
      ),

      // ── Payments ──────────────────────────────────────────────────────
      GoRoute(
        path: '/paywall',
        parentNavigatorKey: _rootKey,
        builder: (_, state) {
          final extra = state.extra as Map<String, dynamic>?;
          return PaywallScreen(highlightPlan: extra?['highlight'] as String?);
        },
      ),
      GoRoute(
        path: '/subscription',
        parentNavigatorKey: _rootKey,
        builder: (_, __) => const SubscriptionManageScreen(),
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      body: Center(child: Text('Page not found: ${state.uri}')),
    ),
  );
});
