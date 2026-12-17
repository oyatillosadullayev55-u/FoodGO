// Repository'lar serverga qanday so'rov yuborishini lokal soxta PostgREST
// (127.0.0.1) orqali tekshiradi: RPC nomi va parametrlari, mehmon uchun
// aniq ustunlar (06-migratsiya) va P0001 server xabari. Haqiqiy Supabase
// ishlatilmaydi.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:osongo_core/core/errors/error_mapper.dart';
import 'package:osongo_core/features/customer/cart/cart_provider.dart';
import 'package:osongo_core/features/delivery/delivery_providers.dart';
import 'package:osongo_core/models/food_order.dart';
import 'package:osongo_core/models/restaurant.dart';
import 'package:osongo_core/repositories/catalog_repository.dart';
import 'package:osongo_core/repositories/delivery_repository.dart';
import 'package:osongo_core/repositories/marketplace_repository.dart';
import 'package:osongo_core/repositories/menu_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'support/fake_postgrest.dart';

const _storeId = 'b1000000-0000-4000-8000-000000000001';
const _orderId = 'a1b2c3d4-0000-4000-8000-000000000000';

/// Mehmonga ochiq ustunlardagi do'kon qatori.
Map<String, dynamic> _storeRow() => {
  'id': _storeId,
  'name': 'TechnoMart',
  'rating': 4.8,
  'description': 'Elektronika',
  'image_url': null,
  'address': "Farg'ona",
  'open_time': '00:00:00',
  'close_time': '23:59:00',
  'lat': 40.38,
  'lng': 71.78,
  'is_active': true,
  'kind': 'shop',
  'delivery_time': '30–40 daqiqa',
  'rating_count': 12,
  'verification_status': 'approved',
};

Map<String, dynamic> _productRow() => {
  'id': 'p1',
  'restaurant_id': _storeId,
  'name': 'AirPods Pro',
  'price': 1990000,
  'is_available': true,
  'stock': 5,
  'categories': {'name': 'Elektronika'},
};

void main() {
  late FakePostgrest server;
  late SupabaseClient client;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    server = FakePostgrest();
    await server.start();
    client = server.client();
  });

  tearDown(() async {
    await client.dispose();
    await server.close();
  });

  group('Hamkor: set_order_status RPC', () {
    for (final status in [
      OrderStatus.accepted,
      OrderStatus.rejected,
      OrderStatus.preparing,
      OrderStatus.readyForPickup,
    ]) {
      test("${status.value}: to'g'ri parametrlar bilan chaqiriladi", () async {
        server.handler = (_) => (200, null);
        await DeliveryRepository(client).setStatus(_orderId, status);

        final r = server.requests.single;
        expect(r.method, 'POST');
        expect(r.resource, 'rpc/set_order_status');
        expect(r.body, {'p_order_id': _orderId, 'p_new_status': status.value});
      });
    }

    test("P0001 xabari foydalanuvchiga o'zgarmasdan ko'rsatiladi", () async {
      const message = "Do'kon buyurtmani bu holatga o'tkaza olmaydi";
      server.handler = (_) => (
        400,
        {'code': 'P0001', 'message': message, 'details': null, 'hint': null},
      );

      Object? error;
      try {
        await DeliveryRepository(client)
            .setStatus(_orderId, OrderStatus.readyForPickup);
      } catch (e) {
        error = e;
      }
      expect(error, isA<PostgrestException>());
      expect((error! as PostgrestException).code, 'P0001');
      expect(friendlyError(error), message);
    });
  });

  group('Kuryer RPC lari', () {
    test('claim_order buyurtma id si bilan chaqiriladi', () async {
      server.handler = (_) => (200, null);
      await DeliveryRepository(client).claimOrder(_orderId);
      final r = server.requests.single;
      expect(r.resource, 'rpc/claim_order');
      expect(r.body, {'p_order_id': _orderId});
    });

    test(
      "available_orders: server ortiqcha maydon qaytarsa ham PII ko'rinmaydi",
      () async {
        server.handler = (_) => (
          200,
          [
            {
              'id': _orderId,
              'restaurant_id': _storeId,
              'restaurant_name': 'TechnoMart',
              'restaurant_address': "Farg'ona",
              'restaurant_lat': 40.38,
              'restaurant_lng': 71.78,
              'total': 2000000,
              'delivery_fee': 10000,
              'created_at': '2026-12-01T10:00:00Z',
              // Eski (06 gacha) server shularni ham qaytarardi:
              'phone': '+998901112233',
              'address_text': 'Navoiy 5',
              'lat': 40.39,
              'lng': 71.79,
            },
          ],
        );
        final list = await DeliveryRepository(client).fetchAvailableOrders();
        expect(server.requests.single.resource, 'rpc/available_orders');
        final o = list.single;
        expect(o.phone, isEmpty);
        expect(o.addressText, FoodOrder.hiddenAddress);
        expect(o.destination, isNull);
        expect(o.restaurantLocation, isNotNull);
        expect(o.deliveryFee, 10000);
        expect(o.subtotal, 1990000);
      },
    );

    test(
      "tayyor bo'lmagan buyurtmani olishda server xabari ko'rinadi",
      () async {
        server.handler = (_) => (
          400,
          {
            'code': 'P0001',
            'message': 'Buyurtma allaqachon boshqa kuryerga biriktirilgan',
          },
        );
        await expectLater(
          DeliveryRepository(client).claimOrder(_orderId),
          throwsA(
            predicate(
              (e) =>
                  friendlyError(e!) ==
                  'Buyurtma allaqachon boshqa kuryerga biriktirilgan',
            ),
          ),
        );
      },
    );
  });

  group("Mehmon katalogi: faqat ochiq ustunlar so'raladi", () {
    setUp(() {
      server.anon = true;
      server.handler = (r) => switch (r.resource) {
        'restaurants' =>
          r.uri.queryParameters.containsKey('id')
              ? (200, _storeRow())
              : (200, [_storeRow()]),
        'masters' => (
          200,
          [
            {
              'id': 'm1',
              'full_name': 'Ali Usta',
              'is_active': true,
              'verification_status': 'approved',
              'categories': {'name': 'Santexnik'},
            },
          ],
        ),
        'reviews' => (
          200,
          [
            {
              'rating': 5,
              'comment': "A'lo",
              'customer_name': 'Dilnoza',
              'created_at': '2026-12-01T10:00:00Z',
            },
          ],
        ),
        'products' => (200, [_productRow()..['restaurants'] = _storeRow()]),
        _ => (200, []),
      };
    });

    test("restoranlar ro'yxati (kategoriya bilan va kategoriyasiz)", () async {
      final repo = CatalogRepository(client);
      final all = await repo.fetchRestaurants(kind: 'restaurant');
      final byCategory = await repo.fetchRestaurants(
        kind: 'shop',
        categoryId: 'c1',
      );
      expect(all.single.name, 'TechnoMart');
      expect(byCategory.single.isShop, isTrue);
      for (final r in server.requests) {
        expect(r.select, isNot(contains('*')), reason: r.uri.toString());
        expect(r.select, isNot(contains('owner')), reason: r.uri.toString());
      }
    });

    test("do'kon sahifasi (MenuRepository.fetchRestaurant)", () async {
      final r = await MenuRepository(client).fetchRestaurant(_storeId);
      expect(r.name, 'TechnoMart');
      expect(
        server.requests.single.select,
        Restaurant.selectColumns.replaceAll(' ', ''),
      );
    });

    test('ustalar, usta sharhlari va magazin mahsulotlari', () async {
      final repo = MarketplaceRepository(client);
      final masters = await repo.fetchMasters();
      final reviews = await repo.fetchMasterReviews('m1');
      final products = await repo.fetchShopProducts();
      expect(masters.single.specialty, 'Santexnik');
      expect(reviews.single.customerName, 'Dilnoza');
      expect(products.single.store.name, 'TechnoMart');
      expect(products.single.product.name, 'AirPods Pro');
      expect(
        server.requests.map((r) => r.resource),
        containsAll(['masters', 'reviews', 'products']),
      );
    });

    // Regressiya: savat tiklanishi restoranni faqat ochiq ustunlar bilan
    // so'raydi (06-migratsiyadan keyin mehmon `*` bilan o'qiy olmaydi).
    test("mehmonning saqlangan savati ilova qayta ochilganda tiklanadi", () async {
      SharedPreferences.setMockInitialValues({
        'cart_v1':
            '{"restaurant_id":"$_storeId","items":[{"product_id":"p1","quantity":2}]}',
      });
      server.handler = (r) => switch (r.resource) {
        'restaurants' => (200, _storeRow()),
        'products' => (200, [_productRow()]),
        _ => (200, []),
      };
      final container = ProviderContainer(
        overrides: [
          deliveryRepositoryProvider.overrideWithValue(
            DeliveryRepository(client),
          ),
        ],
      );
      addTearDown(container.dispose);
      container.read(cartProvider);
      for (var i = 0; i < 50 && container.read(cartProvider).isEmpty; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }

      final storeRequest = server.requests.firstWhere(
        (r) => r.resource == 'restaurants',
      );
      expect(
        storeRequest.select,
        isNot(contains('*')),
        reason: "mehmon restoranni '*' bilan o'qiy olmaydi",
      );
      expect(container.read(cartProvider).quantityOf('p1'), 2);
    });
  });

  group('Hamkor: mahsulotni tahrirlash', () {
    test("RLS rad etsa (0 qator) xato ko'rsatiladi, jim o'tib ketmaydi",
        () async {
      server.handler = (_) => (200, <Object>[]);
      final repo = DeliveryRepository(client);
      await expectLater(
        repo.updateProduct('p1', {'is_available': false}),
        throwsA(isA<Exception>()),
      );
      await expectLater(repo.deleteProduct('p1'), throwsA(isA<Exception>()));
    });

    test('ruxsat bo\'lsa xatosiz saqlanadi', () async {
      server.handler = (_) => (200, [
        {'id': 'p1'},
      ]);
      await DeliveryRepository(client)
          .updateProduct('p1', {'is_available': false});
      expect(server.requests.single.resource, 'products');
    });
  });
}
