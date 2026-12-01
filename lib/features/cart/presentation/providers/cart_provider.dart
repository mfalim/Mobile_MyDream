import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:w51/app/providers/api_providers.dart';
import 'package:w51/core/config/app_config.dart';
import 'package:w51/core/errors/app_exceptions.dart';
import 'package:w51/features/auth/presentation/providers/auth_provider.dart';
import 'package:w51/features/cart/domain/entities/cart_item.dart';
import 'package:w51/features/cart/domain/entities/custom_vendor_item.dart';
import 'package:w51/features/packages/data/models/wedding_package_model.dart';

/// MOCK: DP tetap untuk prototype. Pada mode API dihitung 10% dari kontrak.
const kDownPayment = 1000000;

/// Aturan sistem (sama dengan website): pesanan custom minimal 2 vendor.
const kMinCustomVendors = 2;

const kPackageConflictMessage =
    'Anda sudah memilih paket. Hapus paket terlebih dahulu untuk menambah vendor custom.';

class CartState {
  const CartState({
    this.items = const [],
    this.customVendors = const [],
  });

  /// Mapping langsung respons `GET/POST/DELETE /api/cart` Laravel (tabel `carts` & `cart_vendor`).
  factory CartState.fromApi(Map<String, dynamic> data) {
    final cartMeta = data['cart'] is Map
        ? Map<String, dynamic>.from(data['cart'] as Map)
        : const <String, dynamic>{};
    final type = cartMeta['type']?.toString();

    if (type == 'package' && data['package'] is Map) {
      final pkg = WeddingPackageModel.fromJson(
        Map<String, dynamic>.from(data['package'] as Map),
      );
      return CartState(items: [CartItem.fromPackage(pkg)]);
    }

    if (type == 'custom' && data['vendors'] is List) {
      final vendors = [
        for (final raw in (data['vendors'] as List).whereType<Map>())
          CustomVendorItem.fromJson(Map<String, dynamic>.from(raw)),
      ].where((v) => v.vendorId.isNotEmpty).toList();
      return CartState(customVendors: vendors);
    }

    return const CartState();
  }

  /// Paket pernikahan aktif di keranjang (maksimal 1 sesuai kolom `carts.package_id`).
  final List<CartItem> items;

  /// Vendor yang dipilih untuk Custom Order (tabel pivot `cart_vendor`).
  final List<CustomVendorItem> customVendors;

  bool get isEmpty => items.isEmpty && customVendors.isEmpty;

  // ---- Paket ----
  List<CartItem> get selected => items.where((i) => i.selected).toList();
  int get subtotal => selected.fold(0, (sum, i) => sum + i.price);
  int get total => subtotal;

  // ---- Custom Order ----
  int get customSubtotal => customVendors.fold(0, (sum, v) => sum + v.price);
  bool get customReady => customVendors.length >= kMinCustomVendors;
  int get customTotal => customSubtotal;

  CartItem? get customOrderItem =>
      customReady ? CartItem.custom(customVendors) : null;

  CartItem? orderItemFor(String id) => id == kCustomOrderId
      ? customOrderItem
      : items.where((i) => i.vendorId == id).firstOrNull;

  int get orderCount => items.length + (customVendors.isEmpty ? 0 : 1);

  CartState copyWith({
    List<CartItem>? items,
    List<CustomVendorItem>? customVendors,
  }) =>
      CartState(
        items: items ?? this.items,
        customVendors: customVendors ?? this.customVendors,
      );
}

final cartProvider = NotifierProvider<CartController, CartState>(
  CartController.new,
);

class CartController extends Notifier<CartState> {
  @override
  CartState build() {
    if (!AppConfig.useMockData) {
      Future.microtask(refresh);
    }
    return const CartState();
  }

  Future<bool> _canSyncRemote() async {
    final user = ref.read(authProvider);
    if (user != null && user.role != null && user.role != 'client') {
      return false;
    }
    try {
      final token = await ref.read(tokenStorageProvider).read();
      return token != null && token.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  void _applyRemote(Object? raw) {
    if (raw is Map) {
      state = CartState.fromApi(Map<String, dynamic>.from(raw));
    }
  }

  Future<void> refresh() async {
    if (!await _canSyncRemote()) return;
    try {
      final raw = await ref.read(apiClientProvider).get('/cart');
      _applyRemote(raw);
    } catch (_) {
      // Abaikan gangguan jaringan sementara saat pemuatan latar belakang
    }
  }

  Future<void> syncAfterLogin() async {
    if (!await _canSyncRemote()) return;
    final pendingPackage = state.items.firstOrNull;
    final pendingVendors = List<CustomVendorItem>.from(state.customVendors);

    try {
      final api = ref.read(apiClientProvider);
      if (pendingPackage != null) {
        final raw = await api.post(
          '/cart/packages/${Uri.encodeComponent(pendingPackage.vendorId)}',
        );
        _applyRemote(raw);
        return;
      }
      if (pendingVendors.isNotEmpty) {
        Object? lastRaw;
        for (final v in pendingVendors) {
          lastRaw = await api.post(
            '/cart/vendors/${Uri.encodeComponent(v.vendorId)}',
          );
        }
        if (lastRaw != null) _applyRemote(lastRaw);
        return;
      }
      await refresh();
    } catch (_) {
      await refresh();
    }
  }

  Future<void> add(CartItem item) async {
    final previous = state;
    state = state.copyWith(items: [item], customVendors: const []);

    if (!await _canSyncRemote()) return;
    try {
      final raw = await ref
          .read(apiClientProvider)
          .post('/cart/packages/${Uri.encodeComponent(item.vendorId)}');
      _applyRemote(raw);
    } catch (_) {
      state = previous;
      rethrow;
    }
  }

  void toggle(String vendorId) {
    state = state.copyWith(
      items: [
        for (final i in state.items)
          i.vendorId == vendorId ? i.copyWith(selected: !i.selected) : i,
      ],
    );
  }

  Future<void> remove(String vendorId) async {
    final previous = state;
    if (vendorId == kCustomOrderId) {
      state = state.copyWith(customVendors: const []);
    } else {
      state = state.copyWith(
        items: state.items.where((i) => i.vendorId != vendorId).toList(),
      );
    }

    if (!await _canSyncRemote()) return;
    try {
      final raw = await ref.read(apiClientProvider).delete('/cart');
      _applyRemote(raw);
    } catch (_) {
      state = previous;
      rethrow;
    }
  }

  Future<void> addCustomVendor(CustomVendorItem vendor) async {
    if (state.items.isNotEmpty) {
      throw const ValidationException(kPackageConflictMessage);
    }
    if (state.customVendors.any((v) => v.vendorId == vendor.vendorId)) return;

    final previous = state;
    state = state.copyWith(customVendors: [...state.customVendors, vendor]);

    if (!await _canSyncRemote()) return;
    try {
      final raw = await ref
          .read(apiClientProvider)
          .post('/cart/vendors/${Uri.encodeComponent(vendor.vendorId)}');
      _applyRemote(raw);
    } catch (_) {
      state = previous;
      rethrow;
    }
  }

  Future<void> removeCustomVendor(String vendorId) async {
    final previous = state;
    state = state.copyWith(
      customVendors:
          state.customVendors.where((v) => v.vendorId != vendorId).toList(),
    );

    if (!await _canSyncRemote()) return;
    try {
      final raw = await ref
          .read(apiClientProvider)
          .delete('/cart/vendors/${Uri.encodeComponent(vendorId)}');
      _applyRemote(raw);
    } catch (_) {
      state = previous;
      rethrow;
    }
  }

  Future<void> clear({bool remote = true}) async {
    final previous = state;
    state = const CartState();

    if (!remote || !await _canSyncRemote()) return;
    try {
      final raw = await ref.read(apiClientProvider).delete('/cart');
      _applyRemote(raw);
    } catch (_) {
      state = previous;
      rethrow;
    }
  }
}
