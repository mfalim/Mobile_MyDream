import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:w51/app/providers/api_providers.dart';
import 'package:w51/core/errors/app_exceptions.dart';
import 'package:w51/core/storage/token_storage.dart';
import 'package:w51/features/cart/domain/entities/cart_item.dart';
import 'package:w51/features/cart/domain/entities/custom_vendor_item.dart';
import 'package:w51/features/cart/presentation/providers/cart_provider.dart';

import '../../helpers/fake_api.dart';

CartItem _item(String id, int price) => CartItem(
      vendorId: id,
      providerName: 'Provider',
      providerSubtitle: 'Official Partner',
      location: 'Bali',
      packageTitle: 'Paket $id',
      paxIncluded: 100,
      price: price,
      originalPrice: price + 1000000,
      savingsBadge: 'Hemat',
      inclusionSummary: 'Ringkasan',
      cashbackPoints: 100,
      cashbackPercent: 2.5,
      installmentMonths: 24,
    );

CustomVendorItem _vendor(String id, int price) => CustomVendorItem(
      vendorId: id,
      name: 'Vendor $id',
      category: 'Venue',
      location: 'Bali',
      price: price,
    );

void main() {
  late ProviderContainer container;

  setUp(() {
    container = ProviderContainer();
    addTearDown(container.dispose);
  });

  CartController controller() => container.read(cartProvider.notifier);
  CartState state() => container.read(cartProvider);

  test('keranjang kosong: total 0', () {
    expect(state().items, isEmpty);
    expect(state().subtotal, 0);
    expect(state().total, 0);
  });

  test('satu paket aktif: memilih paket baru menggantikan paket lama', () async {
    await controller().add(_item('a', 100000000));
    expect(state().items.single.vendorId, 'a');

    await controller().add(_item('b', 247459800));
    expect(state().items.single.vendorId, 'b');
    expect(state().subtotal, 247459800);
    expect(state().total, 247459800);
  });

  test('item yang tidak dicentang tidak dihitung', () async {
    await controller().add(_item('a', 100000000));
    controller().toggle('a');
    expect(state().selected, isEmpty);
    expect(state().total, 0);
  });

  test('menolak tambah vendor custom bila paket sudah dipilih (aturan tabel carts)', () async {
    await controller().add(_item('paket-1', 90000000));
    expect(
      () => controller().addCustomVendor(_vendor('v1', 10000000)),
      throwsA(isA<ValidationException>()),
    );
  });

  group('custom order', () {
    test('baru siap setelah $kMinCustomVendors vendor', () async {
      await controller().addCustomVendor(_vendor('a', 10000000));
      await controller().addCustomVendor(_vendor('b', 20000000));
      expect(state().customReady, isFalse);
      expect(state().customOrderItem, isNull);

      await controller().addCustomVendor(_vendor('c', 30000000));
      expect(state().customReady, isTrue);
      final item = state().customOrderItem!;
      expect(item.isCustom, isTrue);
      expect(item.vendorId, kCustomOrderId);
      expect(item.price, 60000000);
    });

    test('memilih paket mengosongkan custom order sebelumnya', () async {
      await controller().addCustomVendor(_vendor('a', 10000000));
      expect(state().customVendors.length, 1);

      await controller().add(_item('paket-1', 95000000));
      expect(state().customVendors, isEmpty);
      expect(state().items.single.vendorId, 'paket-1');
    });
  });

  test('sinkronisasi penuh dengan endpoint /api/cart Laravel', () async {
    final tokens = MemoryTokenStorage();
    await tokens.write('sanctum-test-token');

    final adapter = FakeAdapter((req) {
      if (req.method == 'POST' && req.uri.path == '/api/cart/packages/2') {
        return jsonResponse({
          'data': {
            'cart': {'type': 'package', 'package_id': 2, 'vendor_ids': []},
            'package': {
              'id': 2,
              'slug': 'paket-royal',
              'name': 'Paket Royal',
              'guest_capacity': 300,
              'price': 95000000,
              'vendors': [
                {'id': 10, 'name': 'Vendor A', 'category': 'Dekorasi', 'price': 95000000},
              ],
            },
            'vendors': [],
            'total_price': 95000000,
          },
        });
      }
      if (req.method == 'DELETE' && req.uri.path == '/api/cart') {
        return jsonResponse({
          'data': {
            'cart': {'type': null, 'package_id': null, 'vendor_ids': []},
            'package': null,
            'vendors': [],
            'total_price': 0,
          },
        });
      }
      return jsonResponse({
        'data': {
          'cart': {'type': 'custom', 'package_id': null, 'vendor_ids': [5]},
          'package': null,
          'vendors': [
            {'id': 5, 'name': 'Sora Visual', 'category': {'name': 'Photo'}, 'city': 'Jember', 'price': 18500000},
          ],
          'total_price': 18500000,
        },
      });
    });

    final api = fakeApiClient(adapter, tokens: tokens);
    addTearDown(api.close);

    final remoteContainer = ProviderContainer(
      overrides: [
        tokenStorageProvider.overrideWithValue(tokens),
        apiClientProvider.overrideWithValue(api),
      ],
    );
    addTearDown(remoteContainer.dispose);

    final remoteCart = remoteContainer.read(cartProvider.notifier);
    await remoteCart.refresh();
    expect(remoteContainer.read(cartProvider).customVendors.single.name, 'Sora Visual');

    await remoteCart.add(_item('2', 95000000));
    expect(remoteContainer.read(cartProvider).items.single.packageTitle, 'Paket Royal');
    expect(remoteContainer.read(cartProvider).customVendors, isEmpty);

    await remoteCart.clear();
    expect(remoteContainer.read(cartProvider).isEmpty, isTrue);
  });
}
