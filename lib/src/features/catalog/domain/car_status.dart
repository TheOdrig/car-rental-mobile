enum CarStatus {
  available,
  maintenance,
  damaged,
  inspection;

  static CarStatus? fromApi(String? value) {
    return switch (value) {
      'AVAILABLE' => CarStatus.available,
      'MAINTENANCE' => CarStatus.maintenance,
      'DAMAGED' => CarStatus.damaged,
      'INSPECTION' => CarStatus.inspection,
      _ => null,
    };
  }
}
