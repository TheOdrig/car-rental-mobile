import 'package:flutter/material.dart';

@immutable
class AppTokens extends ThemeExtension<AppTokens> {
  const AppTokens({
    required this.dangerSubtle,
    required this.dangerSubtleForeground,
    required this.successSubtle,
    required this.successSubtleForeground,
    required this.success,
    required this.warningSubtle,
    required this.warningSubtleForeground,
    required this.primarySubtle,
    required this.primarySubtleForeground,
    required this.radiusMd,
    required this.radiusLg,
  });

  static const light = AppTokens(
    dangerSubtle: Color(0xFFFDE7EA),
    dangerSubtleForeground: Color(0xFF931A26),
    successSubtle: Color(0xFFE3F7EC),
    successSubtleForeground: Color(0xFF0F572D),
    success: Color(0xFF197640),
    warningSubtle: Color(0xFFFEF2CD),
    warningSubtleForeground: Color(0xFF6B3B06),
    primarySubtle: Color(0xFFDDE9FD),
    primarySubtleForeground: Color(0xFF063888),
    radiusMd: 6,
    radiusLg: 8,
  );

  static const dark = AppTokens(
    dangerSubtle: Color(0xFF371518),
    dangerSubtleForeground: Color(0xFFF68E98),
    successSubtle: Color(0xFF153221),
    successSubtleForeground: Color(0xFF81DAA6),
    success: Color(0xFF39C674),
    warningSubtle: Color(0xFF362A12),
    warningSubtleForeground: Color(0xFFF7D264),
    primarySubtle: Color(0xFF14273D),
    primarySubtleForeground: Color(0xFF84B7F6),
    radiusMd: 6,
    radiusLg: 8,
  );

  final Color dangerSubtle;
  final Color dangerSubtleForeground;
  final Color successSubtle;
  final Color successSubtleForeground;
  final Color success;
  final Color warningSubtle;
  final Color warningSubtleForeground;
  final Color primarySubtle;
  final Color primarySubtleForeground;
  final double radiusMd;
  final double radiusLg;

  @override
  AppTokens copyWith({
    Color? dangerSubtle,
    Color? dangerSubtleForeground,
    Color? successSubtle,
    Color? successSubtleForeground,
    Color? success,
    Color? warningSubtle,
    Color? warningSubtleForeground,
    Color? primarySubtle,
    Color? primarySubtleForeground,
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
      success: success ?? this.success,
      warningSubtle: warningSubtle ?? this.warningSubtle,
      warningSubtleForeground:
          warningSubtleForeground ?? this.warningSubtleForeground,
      primarySubtle: primarySubtle ?? this.primarySubtle,
      primarySubtleForeground:
          primarySubtleForeground ?? this.primarySubtleForeground,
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
      success: Color.lerp(success, other.success, t)!,
      warningSubtle: Color.lerp(warningSubtle, other.warningSubtle, t)!,
      warningSubtleForeground: Color.lerp(
        warningSubtleForeground,
        other.warningSubtleForeground,
        t,
      )!,
      primarySubtle: Color.lerp(primarySubtle, other.primarySubtle, t)!,
      primarySubtleForeground: Color.lerp(
        primarySubtleForeground,
        other.primarySubtleForeground,
        t,
      )!,
      radiusMd: radiusMd,
      radiusLg: radiusLg,
    );
  }
}
