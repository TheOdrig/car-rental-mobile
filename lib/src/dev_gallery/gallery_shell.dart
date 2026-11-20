import 'package:car_rental_mobile/src/dev_gallery/gallery_models.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

const phoneSize = Size(390, 844);
const _wideBreakpoint = 640.0;

class GalleryShell extends StatelessWidget {
  const GalleryShell({
    required this.screen,
    required this.stateId,
    required this.themeMode,
    super.key,
  });

  final GalleryScreen screen;
  final String? stateId;
  final ValueNotifier<ThemeMode> themeMode;

  @override
  Widget build(BuildContext context) {
    final state = screen.stateOf(stateId);
    final wide = MediaQuery.sizeOf(context).width >= _wideBreakpoint;
    final body = KeyedSubtree(
      key: ValueKey('${screen.id}/${state.id}'),
      child: state.builder(context),
    );
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _GalleryBar(
              screen: screen,
              selected: state.id,
              themeMode: themeMode,
            ),
            Expanded(
              child: wide
                  ? _WideLayout(state: state, child: body)
                  : ClipRect(child: body),
            ),
          ],
        ),
      ),
    );
  }
}

class _GalleryBar extends StatelessWidget {
  const _GalleryBar({
    required this.screen,
    required this.selected,
    required this.themeMode,
  });

  final GalleryScreen screen;
  final String selected;
  final ValueNotifier<ThemeMode> themeMode;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surfaceContainerHighest,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                TextButton(
                  onPressed: () => context.go('/'),
                  child: const Text('Index'),
                ),
                Expanded(
                  child: Text(
                    screen.title,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                ValueListenableBuilder<ThemeMode>(
                  valueListenable: themeMode,
                  builder: (context, mode, _) {
                    final dark = mode == ThemeMode.dark;
                    return IconButton(
                      tooltip: dark ? 'Use light theme' : 'Use dark theme',
                      onPressed: () => themeMode.value = dark
                          ? ThemeMode.light
                          : ThemeMode.dark,
                      icon: Icon(
                        dark ? Icons.light_mode_outlined : Icons.dark_mode,
                      ),
                    );
                  },
                ),
              ],
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final state in screen.states)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(state.label),
                        selected: state.id == selected,
                        onSelected: (_) =>
                            context.go(screen.stateRoute(state.id)),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 4),
          ],
        ),
      ),
    );
  }
}

class _WideLayout extends StatelessWidget {
  const _WideLayout({required this.state, required this.child});

  final GalleryState state;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: Wrap(
          spacing: 24,
          runSpacing: 24,
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.start,
          children: [
            PhoneFrame(child: child),
            SizedBox(
              width: 320,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    state.label,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'API behind this state',
                    style: TextStyle(
                      fontSize: 12,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 4),
                  SelectableText(state.api),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class PhoneFrame extends StatelessWidget {
  const PhoneFrame({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final media = MediaQuery.of(context);
    return Container(
      width: phoneSize.width + 16,
      height: phoneSize.height + 16,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: scheme.onSurface,
        borderRadius: BorderRadius.circular(36),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: MediaQuery(
          data: media.copyWith(
            size: phoneSize,
            padding: EdgeInsets.zero,
            viewPadding: EdgeInsets.zero,
            viewInsets: EdgeInsets.zero,
          ),
          child: child,
        ),
      ),
    );
  }
}
