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
    required this.area,
    required this.states,
    required this.groups,
    this.notRendered = const [],
  });

  final String id;
  final String title;
  final String area;
  final List<GalleryState> states;
  final List<ElementGroup> groups;
  final List<String> notRendered;

  String get route => '/$id';

  String stateRoute(String stateId) => '/$id?state=$stateId';

  GalleryState stateOf(String? stateId) {
    for (final state in states) {
      if (state.id == stateId) return state;
    }
    return states.first;
  }
}
