import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:w51/core/notifications/push_notification_service.dart';
import 'package:w51/core/storage/local_storage.dart';
import 'package:w51/core/storage/storage_keys.dart';
import 'package:w51/features/auth/data/user_codec.dart';
import 'package:w51/features/auth/domain/entities/app_user.dart';
import 'package:w51/features/auth/presentation/providers/auth_provider.dart';
import 'package:w51/features/cart/presentation/providers/cart_provider.dart';
import 'package:w51/features/checkout/presentation/providers/checkout_provider.dart';
import 'package:w51/features/my_wedding/data/couple_codec.dart';
import 'package:w51/features/my_wedding/domain/entities/couple_profile.dart';
import 'package:w51/features/my_wedding/presentation/providers/couple_provider.dart';
import 'package:w51/features/payment/presentation/providers/payments_provider.dart';
import 'package:w51/features/vendors/presentation/providers/saved_vendors_provider.dart';
import 'package:w51/features/my_wedding/presentation/providers/avatar_provider.dart';

/// Dipantau terus oleh MyApp. Tugasnya:
/// 1. menyimpan sesi & data pasangan lokal untuk startup cepat;
/// 2. menyinkronkan keranjang ke tabel `carts` Laravel saat pengguna masuk;
/// 3. membersihkan state memori saat keluar akun (tanpa menghapus keranjang di DB).
final appStateSyncProvider = Provider<void>((ref) {
  ref.watch(pushNotificationSyncProvider);
  final storage = ref.read(localStorageProvider);

  ref.listen<AppUser?>(authProvider, (previous, next) {
    if (next == null) {
      storage.remove(kStorageUser);
    } else {
      storage.setJson(kStorageUser, UserCodec.encode(next));
    }

    if (previous == null && next != null) {
      ref.read(cartProvider.notifier).syncAfterLogin().ignore();
    } else if (previous != null && next == null) {
      ref.read(cartProvider.notifier).clear(remote: false).ignore();
      ref.read(coupleProvider.notifier).clear();
      ref.read(checkoutProvider.notifier).clear();
      ref.read(receiptProvider.notifier).clear();
      ref.read(savedVendorsProvider.notifier).clear();
      ref.read(avatarPathProvider.notifier).remove().ignore();
    }
  });

  ref.listen<CoupleProfile?>(coupleProvider, (previous, next) {
    if (next == null) {
      storage.remove(kStorageCouple);
    } else {
      storage.setJson(kStorageCouple, CoupleCodec.encode(next));
    }
  });
});
