import 'package:car_rental_mobile/src/dev_gallery/gallery_catalog.dart';
import 'package:car_rental_mobile/src/dev_gallery/gallery_models.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class GalleryIndexPage extends StatelessWidget {
  const GalleryIndexPage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 880),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  'Preview gallery',
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'S6 account, profile, change password, damages list, '
                  'damage report and damage dispute (F-08, F-09, rules PRF-01 '
                  'to PRF-03, DMG-01 to DMG-03, decisions D-10, D-21) are '
                  'proposed and wait for approval, with the open decisions '
                  'listed below; the S2 auth, S3 catalog, S4 rentals and S5 '
                  'payment screens are implemented. Screens live '
                  'in lib/src/features/*/presentation; this gallery is a '
                  'preview wrapper with fixtures only, no network, no image '
                  'loading and no Stripe SDK.',
                  style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
                ),
                const SizedBox(height: 8),
                SelectableText(
                  'Served SHA: $previewSha',
                  key: const Key('served-sha'),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: const [
                    _ProvenanceBadge(Provenance.verified),
                    Text('used as found in source'),
                    _ProvenanceBadge(Provenance.proposed),
                    Text('presentation or microcopy not fixed by a decision'),
                  ],
                ),
                const SizedBox(height: 16),
                const _Section(title: 'Root decisions behind S3 to S6'),
                for (final entry in rootDecisions.entries)
                  ListTile(
                    dense: true,
                    title: Text(entry.key),
                    subtitle: Text(entry.value),
                  ),
                const SizedBox(height: 16),
                for (final screen in galleryScreens) _ScreenCard(screen),
                const _BlockedCard(blockedResetPassword),
                const SizedBox(height: 16),
                const _Section(title: 'Open questions'),
                for (final question in openQuestions) _QuestionTile(question),
                const SizedBox(height: 16),
                const _Section(title: 'Notes'),
                for (final note in previewNotes)
                  ListTile(dense: true, title: Text(note)),
                const SizedBox(height: 16),
                const _Section(title: 'Proposed microcopy'),
                for (final entry in proposedMicrocopy.entries)
                  ListTile(
                    dense: true,
                    title: Text(entry.value),
                    subtitle: Text(entry.key),
                  ),
                const SizedBox(height: 16),
                const _Section(title: 'Theme'),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 4),
                  child: Text(themeSource),
                ),
                const SizedBox(height: 32),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: Theme.of(context).textTheme.titleLarge
          ?.copyWith(fontWeight: FontWeight.w700),
    );
  }
}

class _ProvenanceBadge extends StatelessWidget {
  const _ProvenanceBadge(this.provenance);

  final Provenance provenance;

  @override
  Widget build(BuildContext context) {
    final verified = provenance == Provenance.verified;
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: verified ? scheme.primary : scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        verified ? 'VERIFIED' : 'PROPOSED',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: verified ? scheme.onPrimary : scheme.onSurface,
        ),
      ),
    );
  }
}

class _ScreenCard extends StatelessWidget {
  const _ScreenCard(this.screen);

  final GalleryScreen screen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              screen.title,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Slice ${screen.slice}. Status: ${screen.status}. Route: '
              '#${screen.route}',
            ),
            const SizedBox(height: 4),
            Text('Decisions: ${screen.decisionRefs.join(', ')}'),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final state in screen.states)
                  ActionChip(
                    label: Text(state.label),
                    onPressed: () => context.go(screen.stateRoute(state.id)),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            for (final group in screen.groups)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 84,
                      child: _ProvenanceBadge(group.provenance),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(group.name),
                          Text(
                            group.source,
                            style: TextStyle(
                              fontSize: 12,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            if (screen.notRendered.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                'Not rendered',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              for (final item in screen.notRendered) Text('- $item'),
            ],
          ],
        ),
      ),
    );
  }
}

class _BlockedCard extends StatelessWidget {
  const _BlockedCard(this.screen);

  final BlockedScreen screen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      color: theme.colorScheme.surfaceContainerHighest,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${screen.title} (blocked on ${screen.openDecisionId})',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Status: blocked. Not built. Decisions: '
              '${screen.decisionRefs.join(', ')}',
            ),
            const SizedBox(height: 8),
            Text(screen.question),
            const SizedBox(height: 8),
            Text(
              'Recommended: ${screen.recommended}',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuestionTile extends StatelessWidget {
  const _QuestionTile(this.question);

  final OpenQuestion question;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      dense: true,
      title: Text('${question.id}: ${question.question}'),
      subtitle: Text(
        'Recommended: ${question.recommended} '
        'Blocks: ${question.blocks.isEmpty ? 'no built screen' : question.blocks.join(', ')}',
      ),
    );
  }
}
