import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'features/feed/presentation/feed_screen.dart';
import 'features/profile/forwarder_profile_screen.dart';
import 'features/profile/profile_screen.dart';
import 'features/post_ad/presentation/post_ad_screen.dart';
import 'features/my_ads/presentation/my_ads_screen.dart';
import 'features/settings/presentation/settings_screen.dart';

final GoRouter appRouter = GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(
      path: '/',
      name: 'feed',
      builder: (context, state) => const FeedScreen(),
    ),
    GoRoute(
      path: '/feed',
      builder: (context, state) => const FeedScreen(),
    ),
    // 1. Tırcıların Nakliyeci Profilini ve Geçmiş İlanlarını İnceleme Rotası
    GoRoute(
      path: '/forwarder-profile/:userId',
      name: 'forwarder-profile',
      builder: (context, state) {
        final userId = state.pathParameters['userId'] ?? '';
        final extra = state.extra as Map<String, dynamic>?;

        return ForwarderProfileScreen(
          userId: userId,
          initialName: extra?['name'] ?? 'Nakliyeci',
          initialPhone: extra?['phone'] ?? '',
          initialCompany: extra?['company'],
          initialPhotoUrl: extra?['photoUrl'],
          isVerified: extra?['isVerified'] ?? false,
        );
      },
    ),
    // Nakliyeci Kendi Profil Ekranı
    GoRoute(
      path: '/profile',
      name: 'profile',
      builder: (context, state) {
        final extra = state.extra as Map<String, dynamic>?;
        final userId = extra?['userId'] as String?;
        return ProfileScreen(userId: userId);
      },
    ),
    GoRoute(
      path: '/post-ad',
      name: 'post-ad',
      builder: (context, state) => const PostAdScreen(),
    ),
    GoRoute(
      path: '/my-ads',
      name: 'my-ads',
      builder: (context, state) => const MyAdsScreen(),
    ),
    GoRoute(
      path: '/settings',
      name: 'settings',
      builder: (context, state) => const SettingsScreen(),
    ),
  ],
);
