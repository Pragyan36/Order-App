import '../models/models.dart';

String formatCurrency(double amount) =>
    'Rs ${amount.toStringAsFixed(amount.truncateToDouble() == amount ? 0 : 2)}';

String orderStatusLabel(OrderStatus status) {
  switch (status) {
    case OrderStatus.placed:
      return 'PLACED';
    case OrderStatus.accepted:
      return 'ACCEPTED';
    case OrderStatus.preparing:
      return 'PREPARING';
    case OrderStatus.ready:
      return 'READY';
    case OrderStatus.served:
      return 'SERVED';
    case OrderStatus.paid:
      return 'PAID';
    case OrderStatus.completed:
      return 'COMPLETED';
    case OrderStatus.cancelled:
      return 'CANCELLED';
  }
}
