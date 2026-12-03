import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:w51/core/notifications/push_notification_service.dart';
import 'package:w51/core/widgets/intro_curtain.dart';
import 'package:w51/features/home/presentation/providers/home_provider.dart';

import 'providers/app_state_sync.dart';
import 'router/app_router.dart';
import 'theme/app_theme.dart';

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Menyimpan data ke perangkat dan membersihkannya saat keluar.
    ref.watch(appStateSyncProvider);
    return MaterialApp.router(
      title: 'MyDream',
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: rootScaffoldMessengerKey,
      theme: AppTheme.light,
      routerConfig: ref.watch(routerProvider),
      builder: (context, child) => IntroCurtainHost(
        onWaitStartup: () async {
          try {
            await ref.read(homeDataProvider.future);
          } catch (_) {}
        },
        child: child ?? const SizedBox.shrink(),
      ),
    );
  }
}
