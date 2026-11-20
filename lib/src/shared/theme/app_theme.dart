import 'package:car_rental_mobile/src/shared/theme/app_tokens.dart';
import 'package:flutter/material.dart';

const _lightScheme = ColorScheme(
  brightness: Brightness.light,
  primary: Color(0xFF0950C3),
  onPrimary: Color(0xFFFFFFFF),
  secondary: Color(0xFFEAEDF0),
  onSecondary: Color(0xFF0F172A),
  error: Color(0xFFD02536),
  onError: Color(0xFFF8FAFC),
  surface: Color(0xFFFFFFFF),
  onSurface: Color(0xFF020817),
  onSurfaceVariant: Color(0xFF5A687D),
  outline: Color(0xFFE2E8F0),
  outlineVariant: Color(0xFFE2E8F0),
  surfaceContainerHighest: Color(0xFFEAEDF0),
);

const _darkScheme = ColorScheme(
  brightness: Brightness.dark,
  primary: Color(0xFF4190F1),
  onPrimary: Color(0xFF0F0F0F),
  secondary: Color(0xFF202022),
  onSecondary: Color(0xFFF5F5F5),
  error: Color(0xFFE45858),
  onError: Color(0xFF0F0F0F),
  surface: Color(0xFF151516),
  onSurface: Color(0xFFF5F5F5),
  onSurfaceVariant: Color(0xFFA3A3A8),
  outline: Color(0xFF28282A),
  outlineVariant: Color(0xFF28282A),
  surfaceContainerHighest: Color(0xFF202022),
);

ThemeData buildAppTheme() => _build(_lightScheme, AppTokens.light);

ThemeData buildAppDarkTheme() => _build(_darkScheme, AppTokens.dark);

ThemeData _build(ColorScheme scheme, AppTokens tokens) {
  final inputRadius = BorderRadius.circular(tokens.radiusMd);
  OutlineInputBorder border(Color color, {double width = 1}) {
    return OutlineInputBorder(
      borderRadius: inputRadius,
      borderSide: BorderSide(color: color, width: width),
    );
  }

  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: scheme.surface,
    useMaterial3: true,
    extensions: [tokens],
    inputDecorationTheme: InputDecorationTheme(
      isDense: false,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      hintStyle: TextStyle(color: scheme.onSurfaceVariant),
      border: border(scheme.outline),
      enabledBorder: border(scheme.outline),
      focusedBorder: border(scheme.primary, width: 2),
      errorBorder: border(scheme.error),
      focusedErrorBorder: border(scheme.error, width: 2),
      disabledBorder: border(scheme.outline),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(48),
        shape: RoundedRectangleBorder(borderRadius: inputRadius),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(48),
        foregroundColor: scheme.onSurface,
        side: BorderSide(color: scheme.outline),
        shape: RoundedRectangleBorder(borderRadius: inputRadius),
        textStyle: const TextStyle(fontWeight: FontWeight.w500, fontSize: 16),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 48),
        foregroundColor: scheme.primary,
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
  );
}
