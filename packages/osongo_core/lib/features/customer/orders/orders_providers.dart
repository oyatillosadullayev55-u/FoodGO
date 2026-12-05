import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/order_lines_provider.dart';
import '../../../models/food_order.dart';

// Mavjud importlar o'zgarmasligi uchun qayta eksport qilinadi.
export '../../../core/providers/order_lines_provider.dart';

final ordersProvider = StreamProvider.autoDispose<List<FoodOrder>>(
  (ref) => ref.watch(ordersRepositoryProvider).watchOrders(),
);

final orderProvider = FutureProvider.autoDispose.family<FoodOrder, String>(
  (ref, id) => ref.watch(ordersRepositoryProvider).fetchOrder(id),
);

final orderStatusProvider = StreamProvider.autoDispose
    .family<OrderStatus, String>(
      (ref, id) => ref.watch(ordersRepositoryProvider).watchStatus(id),
    );

/// Buyurtmani topshirish PIN kodi (faqat mijoz ko'radi).
final deliveryCodeProvider = FutureProvider.autoDispose.family<String?, String>(
  (ref, id) => ref.watch(ordersRepositoryProvider).fetchDeliveryCode(id),
);
