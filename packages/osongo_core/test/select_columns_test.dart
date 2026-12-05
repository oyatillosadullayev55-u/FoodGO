// `selectColumns` ro'yxatlari va `fromMap` mosligi: model o'qiydigan har bir
// maydon so'rovda bor (aks holda u jimgina null bo'lib qoladi), maxfiy
// ustunlar esa so'ralmaydi.
import 'dart:collection';

import 'package:flutter_test/flutter_test.dart';
import 'package:osongo_core/models/food_order.dart';
import 'package:osongo_core/models/marketplace.dart';
import 'package:osongo_core/models/restaurant.dart';

import 'support/fake_postgrest.dart' show parseSelect;

/// O'qilgan kalitlarni yozib boradigan Map.
class _SpyMap extends MapBase<String, dynamic> {
  _SpyMap(this._inner, this.read);

  final Map<String, dynamic> _inner;
  final Set<String> read;

  @override
  dynamic operator [](Object? key) {
    read.add(key as String);
    return _inner[key];
  }

  @override
  void operator []=(String key, dynamic value) => _inner[key] = value;
  @override
  void clear() => _inner.clear();
  @override
  Iterable<String> get keys => _inner.keys;
  @override
  dynamic remove(Object? key) => _inner.remove(key);
}

/// Faqat [select] dagi ustunlarni o'z ichiga olgan qator (server javobi kabi).
Map<String, dynamic> _rowFor(
  String table,
  String select,
  Map<String, Object?> values,
  Set<String> readTop,
  Set<String> readNested,
) {
  final relations = parseSelect(table, select);
  final row = <String, dynamic>{};
  for (final column in relations[table]!) {
    if (relations.containsKey(column)) {
      final nested = {
        for (final c in relations[column]!) c: values['$column.$c'],
      };
      row[column] = _SpyMap(nested, readNested);
    } else {
      row[column] = values[column];
    }
  }
  return _SpyMap(row, readTop);
}

void main() {
  test("FoodOrder.fromMap: o'qiladigan barcha maydonlar selectColumns da", () {
    final top = <String>{};
    final nested = <String>{};
    final row = _rowFor(
      'orders',
      FoodOrder.selectColumns,
      {
        'id': 'o1',
        'status': 'pending',
        'address_text': 'Navoiy 5',
        'phone': '+998901112233',
        'note': 'Eshik oldida',
        'subtotal': 50000,
        'delivery_fee': 10000,
        'total': 60000,
        'created_at': '2026-12-01T10:00:00Z',
        'restaurant_id': 'r1',
        'courier_id': 'c1',
        'lat': 40.1,
        'lng': 71.1,
        'commission_amount': 5000,
        'restaurants.name': 'Burger House',
        'restaurants.address': 'Mustaqillik 7',
        'restaurants.lat': 40.2,
        'restaurants.lng': 71.2,
      },
      top,
      nested,
    );

    final o = FoodOrder.fromMap(row);
    final selected = parseSelect('orders', FoodOrder.selectColumns);
    expect(selected['orders'], containsAll(top));
    expect(selected['restaurants'], containsAll(nested));
    expect(o.note, 'Eshik oldida');
    expect(o.courierId, 'c1');
    expect(o.commission, 5000);
    expect(o.restaurantName, 'Burger House');
    expect(o.restaurantLocation, isNotNull);
    expect(o.destination, isNotNull);
  });

  test("Restaurant.fromMap: faqat owner_email ataylab so'ralmaydi", () {
    final top = <String>{};
    final row = _rowFor(
      'restaurants',
      Restaurant.selectColumns,
      {
        'id': 'r1',
        'name': 'Burger House',
        'rating': 4.7,
        'description': 'Burgerlar',
        'image_url': 'x.webp',
        'address': 'Mustaqillik 7',
        'open_time': '09:00:00',
        'close_time': '23:00:00',
        'lat': 40.1,
        'lng': 71.1,
        'is_active': true,
        'kind': 'shop',
        'delivery_time': '30–40 daqiqa',
        'rating_count': 120,
        'verification_status': 'approved',
      },
      top,
      <String>{},
    );

    final r = Restaurant.fromMap(row);
    final missing = top.difference(
      parseSelect(
        'restaurants',
        Restaurant.selectColumns,
      )['restaurants']!.toSet(),
    );
    // owner_email anon uchun yopiq; mijoz ilovasi uni ishlatmaydi.
    expect(missing, {'owner_email'});
    expect(r.ownerEmail, isNull);
    expect(r.isShop, isTrue);
    expect(r.ratingCount, 120);
    expect(r.deliveryTime, '30–40 daqiqa');
    expect(r.workingHours, isNotNull);
  });

  test("Master va Review: fromMap maydonlari selectColumns da", () {
    final top = <String>{};
    final nested = <String>{};
    final m = Master.fromMap(
      _rowFor(
        'masters',
        Master.selectColumns,
        {
          'id': 'm1',
          'full_name': 'Ali Usta',
          'category_id': 'c7',
          'phone': '+998901234501',
          'photo_url': 'a.webp',
          'about': 'Tajriba',
          'price_from': 80000,
          'eta': '20–30 daqiqa',
          'rating': 4.9,
          'rating_count': 10,
          'is_active': true,
          'verification_status': 'approved',
          'categories.name': 'Santexnik',
        },
        top,
        nested,
      ),
    );
    final selected = parseSelect('masters', Master.selectColumns);
    // user_id faqat o'z profilini o'qishda alohida qo'shiladi.
    expect(top.difference(selected['masters']!.toSet()), {'user_id'});
    expect(m.specialty, 'Santexnik');
    expect(m.priceFrom, 80000);

    final reviewRead = <String>{};
    final review = Review.fromMap(
      _rowFor(
        'reviews',
        Review.selectColumns,
        {
          'rating': 4,
          'comment': 'Yaxshi',
          'customer_name': 'Dilnoza',
          'created_at': '2026-12-01T10:00:00Z',
        },
        reviewRead,
        <String>{},
      ),
    );
    expect(
      parseSelect('reviews', Review.selectColumns)['reviews'],
      containsAll(reviewRead),
    );
    expect(review.rating, 4);
    expect(review.customerName, 'Dilnoza');
  });

  test('parseSelect ichki munosabatlarni ajratadi', () {
    expect(
      parseSelect(
        'products',
        '*, categories(name), restaurants!inner(id, name)',
      ),
      {
        'products': ['*', 'categories', 'restaurants'],
        'categories': ['name'],
        'restaurants': ['id', 'name'],
      },
    );
  });
}
