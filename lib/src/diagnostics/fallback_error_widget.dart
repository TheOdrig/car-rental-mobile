import 'dart:ui' show PlatformDispatcher, Brightness;

import 'package:flutter/widgets.dart';

const fallbackErrorTitle = 'Something went wrong';
const fallbackErrorBody =
    'This part of the screen could not be shown. '
    'Go back and try again, or restart the app.';

Widget buildFallbackErrorWidget(FlutterErrorDetails details) {
  final dark =
      PlatformDispatcher.instance.platformBrightness == Brightness.dark;
  final background = dark ? const Color(0xFF151516) : const Color(0xFFFFFFFF);
  final foreground = dark ? const Color(0xFFF2F2F3) : const Color(0xFF1B1C1E);
  final muted = dark ? const Color(0xFFA8A9AD) : const Color(0xFF5B5D63);
  return Directionality(
    textDirection: TextDirection.ltr,
    child: ColoredBox(
      color: background,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                fallbackErrorTitle,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: foreground,
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  decoration: TextDecoration.none,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                fallbackErrorBody,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: muted,
                  fontSize: 14,
                  fontWeight: FontWeight.w400,
                  decoration: TextDecoration.none,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
