import 'package:flutter/widgets.dart';

enum Provenance { verified, proposed }

class ElementGroup {
  const ElementGroup({
    required this.name,
    required this.provenance,
    required this.source,
  });

  final String name;
  final Provenance provenance;
  final String source;
}

class GalleryState {
  const GalleryState({
    required this.id,
    required this.label,
    required this.api,
    required this.builder,
  });

  final String id;
  final String label;
  final String api;
  final WidgetBuilder builder;
}

class GalleryScreen {
  const GalleryScreen({
    required this.id,
    required this.title,
    required this.decisionRefs,
    required this.states,
    required this.groups,
    this.notRendered = const [],
    this.status = 'proposed',
    this.slice = 'S3',
  });

  final String id;
  final String title;
  final List<String> decisionRefs;
  final List<GalleryState> states;
  final List<ElementGroup> groups;
  final List<String> notRendered;
  final String status;
  final String slice;

  String get route => '/$id';

  String stateRoute(String stateId) => '/$id?state=$stateId';

  GalleryState stateOf(String? stateId) {
    for (final state in states) {
      if (state.id == stateId) return state;
    }
    return states.first;
  }
}

class BlockedScreen {
  const BlockedScreen({
    required this.id,
    required this.title,
    required this.decisionRefs,
    required this.openDecisionId,
    required this.question,
    required this.recommended,
  });

  final String id;
  final String title;
  final List<String> decisionRefs;
  final String openDecisionId;
  final String question;
  final String recommended;
}

class OpenQuestion {
  const OpenQuestion({
    required this.id,
    required this.question,
    required this.recommended,
    required this.blocks,
  });

  final String id;
  final String question;
  final String recommended;
  final List<String> blocks;
}
