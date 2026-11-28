import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:w51/app/providers/api_providers.dart';
import 'package:w51/core/config/app_config.dart';
import 'package:w51/core/errors/app_exceptions.dart';
import 'package:w51/core/storage/local_storage.dart';
import 'package:w51/core/storage/storage_keys.dart';
import 'package:w51/core/widgets/intro_curtain.dart';
import 'package:w51/features/auth/data/user_codec.dart';
import 'package:w51/features/my_wedding/presentation/providers/couple_provider.dart';

import '../../domain/entities/app_user.dart';

/// Status login. `null` berarti tamu (belum login).
final authProvider = NotifierProvider<AuthController, AppUser?>(
  AuthController.new,
);

class AuthController extends Notifier<AppUser?> {
  @override
  AppUser? build() {
    // 1. Pulihkan sesi dari penyimpanan lokal untuk startup instan
    final cached = UserCodec.decode(
      ref.read(localStorageProvider).getJson(kStorageUser),
    );

    // 2. Di mode API, periksa dan sinkronkan sesi terbaru via GET /me (auth:sanctum)
    if (!AppConfig.useMockData) {
      Future.microtask(() => checkSession());
    }

    return cached;
  }

  /// Sinkronkan sesi pengguna ke server lewat GET /me (middleware auth:sanctum).
  Future<void> checkSession() async {
    final token = await ref.read(tokenStorageProvider).read();
    if (token == null || token.isEmpty) {
      if (state != null) state = null;
      return;
    }

    try {
      final client = ref.read(apiClientProvider);
      final dynamic raw = await client.get('/me');
      if (raw is Map<String, dynamic>) {
        final userMap = raw['user'] is Map<String, dynamic>
            ? raw['user'] as Map<String, dynamic>
            : raw;
        final role = (raw['role'] ?? userMap['role'])?.toString() ?? 'client';

        // Cegah admin dan vendor login di aplikasi mobile
        if (role == 'admin' || role == 'vendor') {
          await signOut();
          return;
        }

        final clientData = raw['client'] is Map<String, dynamic>
            ? raw['client'] as Map<String, dynamic>
            : (userMap['client'] is Map<String, dynamic>
                ? userMap['client'] as Map<String, dynamic>
                : null);

        // Sinkronkan data pasangan (tabel `clients` di MySQL) terlebih dahulu
        ref
            .read(coupleProvider.notifier)
            .syncFromServer(clientData, isClientRole: role == 'client');

        final updatedUser = UserCodec.fromApiResponse({
          'user': userMap,
          'role': role,
          'member': raw['member'] ?? userMap['member'],
        });
        state = updatedUser;
        ref
            .read(localStorageProvider)
            .setJson(kStorageUser, UserCodec.encode(updatedUser));
      }
    } on UnauthorizedException {
      await signOut();
    } catch (_) {
      // Abaikan gangguan jaringan sementara agar sesi tidak hilang saat offline
    }
  }

  /// Login dengan Google secara native dan autentikasi ke Laravel Sanctum (`/api/auth/google`).
  Future<GoogleAuthResult> signInWithGoogle() async {
    final isSupportedPlatform = kIsWeb || Platform.isAndroid || Platform.isIOS;
    if (!isSupportedPlatform) {
      throw const ServerException(
        'Login Google native hanya didukung di Android dan iOS. '
        'Gunakan login Username/Email & Password pada Linux Desktop.',
      );
    }

    // 1. Autentikasi via Google Sign-In native
    final GoogleSignInAccount account =
        await GoogleSignIn.instance.authenticate();
    final String? idToken = account.authentication.idToken;

    if (idToken == null || idToken.isEmpty) {
      throw const ServerException(
        'Gagal mendapatkan ID token dari Google. '
        'Pastikan SHA-1 dan Package Name sudah terdaftar di Google Cloud Console.',
      );
    }

    // 2. Kirim ID token ke backend Laravel
    return _authenticateWithBackend({
      'id_token': idToken,
      'device_name': 'Flutter Mobile',
    });
  }

  /// Kirim payload (`id_token`) ke `POST /api/auth/google` dan simpan sesi Sanctum.
  Future<GoogleAuthResult> _authenticateWithBackend(
    Map<String, dynamic> payload,
  ) async {
    final client = ref.read(apiClientProvider);
    final dynamic raw = await client.post('/auth/google', body: payload);
    final data = raw as Map<String, dynamic>;
    return _applyAuthData(data);
  }

  /// Login dengan Username / Email + Password (`POST /api/auth/login`).
  Future<GoogleAuthResult> signInWithCredentials({
    required String login,
    required String password,
  }) async {
    final client = ref.read(apiClientProvider);
    final dynamic raw = await client.post(
      '/auth/login',
      body: {
        'login': login.trim(),
        'password': password,
        'device_name': 'Flutter Mobile',
      },
    );
    final data = raw as Map<String, dynamic>;
    return _applyAuthData(data);
  }

  /// Langkah 1 registrasi manual: validasi data & kirim kode OTP 6 digit ke email.
  Future<OtpChallenge> requestRegisterOtp({
    required String name,
    required String username,
    required String email,
    required String password,
    required String passwordConfirmation,
  }) async {
    final client = ref.read(apiClientProvider);
    final dynamic raw = await client.post(
      '/auth/register',
      body: {
        'name': name.trim(),
        'username': username.trim(),
        'email': email.trim(),
        'password': password,
        'password_confirmation': passwordConfirmation,
        'device_name': 'Flutter Mobile',
      },
    );
    return OtpChallenge.fromResponse(raw);
  }

  /// Langkah 2 registrasi manual: verifikasi OTP 6 digit, buat akun, dan login otomatis.
  Future<GoogleAuthResult> verifyRegisterOtp({
    required String challengeId,
    required String code,
  }) async {
    ref
        .read(introCurtainProvider.notifier)
        .beginLoading(subtitle: 'MEMVERIFIKASI AKUN');
    try {
      final client = ref.read(apiClientProvider);
      final dynamic raw = await client.post(
        '/auth/register/verify',
        body: {
          'challenge_id': challengeId,
          'code': code.trim(),
        },
      );
      final data = raw as Map<String, dynamic>;
      return await _applyAuthData(data);
    } catch (_) {
      ref.read(introCurtainProvider.notifier).cancel();
      rethrow;
    }
  }

  /// Langkah 1 lupa/ubah kata sandi: kirim kode OTP 6 digit ke email terdaftar.
  Future<OtpChallenge> requestPasswordResetOtp({required String email}) async {
    final client = ref.read(apiClientProvider);
    final dynamic raw = await client.post(
      '/auth/password/otp',
      body: {'email': email.trim()},
    );
    return OtpChallenge.fromResponse(raw);
  }

  /// Langkah 2 lupa/ubah kata sandi: verifikasi OTP dan simpan kata sandi baru.
  Future<void> resetPasswordWithOtp({
    required String challengeId,
    required String code,
    required String password,
    required String passwordConfirmation,
  }) async {
    final client = ref.read(apiClientProvider);
    await client.post(
      '/auth/password/reset',
      body: {
        'challenge_id': challengeId,
        'code': code.trim(),
        'password': password,
        'password_confirmation': passwordConfirmation,
      },
    );
  }

  /// Kirim ulang kode OTP (dipakai bersama untuk pendaftaran maupun reset password).
  Future<OtpChallenge> resendOtp({
    required String challengeId,
    required String purpose,
  }) async {
    final client = ref.read(apiClientProvider);
    final dynamic raw = await client.post(
      '/auth/otp/resend',
      body: {
        'challenge_id': challengeId,
        'purpose': purpose,
      },
    );
    return OtpChallenge.fromResponse(raw);
  }

  /// Simpan Sanctum token, sinkronkan profil `clients` dari MySQL, dan perbarui state `authProvider`.
  Future<GoogleAuthResult> _applyAuthData(Map<String, dynamic> data) async {
    // 1. Bangun AppUser dan periksa role
    final user = UserCodec.fromApiResponse(data);
    final role = user.role ?? 'client';

    // 2. Cegah admin dan vendor login ke mobile
    if (role == 'admin' || role == 'vendor') {
      await ref.read(tokenStorageProvider).clear();
      try {
        await GoogleSignIn.instance.signOut();
      } catch (_) {}
      state = null;
      throw RoleRestrictedException(role);
    }

    // 3. Simpan Sanctum token ke penyimpanan aman (dipakai oleh middleware auth:sanctum)
    final sanctumToken = data['token'] as String;
    await ref.read(tokenStorageProvider).write(sanctumToken);

    final nextStep = data['next_step'] as String? ?? 'dashboard';

    final userMap = data['user'] is Map<String, dynamic>
        ? data['user'] as Map<String, dynamic>
        : <String, dynamic>{};
    final clientData = data['client'] is Map<String, dynamic>
        ? data['client'] as Map<String, dynamic>
        : (userMap['client'] is Map<String, dynamic>
            ? userMap['client'] as Map<String, dynamic>
            : null);

    // 4. Sinkronkan `coupleProvider` SEBELUM mengubah `state = user`
    //    agar GoRouter redirect langsung mengenali apakah profil mempelai sudah ada di MySQL
    ref.read(coupleProvider.notifier).syncFromServer(
          nextStep == 'complete_profile' ? null : clientData,
          isClientRole: user.role == 'client',
        );

    // 5. Tampilkan tirai sesuai role tepat sebelum state authProvider berubah
    //    agar transisi ke dashboard berlangsung mulus tanpa tulisan loading awal.
    if (nextStep == 'dashboard') {
      ref.read(introCurtainProvider.notifier).reveal(
            subtitle: role == 'member' ? 'CREW WORKSPACE' : 'CLIENT PORTAL',
          );
    }

    // 6. Update state authProvider & cache lokal agar GoRouter mengarahkan ke tujuan
    state = user;
    ref
        .read(localStorageProvider)
        .setJson(kStorageUser, UserCodec.encode(user));

    return GoogleAuthResult(user: user, nextStep: nextStep);
  }

  /// Logout: hapus token Sanctum di server lalu bersihkan state lokal.
  Future<void> signOut() async {
    try {
      await ref.read(apiClientProvider).post('/logout');
    } catch (_) {}

    await ref.read(tokenStorageProvider).clear();

    try {
      await GoogleSignIn.instance.signOut();
    } catch (_) {}

    state = null;
  }

  // ── Mode prototype (hanya aktif saat USE_MOCK=true) ──────────────────────

  void signInDemo({String? email, bool viaGoogle = false}) {
    assert(AppConfig.useMockData, 'signInDemo hanya untuk mode mock');
    final mail = email ?? 'demo@example.com';
    state = AppUser(
      id: 'demo-user',
      name: mail.split('@').first,
      email: mail,
      hasPassword: !viaGoogle,
      role: 'client',
    );
  }

  void register({required String name, required String email}) {
    assert(AppConfig.useMockData, 'register hanya untuk mode mock');
    state = AppUser(id: 'demo-user', name: name, email: email, role: 'client');
  }

  void updateName(String name) {
    final user = state;
    if (user == null) return;
    state = user.copyWith(name: name);
  }

  void updateCallSign(String callSign) {
    final user = state;
    if (user == null) return;
    final updated = user.copyWith(callSign: callSign);
    state = updated;
    ref.read(localStorageProvider).setJson(kStorageUser, UserCodec.encode(updated));
  }
}

/// Hasil dari [AuthController.signInWithGoogle].
class GoogleAuthResult {
  const GoogleAuthResult({required this.user, required this.nextStep});
  final AppUser user;

  /// 'dashboard' atau 'complete_profile' (dari API Laravel).
  final String nextStep;
}

/// Metadata challenge OTP dari backend (`POST /auth/register`, `/auth/password/otp`, `/auth/otp/resend`).
class OtpChallenge {
  const OtpChallenge({
    required this.challengeId,
    required this.maskedEmail,
    this.resendWait = 60,
    this.devCode,
  });

  final String challengeId;
  final String maskedEmail;
  final int resendWait;
  final String? devCode;

  factory OtpChallenge.fromResponse(dynamic raw) {
    final map = raw is Map<String, dynamic> ? raw : <String, dynamic>{};

    return OtpChallenge(
      challengeId: (map['challenge_id'] ?? '').toString(),
      maskedEmail: (map['masked_email'] ?? '').toString(),
      resendWait: int.tryParse('${map['resend_wait'] ?? 60}') ?? 60,
      devCode: map['dev_code']?.toString(),
    );
  }
}
