import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/providers/auth_providers.dart';
import '../../models/food_order.dart';
import '../../repositories/orders_repository.dart';

// Umumiy widgetlar (masalan OrderLinesView) ham ishlatadi, shu sabab core'da:
// core -> features/customer bog'liqligi bo'lmasin.

final ordersRepositoryProvider = Provider<OrdersRepository>(
  (ref) => OrdersRepository(ref.watch(supabaseProvider)),
);

final orderLinesProvider = FutureProvider.autoDispose
    .family<List<OrderLine>, String>(
      (ref, id) => ref.watch(ordersRepositoryProvider).fetchLines(id),
    );
