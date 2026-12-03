import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:w51/core/config/app_config.dart';

import 'app/app.dart';
import 'core/storage/local_storage.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final prefs = await SharedPreferences.getInstance();
  runApp(
    ProviderScope(
      overrides: [
        localStorageProvider.overrideWithValue(SharedPrefsStorage(prefs)),
      ],
      child: const MyApp(),
    ),
  );

  // Tunda inisialisasi GoogleSignIn 3 detik setelah startup agar JNI / Play Services
  // tidak membebani CPU & main thread saat animasi tirai cold-start berjalan.
  final isSupportedPlatform = kIsWeb || Platform.isAndroid || Platform.isIOS;
  if (isSupportedPlatform) {
    unawaited(
      Future<void>.delayed(const Duration(seconds: 3), () async {
        try {
          await GoogleSignIn.instance.initialize(
            serverClientId: AppConfig.googleServerClientId.isEmpty
                ? null
                : AppConfig.googleServerClientId,
          );
        } catch (e) {
          debugPrint('GoogleSignIn.initialize failed: $e');
        }
      }),
    );
  }
}
