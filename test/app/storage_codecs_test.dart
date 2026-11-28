import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:w51/features/auth/data/user_codec.dart';
import 'package:w51/features/auth/domain/entities/app_user.dart';
import 'package:w51/features/my_wedding/data/couple_codec.dart';
import 'package:w51/features/my_wedding/domain/entities/couple_profile.dart';

/// Seperti penyimpanan sungguhan: lewat teks JSON, bukan objek langsung.
Map<String, dynamic> _roundTrip(Map<String, dynamic> json) =>
    jsonDecode(jsonEncode(json)) as Map<String, dynamic>;

void main() {
  group('UserCodec', () {
    test('bolak-balik tanpa kehilangan data', () {
      const user = AppUser(
        id: 'u1',
        name: 'Dewi',
        email: 'dewi@mail.com',
        hasPassword: false,
        avatarUrl: 'https://example.com/a.jpg',
      );
      final back = UserCodec.decode(_roundTrip(UserCodec.encode(user)))!;
      expect(back.id, 'u1');
      expect(back.name, 'Dewi');
      expect(back.email, 'dewi@mail.com');
      expect(back.hasPassword, isFalse);
      expect(back.avatarUrl, 'https://example.com/a.jpg');
    });

    test('versi lama, tidak lengkap, atau kosong menjadi null', () {
      expect(UserCodec.decode(null), isNull);
      expect(UserCodec.decode({'v': 99, 'id': 'u', 'name': 'x', 'email': 'e'}),
          isNull);
      expect(UserCodec.decode({'v': 1, 'id': 'u', 'name': 'x'}), isNull);
    });
  });

  group('CoupleCodec', () {
    test('bolak-balik; tanggal hanya hari (tanpa jam)', () {
      final couple = CoupleProfile(
        brideName: 'Dewi Mayang',
        groomName: 'Dimas Arkan',
        weddingDate: DateTime(2030, 5, 7),
      );
      final back = CoupleCodec.decode(_roundTrip(CoupleCodec.encode(couple)))!;
      expect(back.brideName, 'Dewi Mayang');
      expect(back.groomName, 'Dimas Arkan');
      expect(back.weddingDate, DateTime(2030, 5, 7));
      expect(CoupleCodec.encode(couple)['wedding_date'], '2030-05-07');
    });

    test('tanggal rusak atau nama kosong menjadi null', () {
      expect(
          CoupleCodec.decode({
            'v': 1,
            'bride_name': 'A',
            'groom_name': 'B',
            'wedding_date': 'bukan-tanggal'
          }),
          isNull);
      expect(
          CoupleCodec.decode({
            'v': 1,
            'bride_name': '',
            'groom_name': 'B',
            'wedding_date': '2030-01-01'
          }),
          isNull);
    });
  });
}
