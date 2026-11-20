import 'package:flutter/material.dart';

@immutable
class AppTokens extends ThemeExtension<AppTokens> {
  const AppTokens({
    required this.dangerSubtle,
    required this.dangerSubtleForeground,
    required this.successSubtle,
    required this.successSubtleForeground,
    required this.radiusMd,
    required this.radiusLg,
  });

  static const light = AppTokens(
    dangerSubtle: Color(0xFFFDE7EA),
    dangerSubtleForeground: Color(0xFF931A26),
    successSubtle: Color(0xFFE3F7EC),
    successSubtleForeground: Color(0xFF0F572D),
    radiusMd: 6,
    radiusLg: 8,
  );

  static const dark = AppTokens(
    dangerSubtle: Color(0xFF371518),
    dangerSubtleForeground: Color(0xFFF68E98),
    successSubtle: Color(0xFF153221),
    successSubtleForeground: Color(0xFF81DAA6),
    radiusMd: 6,
    radiusLg: 8,
  );

  final Color dangerSubtle;
  final Color dangerSubtleForeground;
  final Color successSubtle;
  final Color successSubtleForeground;
  final double radiusMd;
  final double radiusLg;

  @override
  AppTokens copyWith({
    Color? dangerSubtle,
    Color? dangerSubtleForeground,
    Color? successSubtle,
    Color? successSubtleForeground,
    double? radiusMd,
    double? radiusLg,
  }) {
    return AppTokens(
      dangerSubtle: dangerSubtle ?? this.dangerSubtle,
      dangerSubtleForeground:
          dangerSubtleForeground ?? this.dangerSubtleForeground,
      successSubtle: successSubtle ?? this.successSubtle,
      successSubtleForeground:
          successSubtleForeground ?? this.successSubtleForeground,
      radiusMd: radiusMd ?? this.radiusMd,
      radiusLg: radiusLg ?? this.radiusLg,
    );
  }

  @override
  AppTokens lerp(ThemeExtension<AppTokens>? other, double t) {
    if (other is! AppTokens) return this;
    return AppTokens(
      dangerSubtle: Color.lerp(dangerSubtle, other.dangerSubtle, t)!,
      dangerSubtleForeground: Color.lerp(
        dangerSubtleForeground,
        other.dangerSubtleForeground,
        t,
      )!,
      successSubtle: Color.lerp(successSubtle, other.successSubtle, t)!,
      successSubtleForeground: Color.lerp(
        successSubtleForeground,
        other.successSubtleForeground,
        t,
      )!,
      radiusMd: radiusMd,
      radiusLg: radiusLg,
    );
  }
}
