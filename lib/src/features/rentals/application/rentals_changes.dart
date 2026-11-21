import 'dart:async';

class RentalsChanges {
  final StreamController<Object?> _controller =
      StreamController<Object?>.broadcast();

  Stream<Object?> get stream => _controller.stream;

  void notify({Object? source}) {
    if (!_controller.isClosed) _controller.add(source);
  }

  Future<void> dispose() => _controller.close();
}
