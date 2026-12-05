import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/utils/offline_cache.dart';
import '../models/product.dart';
import '../models/restaurant.dart';

class MenuRepository {
  MenuRepository(this._client);

  final SupabaseClient _client;

  Future<Restaurant> fetchRestaurant(String id) async {
    final data = await OfflineCache.row(
      'store.$id',
      () => _client
          .from('restaurants')
          .select(Restaurant.selectColumns)
          .eq('id', id)
          .single(),
    );
    return Restaurant.fromMap(data);
  }

  Future<List<Product>> fetchProducts(String restaurantId) async {
    final data = await OfflineCache.rows(
      'products.$restaurantId',
      () => _client
          .from('products')
          .select('*, categories(name)')
          .eq('restaurant_id', restaurantId)
          .order('name', ascending: true),
    );
    return data.map(Product.fromMap).toList();
  }
}
