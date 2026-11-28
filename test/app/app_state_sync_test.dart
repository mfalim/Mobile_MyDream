import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:w51/app/providers/app_state_sync.dart';
import 'package:w51/core/storage/local_storage.dart';
import 'package:w51/core/storage/storage_keys.dart';
import 'package:w51/features/auth/presentation/providers/auth_provider.dart';
import 'package:w51/features/cart/domain/entities/cart_item.dart';
import 'package:w51/features/cart/presentation/providers/cart_provider.dart';
import 'package:w51/features/checkout/domain/entities/checkout_details.dart';
import 'package:w51/features/checkout/presentation/providers/checkout_provider.dart';
import 'package:w51/features/my_wedding/domain/entities/couple_profile.dart';
import 'package:w51/features/my_wedding/presentation/providers/couple_provider.dart';
import 'package:w51/features/packages/data/datasources/packages_mock_datasource.dart';

ProviderContainer _launch(LocalStorage storage) {
  final container = ProviderContainer(
    overrides: [localStorageProvider.overrideWithValue(storage)],
  );
  addTearDown(container.dispose);
  container.read(appStateSyncProvider);
  return container;
}

Future<CartItem> _package() async => CartItem.fromPackage(
      await PackagesMockDatasource().fetch('pkg-intimate-bali'),
    );

void main() {
  test('sesi user dan pasangan tersimpan di lokal, keranjang tidak di localStorage', () async {
    final storage = MemoryLocalStorage();
    final first = _launch(storage);

    first.read(authProvider.notifier).signInDemo(email: 'dewi@mail.com');
    first.read(authProvider.notifier).updateName('Dewi Putri');
    await first.read(coupleProvider.notifier).save(
          CoupleProfile(
            brideName: 'Dewi Mayang',
            groomName: 'Dimas Arkan',
            weddingDate: DateTime(2030, 5, 17, 14, 30),
          ),
        );
    await first.read(cartProvider.notifier).add(await _package());

    final second = _launch(storage);

    final user = second.read(authProvider)!;
    expect(user.name, 'Dewi Putri');
    expect(user.email, 'dewi@mail.com');

    final couple = second.read(coupleProvider)!;
    expect(couple.brideName, 'Dewi Mayang');
    expect(couple.weddingDate, DateTime(2030, 5, 17));

    // Keranjang kini bersumber dari tabel `carts` server, bukan localStorage.
    expect(second.read(cartProvider).isEmpty, isTrue);
  });

  test('keluar membersihkan sesi, pasangan, checkout, dan state memori keranjang', () async {
    final storage = MemoryLocalStorage();
    final first = _launch(storage);
    first.read(authProvider.notifier).signInDemo(email: 'dewi@mail.com');
    await first.read(coupleProvider.notifier).save(
          CoupleProfile(
            brideName: 'Dewi',
            groomName: 'Dimas',
            weddingDate: DateTime(2030, 1, 1),
          ),
        );
    await first.read(cartProvider.notifier).add(await _package());
    first.read(checkoutProvider.notifier).save(
          CheckoutDetails(
            vendorId: 'pkg-intimate-bali',
            brideName: 'Dewi',
            groomName: 'Dimas',
            eventDate: DateTime(2030, 1, 1),
            venueName: 'Gedung',
            venueAddress: 'Jalan Raya No. 1',
            venueCity: 'Badung',
            venueProvince: 'Bali',
            guestCount: 80,
            notes: '',
          ),
        );
    expect(storage.getString(kStorageUser), isNotNull);

    await first.read(authProvider.notifier).signOut();

    expect(first.read(cartProvider).isEmpty, isTrue);
    expect(first.read(coupleProvider), isNull);
    expect(first.read(checkoutProvider), isNull);
    expect(storage.getString(kStorageUser), isNull);
    expect(storage.getString(kStorageCouple), isNull);
  });

  test('data rusak atau berformat lama diabaikan, aplikasi tetap terbuka', () {
    final storage = MemoryLocalStorage();
    storage.setString(
      kStorageUser,
      jsonEncode({'v': 99, 'id': 'u', 'name': 'x', 'email': 'e'}),
    );
    storage.setString(kStorageCouple, '[]');

    final container = _launch(storage);
    expect(container.read(authProvider), isNull);
    expect(container.read(coupleProvider), isNull);
    expect(container.read(cartProvider).isEmpty, isTrue);
  });
}
