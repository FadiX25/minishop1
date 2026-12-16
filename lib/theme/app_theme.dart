import 'package:flutter/material.dart';

/// Mode choisi par l'utilisateur (suit le système au démarrage).
final themeMode = ValueNotifier<ThemeMode>(ThemeMode.system);

ThemeData buildTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final scheme =
      ColorScheme.fromSeed(
        seedColor: const Color(0xFFEA580C),
        brightness: brightness,
      ).copyWith(
        primary: Color(dark ? 0xFFFF9F5A : 0xFFC2410C),
        onPrimary: Color(dark ? 0xFF3A1600 : 0xFFFFFFFF),
        primaryContainer: Color(dark ? 0xFF4A250C : 0xFFFFEADB),
        onPrimaryContainer: Color(dark ? 0xFFFFDCC4 : 0xFF7C2D12),
        surface: Color(dark ? 0xFF14100D : 0xFFFFF8F3),
        surfaceContainer: Color(dark ? 0xFF221C17 : 0xFFFFFFFF),
        onSurface: Color(dark ? 0xFFF7EFE9 : 0xFF231A14),
        onSurfaceVariant: Color(dark ? 0xFFC5B5A9 : 0xFF6F6058),
        outlineVariant: Color(dark ? 0xFF3A3029 : 0xFFF1E2D7),
      );
  final rounded = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(14),
  );
  OutlineInputBorder field(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: color, width: width),
      );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: scheme.surface,
    fontFamily: 'Segoe UI',
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      foregroundColor: scheme.onSurface,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.surfaceContainer,
      enabledBorder: field(scheme.outlineVariant),
      focusedBorder: field(scheme.primary, 2),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        shape: rounded,
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: rounded,
    ),
  );
}
