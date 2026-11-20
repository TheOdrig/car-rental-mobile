import 'package:car_rental_mobile/src/dev_gallery/gallery_catalog.dart';
import 'package:car_rental_mobile/src/dev_gallery/gallery_index_page.dart';
import 'package:car_rental_mobile/src/dev_gallery/gallery_shell.dart';
import 'package:car_rental_mobile/src/shared/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

GoRouter buildGalleryRouter(ValueNotifier<ThemeMode> themeMode) {
  return GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(path: '/', builder: (context, state) => const GalleryIndexPage()),
      for (final screen in galleryScreens)
        GoRoute(
          path: screen.route,
          builder: (context, state) => GalleryShell(
            screen: screen,
            stateId: state.uri.queryParameters['state'],
            themeMode: themeMode,
          ),
        ),
    ],
    errorBuilder: (context, state) => const GalleryIndexPage(),
  );
}

class DevGalleryApp extends StatefulWidget {
  const DevGalleryApp({super.key});

  @override
  State<DevGalleryApp> createState() => _DevGalleryAppState();
}

class _DevGalleryAppState extends State<DevGalleryApp> {
  final _themeMode = ValueNotifier<ThemeMode>(ThemeMode.system);
  late final GoRouter _router = buildGalleryRouter(_themeMode);

  @override
  void dispose() {
    _router.dispose();
    _themeMode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: _themeMode,
      builder: (context, mode, _) {
        return MaterialApp.router(
          title: 'Car Rental preview',
          theme: buildAppTheme(),
          darkTheme: buildAppDarkTheme(),
          themeMode: mode,
          routerConfig: _router,
        );
      },
    );
  }
}
