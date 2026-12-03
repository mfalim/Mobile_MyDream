import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

abstract final class AppTypography {
  /// Dimatikan di tes widget supaya font tidak diunduh dari internet.
  static bool useGoogleFonts = true;

  static final Map<(bool, double), TextStyle> _headingCache = {};
  static TextStyle? _eyebrowGoogle;
  static const TextStyle _eyebrowBase = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w600,
    letterSpacing: 1.0,
    color: AppColors.primary,
  );

  // Serif untuk judul (Playfair Display) — di-cache agar tidak membuat objek
  // GoogleFonts baru berulang kali di tiap kartu saat scroll.
  static TextStyle heading(double size) {
    final key = (useGoogleFonts, size);
    final cached = _headingCache[key];
    if (cached != null) return cached;

    final base = TextStyle(
      fontSize: size,
      fontWeight: FontWeight.w600,
      color: AppColors.textPrimary,
      height: 1.2,
    );
    final resolved =
        useGoogleFonts ? GoogleFonts.playfairDisplay(textStyle: base) : base;
    _headingCache[key] = resolved;
    return resolved;
  }

  // Label kecil uppercase di atas judul, mis. "KURASI SPESIALIS"
  static TextStyle get eyebrow {
    if (!useGoogleFonts) return _eyebrowBase;
    return _eyebrowGoogle ??=
        GoogleFonts.plusJakartaSans(textStyle: _eyebrowBase);
  }

  /// TextTheme Flutter + font Plus Jakarta Sans. Dibangun manual karena
  /// GoogleFonts.*TextTheme() mengembalikan tipe TextTheme milik material_ui,
  /// bukan milik Flutter.
  static TextTheme get textTheme {
    final base = ThemeData(useMaterial3: true).textTheme.apply(
          bodyColor: AppColors.textPrimary,
          displayColor: AppColors.textPrimary,
        );

    TextStyle? font(TextStyle? style) {
      if (style == null) return null;
      return useGoogleFonts
          ? GoogleFonts.plusJakartaSans(textStyle: style)
          : style;
    }

    return base.copyWith(
      displayLarge: font(base.displayLarge),
      displayMedium: font(base.displayMedium),
      displaySmall: font(base.displaySmall),
      headlineLarge: font(base.headlineLarge),
      headlineMedium: heading(28),
      headlineSmall: heading(24),
      titleLarge: heading(22),
      titleMedium: font(base.titleMedium),
      titleSmall: font(base.titleSmall),
      bodyLarge: font(base.bodyLarge),
      bodyMedium: font(base.bodyMedium),
      bodySmall: font(base.bodySmall),
      labelLarge: font(base.labelLarge),
      labelMedium: font(base.labelMedium),
      labelSmall: font(base.labelSmall),
    );
  }
}
