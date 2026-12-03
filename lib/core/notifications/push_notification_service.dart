import 'dart:async';
import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:w51/app/providers/api_providers.dart';
import 'package:w51/app/router/app_router.dart';
import 'package:w51/app/router/auth_redirect.dart';
import 'package:w51/app/router/route_names.dart';
import 'package:w51/app/theme/app_colors.dart';
import 'package:w51/core/config/app_config.dart';
import 'package:w51/features/auth/domain/entities/app_user.dart';
import 'package:w51/features/auth/presentation/providers/auth_provider.dart';
import 'package:w51/features/notifications/domain/entities/notification_prefs.dart';
import 'package:w51/features/notifications/presentation/providers/notification_prefs_provider.dart';
import 'package:w51/features/notifications/presentation/providers/notifications_provider.dart';

const String kExclusivePackagesTopic = 'exclusive_packages';

final GlobalKey<ScaffoldMessengerState> rootScaffoldMessengerKey =
    GlobalKey<ScaffoldMessengerState>();

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp();
    }
  } catch (_) {}
}

final pushNotificationSyncProvider = Provider<void>((ref) {
  if (AppConfig.useMockData || kIsWeb || !(Platform.isAndroid || Platform.isIOS)) {
    return;
  }

  final manager = _PushNotificationCoordinator(ref);
  unawaited(manager.ensureInitialized());

  ref.listen<AppUser?>(authProvider, (prev, next) {
    unawaited(manager.syncAccountAndTopics(next, ref.read(notificationPrefsProvider)));
  });

  ref.listen<NotificationPrefs>(notificationPrefsProvider, (prev, next) {
    unawaited(manager.syncAccountAndTopics(ref.read(authProvider), next));
  });

  ref.onDispose(manager.dispose);
});

class _PushNotificationCoordinator {
  _PushNotificationCoordinator(this._ref);

  final Ref _ref;
  bool _ready = false;
  Future<bool>? _initFuture;
  final List<StreamSubscription<dynamic>> _subs = [];

  Future<bool> ensureInitialized() => _initFuture ??= _initialize();

  Future<bool> _initialize() async {
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp();
      }
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission();
      await messaging.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );

      _subs.add(
        FirebaseMessaging.onMessage.listen((message) {
          _ref.invalidate(notificationsProvider);
          _showForegroundBanner(message);
        }),
      );

      _subs.add(
        FirebaseMessaging.onMessageOpenedApp.listen(_openMessageRoute),
      );

      _subs.add(
        // ignore: deprecated_member_use
        messaging.onTokenRefresh.listen((token) {
          if (_ref.read(authProvider) != null) {
            unawaited(_postDeviceToken(token));
          }
        }),
      );

      final initial = await messaging.getInitialMessage();
      if (initial != null) {
        _openMessageRoute(initial, fromInitial: true);
      }

      _ready = true;
      await syncAccountAndTopics(
        _ref.read(authProvider),
        _ref.read(notificationPrefsProvider),
      );
      return true;
    } catch (e) {
      // Aman sebelum file google-services.json dipasang: In-App Notification tetap jalan 100%.
      debugPrint('FCM belum diaktifkan (menunggu google-services.json): $e');
      return false;
    }
  }

  Future<void> syncAccountAndTopics(AppUser? user, NotificationPrefs prefs) async {
    if (!_ready && !await ensureInitialized()) return;

    final messaging = FirebaseMessaging.instance;
    try {
      if (user == null) {
        await messaging.unsubscribeFromTopic(kExclusivePackagesTopic);
        return;
      }

      // ignore: deprecated_member_use
      final token = await messaging.getToken();
      if (token != null && token.isNotEmpty) {
        await _postDeviceToken(token);
      }

      if (user.role == 'client' && prefs.promos) {
        await messaging.subscribeToTopic(kExclusivePackagesTopic);
      } else {
        await messaging.unsubscribeFromTopic(kExclusivePackagesTopic);
      }
    } catch (e) {
      debugPrint('FCM sync warning: $e');
    }
  }

  Future<void> _postDeviceToken(String token) async {
    try {
      await _ref
          .read(apiClientProvider)
          .post('/notifications/device-token', body: {'token': token});
    } catch (_) {}
  }

  void _showForegroundBanner(RemoteMessage message) {
    final title = message.notification?.title;
    final body = message.notification?.body;
    if (title == null && body == null) return;

    final route = message.data['route']?.toString();
    final messenger = rootScaffoldMessengerKey.currentState;
    if (messenger == null) return;

    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.primary,
          duration: const Duration(seconds: 4),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (title != null && title.isNotEmpty)
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              if (body != null && body.isNotEmpty)
                Text(
                  body,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12.5, color: Colors.white),
                ),
            ],
          ),
          action: SnackBarAction(
            label: 'Lihat',
            textColor: AppColors.gold,
            onPressed: () => _navigateToRoute(route),
          ),
        ),
      );
  }

  void _openMessageRoute(RemoteMessage message, {bool fromInitial = false}) {
    _ref.invalidate(notificationsProvider);
    _navigateToRoute(
      message.data['route']?.toString(),
      fromInitial: fromInitial,
    );
  }

  void _navigateToRoute(String? rawRoute, {bool fromInitial = false}) {
    final target = (rawRoute != null && rawRoute.trim().isNotEmpty)
        ? safeInternalPath(rawRoute)
        : AppRoutes.notifications;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final router = _ref.read(routerProvider);
      const shellPaths = [
        AppRoutes.home,
        AppRoutes.vendors,
        AppRoutes.events,
        AppRoutes.inspirations,
        AppRoutes.myWedding,
        AppRoutes.memberDashboard,
      ];

      if (shellPaths.contains(target)) {
        router.go(target);
        return;
      }

      if (router.state.uri.path == target) {
        return;
      }

      if (fromInitial) {
        final isMember = _ref.read(authProvider)?.role == 'member';
        router.go(isMember ? AppRoutes.memberDashboard : AppRoutes.home);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          router.push(target);
        });
        return;
      }

      router.push(target);
    });
  }

  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    _subs.clear();
  }
}
