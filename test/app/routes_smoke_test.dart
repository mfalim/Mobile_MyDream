import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:w51/app/app.dart';
import 'package:w51/app/router/app_router.dart';
import 'package:w51/app/router/route_names.dart';
import 'package:w51/app/theme/app_theme.dart';
import 'package:w51/core/widgets/app_bottom_navigation.dart';
import 'package:w51/core/widgets/intro_curtain.dart';
import 'package:w51/features/auth/domain/entities/app_user.dart';
import 'package:w51/features/auth/presentation/providers/auth_provider.dart';
import 'package:w51/features/member/domain/entities/member_dashboard_data.dart';
import 'package:w51/features/member/presentation/pages/member_dashboard_page.dart';
import 'package:w51/features/member/presentation/providers/member_provider.dart';

import '../helpers/test_app.dart';

class _FakeMemberAuth extends AuthController {
  @override
  AppUser? build() => const AppUser(
        id: '99',
        name: 'Kru Test',
        email: 'kru@mydream.com',
        role: 'member',
        callSign: 'ALPHA-1',
      );
}

class _FakeMemberDashboard extends MemberDashboardNotifier {
  @override
  Future<MemberDashboardData?> build() async => null;
}

/// Membuka router sungguhan dan memastikan setiap alamat publik terdaftar.
/// Menangkap rute yang hilang atau salah tempat ("Page Not Found").
void main() {
  setUpAll(useTestFonts);

  const publicPaths = [
    '/home',
    '/vendors',
    '/events',
    '/inspirations',
    '/packages',
    '/package/pkg-intimate-bali',
    '/story/story-dewi-dimas',
    '/story/story-veil',
    '/vendor/vendor-sora',
    '/info/terms',
    '/login',
    '/register',
    '/saved',
  ];

  Future<void> open(WidgetTester tester, String path) async {
    useTallViewport(tester);
    final container = ProviderContainer();
    addTearDown(container.dispose);

    // Font tes lebih lebar daripada font asli: overflow tata letak diabaikan,
    // error lain tetap menggagalkan tes.
    final original = FlutterError.onError;
    FlutterError.onError = (details) {
      if (details.exceptionAsString().contains('overflowed')) return;
      original?.call(details);
    };

    try {
      final router = container.read(routerProvider);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(
            theme: AppTheme.light,
            routerConfig: router,
          ),
        ),
      );
      router.go(path);
      await tester.pumpAndSettle();
    } finally {
      FlutterError.onError = original;
    }
  }

  for (final path in publicPaths) {
    testWidgets('rute terdaftar: $path', (tester) async {
      await open(tester, path);
      expect(find.text('Page Not Found'), findsNothing, reason: path);
    });
  }

  testWidgets('kontrol: alamat yang tidak ada memang tidak ditemukan',
      (tester) async {
    await open(tester, '/tidak-ada-di-aplikasi');
    expect(find.text('Page Not Found'), findsOneWidget);
  });

  testWidgets('member dashboard tampil di dalam shell dengan bottom navigation',
      (tester) async {
    useTallViewport(tester);
    final container = ProviderContainer(
      overrides: [
        authProvider.overrideWith(_FakeMemberAuth.new),
        memberDashboardProvider.overrideWith(_FakeMemberDashboard.new),
      ],
    );
    addTearDown(container.dispose);

    final router = container.read(routerProvider);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          theme: AppTheme.light,
          routerConfig: router,
        ),
      ),
    );
    router.go(AppRoutes.memberDashboard);
    await tester.pumpAndSettle();

    expect(find.byType(MemberDashboardPage), findsOneWidget);
    expect(find.byType(AppBottomNavigation), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Workspace'), findsOneWidget);
  });

  testWidgets('MyApp membuka tirai intro hingga selesai (tidak stuck)',
      (tester) async {
    useTallViewport(tester);
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final original = FlutterError.onError;
    FlutterError.onError = (details) {
      if (details.exceptionAsString().contains('overflowed')) return;
      original?.call(details);
    };

    try {
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MyApp(),
        ),
      );
      expect(container.read(introCurtainProvider).isVisible, isTrue);

      // Lewati jeda awal (260ms) -> animasi masuk (440ms) -> tahan (260ms) -> keluar (480ms)
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 350));
      }
      await tester.pumpAndSettle();

      expect(container.read(introCurtainProvider).isVisible, isFalse);
    } finally {
      FlutterError.onError = original;
    }
  });
}
