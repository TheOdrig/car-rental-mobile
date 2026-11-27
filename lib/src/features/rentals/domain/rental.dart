import 'package:meta/meta.dart';

enum RentalStatus {
  requested,
  confirmed,
  inUse,
  returned,
  cancelled;

  bool get waitsOnAdmin =>
      this == requested || this == confirmed || this == inUse;

  static RentalStatus? fromApi(String? value) {
    return switch (value) {
      'REQUESTED' => RentalStatus.requested,
      'CONFIRMED' => RentalStatus.confirmed,
      'IN_USE' => RentalStatus.inUse,
      'RETURNED' => RentalStatus.returned,
      'CANCELLED' => RentalStatus.cancelled,
      _ => null,
    };
  }
}

enum RentalPaymentStatus {
  pending,
  authorized,
  captured,
  failed,
  refunded,
  cancelled;

  static RentalPaymentStatus? fromApi(String? value) {
    return switch (value) {
      'PENDING' => RentalPaymentStatus.pending,
      'AUTHORIZED' => RentalPaymentStatus.authorized,
      'CAPTURED' => RentalPaymentStatus.captured,
      'FAILED' => RentalPaymentStatus.failed,
      'REFUNDED' => RentalPaymentStatus.refunded,
      'CANCELLED' => RentalPaymentStatus.cancelled,
      _ => null,
    };
  }

  bool get isSecured =>
      this == RentalPaymentStatus.authorized ||
      this == RentalPaymentStatus.captured;
}

enum CancelledBy {
  customer,
  admin,
  system;

  static CancelledBy? fromApi(String? value) {
    return switch (value) {
      'CUSTOMER' => CancelledBy.customer,
      'ADMIN' => CancelledBy.admin,
      'SYSTEM' => CancelledBy.system,
      _ => null,
    };
  }
}

@immutable
class RentalCar {
  const RentalCar({
    required this.id,
    required this.brand,
    required this.model,
    this.licensePlate,
    this.thumbnailUrl,
  });

  final int id;
  final String brand;
  final String model;
  final String? licensePlate;
  final String? thumbnailUrl;

  String get name => '$brand $model';
}

@immutable
class RentalPriceAdjustment {
  const RentalPriceAdjustment({
    required this.code,
    required this.label,
    required this.amount,
  });

  final String code;
  final String label;
  final double amount;
}

@immutable
class Rental {
  const Rental({
    required this.id,
    required this.startDate,
    required this.endDate,
    required this.days,
    required this.dailyPrice,
    required this.totalPrice,
    required this.currency,
    required this.status,
    required this.createTime,
    this.car,
    this.originalPrice,
    this.totalSavings,
    this.priceAdjustments = const [],
    this.notes,
    this.approvalNotes,
    this.pickupNotes,
    this.returnNotes,
    this.cancellationReason,
    this.cancelledBy,
    this.paymentOpensOn,
    this.paymentStatus,
    this.paymentDueBy,
    this.confirmedAt,
    this.pickedUpAt,
    this.returnedAt,
  });

  final int id;
  final RentalCar? car;
  final DateTime startDate;
  final DateTime endDate;
  final int days;
  final double dailyPrice;
  final double totalPrice;
  final String currency;
  final RentalStatus status;
  final DateTime createTime;
  final double? originalPrice;
  final double? totalSavings;
  final List<RentalPriceAdjustment> priceAdjustments;
  final String? notes;
  final String? approvalNotes;
  final String? pickupNotes;
  final String? returnNotes;
  final String? cancellationReason;
  final CancelledBy? cancelledBy;
  final DateTime? paymentOpensOn;
  final RentalPaymentStatus? paymentStatus;
  final DateTime? paymentDueBy;
  final DateTime? confirmedAt;
  final DateTime? pickedUpAt;
  final DateTime? returnedAt;

  bool get isPaymentSecured => paymentStatus?.isSecured ?? false;
}

@immutable
class RentalPage {
  const RentalPage({
    required this.content,
    required this.page,
    required this.size,
    required this.totalElements,
    required this.totalPages,
  });

  final List<Rental> content;
  final int page;
  final int size;
  final int totalElements;
  final int totalPages;
}
