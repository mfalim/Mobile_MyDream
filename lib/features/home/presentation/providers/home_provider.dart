import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:w51/core/config/app_config.dart';
import 'package:w51/features/home/data/datasources/home_mock_datasource.dart';
import 'package:w51/features/home/data/home_composer.dart';
import 'package:w51/features/home/data/repositories/home_repository_impl.dart';
import 'package:w51/features/home/domain/entities/home_entities.dart';
import 'package:w51/features/home/domain/repositories/home_repository.dart';
import 'package:w51/features/inspirations/domain/entities/inspiration_entities.dart';
import 'package:w51/features/inspirations/presentation/providers/inspirations_provider.dart';
import 'package:w51/features/packages/domain/entities/wedding_package.dart';
import 'package:w51/features/packages/presentation/providers/packages_provider.dart';
import 'package:w51/features/vendors/presentation/providers/vendors_provider.dart';

final homeRepositoryProvider = Provider<HomeRepository>(
  (ref) => HomeRepositoryImpl(
    vendors: ref.watch(vendorsRepositoryProvider),
    packages: ref.watch(packagesRepositoryProvider),
    inspirations: ref.watch(inspirationsRepositoryProvider),
    progress: AppConfig.useMockData ? const HomeMockDatasource() : null,
  ),
);

Future<T> _safeOrElse<T>(Future<T> future, T fallback) async {
  try {
    return await future;
  } catch (_) {
    return fallback;
  }
}

/// Merakit data Home langsung dari provider fitur (vendorsDataProvider,
/// packagesProvider, inspirationsDataProvider) agar cache datanya langsung
/// terpakai saat pengguna berpindah ke tab Vendors, Events, Artikel, atau Paket
/// tanpa melakukan request API berulang.
final homeDataProvider = FutureProvider<HomeData>((ref) async {
  final vendorsFuture = ref.watch(vendorsDataProvider.future);
  final packagesFuture = _safeOrElse<List<WeddingPackage>>(
    ref.watch(packagesProvider.future),
    const [],
  );
  final inspirationsFuture = _safeOrElse<InspirationsData?>(
    ref.watch(inspirationsDataProvider.future),
    null,
  );
  final progressFuture = AppConfig.useMockData
      ? _safeOrElse<WeddingCountdown?>(
          const HomeMockDatasource().fetchProgress(),
          null,
        )
      : Future<WeddingCountdown?>.value();

  return HomeComposer.compose(
    vendors: await vendorsFuture,
    packages: await packagesFuture,
    inspirations: await inspirationsFuture,
    progress: await progressFuture,
  );
});
