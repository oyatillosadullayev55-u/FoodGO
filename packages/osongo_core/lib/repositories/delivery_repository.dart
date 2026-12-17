import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/errors/error_mapper.dart';
import '../core/utils/live_query.dart';
import '../models/food_order.dart';
import '../models/product.dart';
import '../models/product_category.dart';
import '../models/restaurant.dart';

/// Restoran egasi va kuryer paneli uchun ma'lumotlar.
class DeliveryRepository {
  DeliveryRepository(this._client);

  final SupabaseClient _client;

  String? get _uid => _client.auth.currentUser?.id;

  /// Joriy foydalanuvchi egasi bo'lgan restoranlar (faqat owner_id bo'yicha:
  /// server email bo'yicha egalik bermaydi).
  Future<List<Restaurant>> fetchMyRestaurants() async {
    final uid = _uid;
    if (uid == null) return const [];
    final data = await _client
        .from('restaurants')
        .select()
        .eq('owner_id', uid)
        .order('name', ascending: true);
    return (data as List).map((e) {
      return Restaurant.fromMap(e as Map<String, dynamic>);
    }).toList();
  }

  Future<Restaurant> fetchRestaurant(String id) async {
    final data = await _client
        .from('restaurants')
        .select(Restaurant.selectColumns)
        .eq('id', id)
        .single();
    return Restaurant.fromMap(data);
  }

  Future<List<Product>> fetchProducts(String restaurantId) async {
    final data = await _client
        .from('products')
        .select('*, categories(name)')
        .eq('restaurant_id', restaurantId)
        .order('name', ascending: true);
    return (data as List).map((e) {
      return Product.fromMap(e as Map<String, dynamic>);
    }).toList();
  }

  Future<List<ProductCategory>> fetchCategories() async {
    final data = await _client
        .from('categories')
        .select('id, name')
        .order('name', ascending: true);
    return (data as List)
        .map((e) => ProductCategory.fromMap(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> updateRestaurant(String id, Map<String, dynamic> values) async {
    final rows = await _client
        .from('restaurants')
        .update(values)
        .eq('id', id)
        .select('id');
    if ((rows as List).isEmpty) {
      throw Exception("Saqlab bo'lmadi: ruxsat yo'q");
    }
  }

  Future<void> addProduct({
    required String restaurantId,
    required String name,
    required int price,
    required String description,
    required String imageUrl,
    String? categoryId,
    int? stock,
    String? unit,
  }) async {
    var category = categoryId;
    if (category == null) {
      try {
        final rows = await _client.from('categories').select('id').limit(1);
        if ((rows as List).isNotEmpty) {
          category = rows.first['id'] as String;
        }
      } catch (_) {}
    }

    await _client.from('products').insert({
      'restaurant_id': restaurantId,
      'category_id': category,
      'name': name,
      'price': price,
      'description': description,
      'image_url': imageUrl,
      'is_available': true,
      // Faqat magazinlarda yuboriladi: ustunlar super-app migratsiyasida qo'shiladi.
      'stock': ?stock,
      'unit': ?unit,
    });
  }

  /// RLS rad etsa, Supabase xato bermaydi: o'zgargan qator sonini tekshiramiz.
  Future<void> updateProduct(String id, Map<String, dynamic> values) async {
    final rows = await _client
        .from('products')
        .update(values)
        .eq('id', id)
        .select('id');
    if (rows.isEmpty) throw Exception("Saqlab bo'lmadi: ruxsat yo'q");
  }

  Future<void> deleteProduct(String id) async {
    final rows = await _client
        .from('products')
        .delete()
        .eq('id', id)
        .select('id');
    if (rows.isEmpty) throw Exception("O'chirib bo'lmadi: ruxsat yo'q");
  }

  Future<List<FoodOrder>> fetchRestaurantOrders(String restaurantId) async {
    final data = await _client
        .from('orders')
        .select('*, restaurants(name,address,lat,lng)')
        .eq('restaurant_id', restaurantId)
        .order('created_at', ascending: false)
        .limit(100);
    return (data as List).map((e) {
      return FoodOrder.fromMap(e as Map<String, dynamic>);
    }).toList();
  }

  /// [since] dan beri yetkazilgan buyurtmalar (daromad hisobi uchun).
  /// [column]: 'restaurant_id' yoki 'courier_id'.
  Future<List<FoodOrder>> fetchDelivered({
    required String column,
    required String value,
    required DateTime since,
  }) async {
    final data = await _client
        .from('orders')
        .select('*, restaurants(name,address,lat,lng)')
        .eq(column, value)
        .eq('status', OrderStatus.delivered.value)
        .gte('created_at', since.toUtc().toIso8601String())
        .order('created_at', ascending: false)
        .limit(1000);
    return data.map(FoodOrder.fromMap).toList();
  }

  /// Daromad oynasi boshlanishi: oy boshi yoki 14 kun oldin (qaysi ertaroq).
  static DateTime incomeSince(DateTime now) {
    final month = DateTime(now.year, now.month);
    final fortnight = DateTime(now.year, now.month, now.day - 13);
    return month.isBefore(fortnight) ? month : fortnight;
  }

  String? get currentUserId => _uid;

  /// Kuryerga tayyor, hali biriktirilmagan buyurtmalar (`available_orders`
  /// RPC). Mijoz telefoni va manzili claim_order() dan keyingina ko'rinadi.
  Future<List<FoodOrder>> fetchAvailableOrders() async {
    final data = await _client.rpc('available_orders');
    return [
      for (final row in data as List)
        FoodOrder.fromAvailableMap(Map<String, dynamic>.from(row as Map)),
    ];
  }

  Future<List<FoodOrder>> fetchCourierOrders() async {
    final uid = _uid;
    if (uid == null) return const [];
    final data = await _client
        .from('orders')
        .select('*, restaurants(name,address,lat,lng)')
        .eq('courier_id', uid)
        .order('created_at', ascending: false)
        .limit(100);
    return (data as List).map((e) {
      return FoodOrder.fromMap(e as Map<String, dynamic>);
    }).toList();
  }

  Stream<List<FoodOrder>> watchRestaurantOrders(String restaurantId) =>
      liveQuery(
        load: () => fetchRestaurantOrders(restaurantId),
        changes: () => _client
            .from('orders')
            .stream(primaryKey: ['id'])
            .eq('restaurant_id', restaurantId),
        poll: const Duration(seconds: 30),
      );

  Stream<List<FoodOrder>> watchAvailableOrders() => liveQuery(
    load: fetchAvailableOrders,
    // Realtime faqat yangilash signali: ro'yxat RPC orqali qayta o'qiladi.
    // orders_read RLS kuryerga biriktirilmagan buyurtmani ko'rsatmaydi, shu
    // sabab "orders" o'rniga kuryerlarga umumiy xabar kuzatiladi.
    changes: courierBroadcasts,
    // Boshqa kuryer olgan buyurtma xabar bermaydi: poll uni ro'yxatdan oladi.
    poll: const Duration(seconds: 10),
  );

  /// Barcha kuryerlarga yuboriladigan xabarlar (`audience = 'courier'`).
  /// Buyurtma ready_for_pickup bo'lganda trigger shunday qator qo'shadi;
  /// notifications_read RLS uni kuryer roliga ko'rsatadi.
  @visibleForTesting
  Stream<Object?> courierBroadcasts() => _client
      .from('notifications')
      .stream(primaryKey: ['id'])
      .eq('audience', 'courier')
      .order('created_at')
      .limit(1);

  Stream<List<FoodOrder>> watchCourierOrders() {
    final uid = _uid;
    if (uid == null) return Stream.value(const []);
    return liveQuery(
      load: fetchCourierOrders,
      changes: () => _client
          .from('orders')
          .stream(primaryKey: ['id'])
          .eq('courier_id', uid),
      poll: const Duration(seconds: 30),
    );
  }

  Future<void> claimOrder(String orderId) async {
    await _client.rpc('claim_order', params: {'p_order_id': orderId});
  }

  /// Mijoz aytgan PIN kod bilan topshirish.
  /// null: yetkazildi; son: kod noto'g'ri, shuncha urinish qoldi.
  Future<int?> confirmDelivery(String orderId, String code) async {
    try {
      final result = await _client.rpc(
        'confirm_delivery',
        params: {'p_order_id': orderId, 'p_code': code},
      );
      final map = Map<String, dynamic>.from(result as Map);
      if (map['ok'] == true) return null;
      return (map['left'] as num?)?.toInt() ?? 0;
    } catch (e) {
      // PIN migratsiyasi yo'q bazada avvalgidek yopiladi.
      if (!isMissingSchema(e)) rethrow;
      await setStatus(orderId, OrderStatus.delivered);
      return null;
    }
  }

  Future<void> setStatus(String orderId, OrderStatus status) async {
    await _client.rpc(
      'set_order_status',
      params: {'p_order_id': orderId, 'p_new_status': status.value},
    );
  }
}
