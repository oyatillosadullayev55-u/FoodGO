import 'package:flutter_test/flutter_test.dart';
import 'package:osongo_core/models/food_order.dart';
import 'package:osongo_core/models/marketplace.dart';
import 'package:osongo_core/models/restaurant.dart';

Map<String, dynamic> _orderMap({Object? restaurants}) => {
      'id': 'o1',
      'status': 'on_the_way',
      'address_text': 'Toshkent, Amir Temur 1',
      'phone': '+998901234567',
      'note': null,
      'subtotal': 50000.0, // Supabase num ba'zan double qaytaradi
      'delivery_fee': 10000,
      'total': 60000,
      'created_at': '2026-11-07T10:00:00Z',
      'courier_id': 'c1',
      'lat': 41.31,
      'lng': 69.24,
      'restaurants': restaurants,
    };

void main() {
  group('OrderStatus', () {
    test('value bo\'yicha topadi', () {
      expect(OrderStatus.fromString('ready_for_pickup'),
          OrderStatus.readyForPickup);
    });

    test('noma\'lum yoki null qiymat pending ga tushadi', () {
      expect(OrderStatus.fromString('???'), OrderStatus.pending);
      expect(OrderStatus.fromString(null), OrderStatus.pending);
    });

    test('faqat pending va accepted bekor qilinadi', () {
      for (final s in OrderStatus.values) {
        final expected =
            s == OrderStatus.pending || s == OrderStatus.accepted;
        expect(s.isCancellable, expected, reason: s.value);
      }
    });

    test('isActive: yakunlangan va muvaffaqiyatsizlar faol emas', () {
      expect(OrderStatus.onTheWay.isActive, isTrue);
      expect(OrderStatus.delivered.isActive, isFalse);
      expect(OrderStatus.cancelled.isActive, isFalse);
      expect(OrderStatus.rejected.isActive, isFalse);
    });
  });

  group('FoodOrder.fromMap', () {
    test('restoran va manzil maydonlarini o\'qiydi', () {
      final o = FoodOrder.fromMap(_orderMap(restaurants: {
        'name': 'Osh Markazi',
        'address': 'Chilonzor',
        'lat': 41.28,
        'lng': 69.20,
      }));

      expect(o.status, OrderStatus.onTheWay);
      expect(o.subtotal, 50000);
      expect(o.restaurantName, 'Osh Markazi');
      expect(o.restaurantLocation?.latitude, 41.28);
      expect(o.destination?.longitude, 69.24);
      expect(o.note, isNull);
    });

    test('restoran ma\'lumoti yo\'q bo\'lsa ham yiqilmaydi', () {
      final o = FoodOrder.fromMap(_orderMap());
      expect(o.restaurantName, isNull);
      expect(o.restaurantLocation, isNull);
    });

    test('koordinata bo\'lmasa destination null', () {
      final m = _orderMap()
        ..['lat'] = null
        ..['lng'] = null;
      expect(FoodOrder.fromMap(m).destination, isNull);
    });
  });

  group('OrderLine', () {
    test('snapshot maydonlari va jami summa', () {
      final l = OrderLine.fromMap({
        'name_snapshot': 'Lavash',
        'price_snapshot': 25000,
        'quantity': 3,
      });
      expect(l.name, 'Lavash');
      expect(l.total, 75000);
    });
  });

  group('Restaurant', () {
    test('workingHours sekundlarni qirqadi', () {
      final r = Restaurant.fromMap({
        'id': 'r1',
        'name': 'Test',
        'open_time': '09:00:00',
        'close_time': '23:30:00',
      });
      expect(r.workingHours, '09:00 - 23:30');
    });

    test('ish vaqti to\'liq bo\'lmasa null, is_active standart true', () {
      final r = Restaurant.fromMap({
        'id': 'r1',
        'name': 'Test',
        'open_time': '09:00:00',
      });
      expect(r.workingHours, isNull);
      expect(r.isActive, isTrue);
      expect(r.location, isNull);
      expect(r.rating, 0);
    });
  });

  group('Mehmon uchun ustunlar (06-migratsiya)', () {
    const hidden = [
      'owner_id',
      'owner_email',
      'commission_percent',
      'user_id',
      'customer_id',
      '*',
    ];

    test("maxfiy ustunlar va '*' so'ralmaydi", () {
      for (final columns in [
        Restaurant.selectColumns,
        Master.selectColumns,
        Review.selectColumns,
      ]) {
        final list = columns.split(RegExp(r'[,()\s]+'));
        for (final h in hidden) {
          expect(list, isNot(contains(h)), reason: '$h: $columns');
        }
      }
    });

    test("fromMap o'qiydigan asosiy ustunlar ro'yxatda bor", () {
      for (final c in ['id', 'name', 'kind', 'verification_status', 'lat']) {
        expect(Restaurant.selectColumns, contains(c));
      }
      expect(Master.selectColumns, contains('categories(name)'));
    });
  });

  group('FoodOrder.fromAvailableMap', () {
    test("available_orders qatori: mijoz ma'lumoti yo'q", () {
      final o = FoodOrder.fromAvailableMap({
        'id': 'o1',
        'restaurant_id': 'r1',
        'restaurant_name': 'Osh Markazi',
        'restaurant_address': 'Chilonzor',
        'restaurant_lat': 41.3,
        'restaurant_lng': 69.2,
        'total': 60000,
        'delivery_fee': 10000.0,
        'created_at': '2026-11-07T10:00:00Z',
      });
      expect(o.status, OrderStatus.readyForPickup);
      expect(o.restaurantName, 'Osh Markazi');
      expect(o.restaurantLocation, isNotNull);
      expect(o.deliveryFee, 10000);
      expect(o.subtotal, 50000);
      expect(o.phone, isEmpty);
      expect(o.addressText, FoodOrder.hiddenAddress);
      expect(o.destination, isNull);
    });
  });
}
