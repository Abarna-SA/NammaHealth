import 'package:flutter/material.dart';
import '../constants/app_theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../presentation/screens/auth/splash_screen.dart';
import '../../presentation/screens/auth/language_screen.dart';
import '../../presentation/screens/auth/onboarding_screen.dart';
import '../../presentation/screens/auth/login_screen.dart';
import '../../presentation/screens/auth/register_screen.dart';
import '../../presentation/screens/home/main_shell.dart';
import '../../presentation/screens/home/home_screen.dart';
import '../../presentation/screens/triage/triage_screens.dart';
import '../../presentation/screens/triage/triage_chat_screen.dart' as triage_v2;
import '../../presentation/screens/blood/blood_screens.dart';
import '../../presentation/screens/nutrition/nutrition_screens.dart';
import '../../presentation/screens/nutrition/nutrition_result_history_profile.dart';
import '../../presentation/screens/profile/profile_screen.dart';

final appRouterProvider = Provider<GoRouter>((ref) => GoRouter(
  initialLocation: '/',
  debugLogDiagnostics: false,

  routes: [
    // Splash
    GoRoute(path: '/', builder: (_, __) => const SplashScreen()),

    // Language picker (shown first time only)
    GoRoute(path: '/language', builder: (_, __) => const LanguageScreen()),

    // Auth
    GoRoute(path: '/onboarding', builder: (_, __) => const OnboardingScreen()),
    GoRoute(path: '/login',      builder: (_, __) => const LoginScreen()),
    GoRoute(path: '/register',   builder: (_, __) => const RegisterScreen()),

    // Full-screen triage chat (outside ShellRoute — no bottom nav)
    GoRoute(
      path: '/triage-chat',
      builder: (ctx, state) => triage_v2.TriageChatScreen(
        initialSessionId: state.uri.queryParameters['session_id'],
      ),
    ),

    // Main shell with bottom nav
    ShellRoute(
      builder: (context, state, child) => MainShell(child: child),
      routes: [
        GoRoute(path: '/home', builder: (_, __) => const HomeScreen()),
        GoRoute(path: '/profile', builder: (_, __) => const ProfileScreen()),

        // Triage
        GoRoute(path: '/triage', builder: (_, __) => const TriageHomeScreen(), routes: [
          // Redirect old chat path to new standalone route
          GoRoute(path: 'chat', redirect: (ctx, state) {
            final sessionId = state.uri.queryParameters['session_id'];
            return sessionId != null ? '/triage-chat?session_id=$sessionId' : '/triage-chat';
          }),
          GoRoute(path: 'result', builder: (ctx, state) {
            final extra = state.extra as Map<String, dynamic>? ?? {};
            return TriageResultScreen(result: extra);
          }),
          GoRoute(path: 'history', builder: (_, __) => const TriageHistoryScreen()),
        ]),

        // Blood
        GoRoute(path: '/blood', builder: (_, __) => const BloodHomeScreen(), routes: [
          GoRoute(path: 'request',       builder: (_, __) => const BloodRequestScreen()),
          GoRoute(path: 'register',      builder: (_, __) => const DonorRegisterScreen()),
          GoRoute(path: 'notifications', builder: (_, __) => const DonorNotificationScreen()),
          GoRoute(path: 'track', builder: (ctx, state) =>
              BloodTrackScreen(requestId: state.uri.queryParameters['request_id'] ?? '')),
        ]),

        // Nutrition
        GoRoute(path: '/nutrition', builder: (_, __) => const NutritionHomeScreen(), routes: [
          GoRoute(path: 'log', builder: (ctx, state) =>
              NutritionLogScreen(inputMethod: state.uri.queryParameters['method'] ?? 'text')),
          GoRoute(path: 'result', builder: (ctx, state) {
            final analysis = state.extra;
            if (analysis == null) return const Scaffold(body: Center(child: Text('No data')));
            return NutritionResultScreen(analysis: analysis as dynamic);
          }),
          GoRoute(path: 'profile', builder: (_, __) => const NutritionProfileScreen()),
          GoRoute(path: 'history', builder: (_, __) => const NutritionHistoryScreen()),
        ]),
      ],
    ),
  ],

  errorBuilder: (context, state) => Scaffold(
    backgroundColor: Theme.of(context).scaffoldBackgroundColor,
    appBar: AppBar(
      backgroundColor: Colors.transparent,
      title: Text('Page Not Found', style: TextStyle(color: Theme.of(context).colorScheme.onSurface)),
    ),
    body: Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Icon(Icons.error_outline, size: 64, color: Theme.of(context).colorScheme.onSurface.withOpacity(0.24)),
      const SizedBox(height: 16),
      Text(state.error?.message ?? 'Unknown error',
        style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.54))),
      const SizedBox(height: 24),
      FilledButton(
        onPressed: () => context.go('/'),
        style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
        child: const Text('Go Home'),
      ),
    ])),
  ),
));
