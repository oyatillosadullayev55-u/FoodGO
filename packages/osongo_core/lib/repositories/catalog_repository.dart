import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/utils/offline_cache.dart';
import '../models/food_category.dart';
import '../models/restaurant.dart';

class CatalogRepository {
  CatalogRepository(this._client);

  final SupabaseClient _client;

  Future<List<FoodCategory>> fetchCategories() async {
    final data = await OfflineCache.rows(
      'categories.all',
      () => _client
          .from('categories')
          .select()
          .order('sort_order', ascending: true),
    );
    return data.map(FoodCategory.fromMap).toList();
  }

  /// Kategoriya tanlansa, shu kategoriyada taomi bor restoranlar chiqadi.
  /// [kind]: 'restaurant' yoki 'shop'; null bo'lsa hammasi.
  Future<List<Restaurant>> fetchRestaurants({
    String? categoryId,
    String? query,
    String? kind,
  }) async {
    try {
      return await _fetch(categoryId: categoryId, query: query, kind: kind);
    } on PostgrestException catch (e) {
      // Super-app migratsiyasi ishga tushirilmagan bazada `kind` ustuni yo'q:
      // restoranlar avvalgidek ko'rinadi, magazinlar esa hali mavjud emas.
      // Bunday eski bazada ustun ruxsatlari (06) ham yo'q, shuning uchun `*`.
      if (kind == 'restaurant' && e.code == '42703') {
        return _fetch(categoryId: categoryId, query: query, columns: '*');
      }
      rethrow;
    }
  }

  Future<List<Restaurant>> _fetch({
    String? categoryId,
    String? query,
    String? kind,
    String columns = Restaurant.selectColumns,
  }) async {
    // Mehmon `*` bilan o'qiy olmaydi (06-migratsiya): aniq ustunlar.
    var request = _client
        .from('restaurants')
        .select(
          categoryId == null
              ? columns
              : '$columns, products!inner(category_id)',
        );

    if (kind != null) request = request.eq('kind', kind);

    if (categoryId != null) {
      request = request.eq('products.category_id', categoryId);
    }

    final text = (query ?? '').replaceAll(RegExp(r'[%_,()*]'), ' ').trim();
    if (text.isNotEmpty) {
      request = request.ilike('name', '%$text%');
    }

    final ordered = request.order('rating', ascending: false);
    // Qidiruv natijalari saqlanmaydi, faqat ro'yxatlar.
    final data = text.isNotEmpty
        ? await ordered
        : await OfflineCache.rows(
            'stores.${kind ?? 'all'}.${categoryId ?? 'all'}',
            () => ordered,
          );
    return data.map(Restaurant.fromMap).toList();
  }
}
