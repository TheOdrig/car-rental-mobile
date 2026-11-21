import 'package:car_rental_mobile/src/features/catalog/presentation/catalog_format.dart';

String rentalReference(int id) => 'CR-${id.toString().padLeft(6, '0')}';

String formatDays(int days) => '$days ${days == 1 ? 'day' : 'days'}';

String formatDateTime(DateTime value) {
  final local = value.toLocal();
  final hour = local.hour % 12 == 0 ? 12 : local.hour % 12;
  final minute = local.minute.toString().padLeft(2, '0');
  final suffix = local.hour >= 12 ? 'PM' : 'AM';
  return '${formatDate(local)}, $hour:$minute $suffix';
}
