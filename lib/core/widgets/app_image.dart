import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:w51/core/config/app_config.dart';
import 'package:w51/core/widgets/image_placeholder.dart';
import 'package:w51/core/widgets/intro_curtain.dart';

/// Gambar dari URL dengan disk + memory cache terukur agar tidak mengunduh ulang
/// saat berpindah halaman atau scroll bolak-balik.
class AppImage extends StatelessWidget {
  const AppImage({
    this.url,
    this.icon = Icons.photo_outlined,
    this.fit = BoxFit.cover,
    this.cacheWidth = 640,
    super.key,
  });

  final String? url;
  final IconData icon;
  final BoxFit fit;
  final int? cacheWidth;

  static final CacheManager _cacheManager = CacheManager(
    Config(
      'mydream_image_cache',
      stalePeriod: const Duration(days: 7),
      maxNrOfCacheObjects: 250,
    ),
  );

  static bool get _isFlutterTest =>
      !kIsWeb && Platform.environment.containsKey('FLUTTER_TEST');

  static String? resolveUrl(String? raw) {
    final trimmed = raw?.trim();
    if (trimmed == null || trimmed.isEmpty || trimmed.startsWith('data:')) {
      return null;
    }
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    final base = AppConfig.apiBaseUrl.replaceFirst(RegExp(r'/api/?$'), '');
    final rel = trimmed.replaceFirst(RegExp(r'^/+'), '');
    if (rel.startsWith('storage/') || rel.startsWith('images/')) {
      return '$base/$rel';
    }
    return '$base/storage/$rel';
  }

  @override
  Widget build(BuildContext context) {
    final u = resolveUrl(url);
    if (u == null || u.isEmpty || IntroCurtainScope.isCoveringOf(context)) {
      return ImagePlaceholder(icon: icon);
    }

    if (_isFlutterTest) {
      return Image.network(
        u,
        fit: fit,
        cacheWidth: cacheWidth,
        filterQuality: FilterQuality.low,
        loadingBuilder: (context, child, progress) =>
            progress == null ? child : ImagePlaceholder(icon: icon),
        errorBuilder: (context, error, stack) => ImagePlaceholder(icon: icon),
      );
    }

    return CachedNetworkImage(
      imageUrl: u,
      cacheManager: _cacheManager,
      fit: fit,
      memCacheWidth: cacheWidth,
      filterQuality: FilterQuality.low,
      fadeInDuration: const Duration(milliseconds: 120),
      fadeOutDuration: Duration.zero,
      placeholderFadeInDuration: Duration.zero,
      placeholder: (context, _) => ImagePlaceholder(icon: icon),
      errorWidget: (context, _, __) => ImagePlaceholder(icon: icon),
    );
  }
}
