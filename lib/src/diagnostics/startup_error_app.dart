import 'package:flutter/widgets.dart';

const startupErrorTitle = 'The app could not start';
const startupErrorBody =
    'This build is not configured correctly. '
    'Please install an official build or contact support.';

class StartupErrorApp extends StatelessWidget {
  const StartupErrorApp({this.detail, super.key});

  final String? detail;

  @override
  Widget build(BuildContext context) {
    return WidgetsApp(
      color: const Color(0xFF0950C3),
      builder: (context, _) => _StartupErrorBody(detail: detail),
    );
  }
}

class _StartupErrorBody extends StatelessWidget {
  const _StartupErrorBody({this.detail});

  final String? detail;

  @override
  Widget build(BuildContext context) {
    final dark = MediaQuery.platformBrightnessOf(context) == Brightness.dark;
    final background = dark ? const Color(0xFF151516) : const Color(0xFFFFFFFF);
    final foreground = dark ? const Color(0xFFF2F2F3) : const Color(0xFF1B1C1E);
    final muted = dark ? const Color(0xFFA8A9AD) : const Color(0xFF5B5D63);
    TextStyle style(Color color, double size, FontWeight weight) => TextStyle(
      color: color,
      fontSize: size,
      fontWeight: weight,
      decoration: TextDecoration.none,
    );
    return Directionality(
      textDirection: TextDirection.ltr,
      child: ColoredBox(
        color: background,
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    startupErrorTitle,
                    textAlign: TextAlign.center,
                    style: style(foreground, 20, FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    startupErrorBody,
                    textAlign: TextAlign.center,
                    style: style(muted, 14, FontWeight.w400),
                  ),
                  if (detail != null) ...[
                    const SizedBox(height: 16),
                    Text(
                      detail!,
                      textAlign: TextAlign.center,
                      style: style(muted, 12, FontWeight.w400),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
