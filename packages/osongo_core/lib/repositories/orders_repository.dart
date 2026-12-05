import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/errors/error_mapper.dart';
import '../core/utils/live_query.dart';
import '../models/cart_item.dart';
import '../models/food_order.dart';

class OrdersRepository {
  OrdersRepository(this._client);

  final SupabaseClient _client;

  /// Mijoz tarixida ko'rsatiladigan oxirgi buyurtmalar soni.
  static const _ordersLimit = 50;

  /// Narxni server o'zi hisoblaydi. Biz faqat taom id va miqdorini yuboramiz.
  Future<String> createOrder({
    required String restaurantId,
    required List<CartItem> items,
    required String address,
    required String phone,
    String? note,
    double? lat,
    double? lng,
    required String idempotencyKey,
  }) async {
    final result = await _client.rpc(
      'create_order',
      params: {
        'p_restaurant_id': restaurantId,
        'p_items': [
          for (final i in items)
            {'product_id': i.product.id, 'quantity': i.quantity},
        ],
        'p_address_text': address,
        'p_lat': lat,
        'p_lng': lng,
        'p_phone': phone,
        'p_note': (note == null || note.trim().isEmpty) ? null : note.trim(),
        'p_payment_method': 'cash',
        'p_idempotency_key': idempotencyKey,
      },
    );
    return result as String;
  }

  Future<List<FoodOrder>> fetchOrders() async {
    final uid = _client.auth.currentUser?.id;
    if (uid == null) throw AuthException('Tizimga kirilmagan');
    final data = await _client
        .from('orders')
        .select(FoodOrder.selectColumns)
        .eq('customer_id', uid)
        .order('created_at', ascending: false)
        .limit(_ordersLimit);
    return data.map(FoodOrder.fromMap).toList();
  }

  Future<FoodOrder> fetchOrder(String id) async {
    final data = await _client
        .from('orders')
        .select(FoodOrder.selectColumns)
        .eq('id', id)
        .single();
    return FoodOrder.fromMap(data);
  }

  Future<List<OrderLine>> fetchLines(String orderId) async {
    final data = await _client
        .from('order_items')
        .select()
        .eq('order_id', orderId);
    return data.map(OrderLine.fromMap).toList();
  }

  /// Topshirish PIN kodi: faqat mijozga ko'rinadi.
  /// PIN migratsiyasi qo'llanmagan bazada null.
  Future<String?> fetchDeliveryCode(String orderId) async {
    try {
      final row = await _client
          .from('order_delivery_codes')
          .select('code')
          .eq('order_id', orderId)
          .maybeSingle();
      return row?['code'] as String?;
    } catch (e) {
      if (isMissingSchema(e)) return null;
      rethrow;
    }
  }

  /// Holat o'zgarsa, darrov yangilanib turadi (Realtime).
  Stream<OrderStatus> watchStatus(String id) {
    return _client
        .from('orders')
        .stream(primaryKey: ['id'])
        .eq('id', id)
        .where((rows) => rows.isNotEmpty)
        .map((rows) => OrderStatus.fromString(rows.first['status'] as String?));
  }

  Stream<List<FoodOrder>> watchOrders() {
    final uid = _client.auth.currentUser?.id;
    if (uid == null) return Stream.error(AuthException('Tizimga kirilmagan'));
    return liveQuery(
      load: fetchOrders,
      changes: () => _client
          .from('orders')
          .stream(primaryKey: ['id'])
          .eq('customer_id', uid)
          .order('created_at')
          .limit(_ordersLimit),
      poll: const Duration(seconds: 30),
    );
  }

  Future<void> cancelOrder(String id) async {
    await _client.rpc(
      'set_order_status',
      params: {'p_order_id': id, 'p_new_status': 'cancelled'},
    );
  }
}
