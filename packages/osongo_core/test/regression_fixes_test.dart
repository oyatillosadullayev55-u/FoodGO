// Kod tekshiruvida topilgan xatolar qaytmasligi uchun testlar.
import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:osongo_core/core/widgets/app_map.dart';
import 'package:osongo_core/features/auth/data/auth_repository.dart';
import 'package:osongo_core/features/auth/data/user_profile.dart';
import 'package:osongo_core/features/auth/providers/auth_providers.dart';
import 'package:osongo_core/features/customer/cart/cart_provider.dart';
import 'package:osongo_core/features/customer/checkout/checkout_page.dart';
import 'package:osongo_core/features/customer/orders/orders_providers.dart';
import 'package:osongo_core/features/marketplace/marketplace_providers.dart';
import 'package:osongo_core/models/cart_item.dart';
import 'package:osongo_core/models/marketplace.dart';
import 'package:osongo_core/repositories/marketplace_repository.dart';
import 'package:osongo_core/repositories/orders_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'support/demo_data.dart';
import 'support/harness.dart';

/// Serverga ulanmaydigan, lekin tizimga kirgan foydalanuvchili client.
Future<SupabaseClient> _signedInOfflineClient() async {
  final client = SupabaseClient(
    'http://127.0.0.1:1',
    'test',
    authOptions: const AuthClientOptions(autoRefreshToken: false),
  );
  await client.auth.setInitialSession(
    jsonEncode({
      'access_token': 'test-token',
      'token_type': 'bearer',
      'refresh_token': 'test-refresh',
      'user': {
        'id': 'u1',
        'aud': 'authenticated',
        'email': 'mijoz@example.com',
        'app_metadata': <String, dynamic>{},
        'user_metadata': <String, dynamic>{},
        'created_at': '2026-01-01T00:00:00Z',
      },
    }),
  );
  return client;
}

class _FilledCart extends CartNotifier {
  @override
  CartState build() => CartState(
    restaurant: restaurants.first,
    items: [CartItem(product: shopProducts.first.product, quantity: 2)],
  );
}

class _SlowOrders implements OrdersRepository {
  final result = Completer<String>();
  var calls = 0;

  @override
  Future<String> createOrder({
    required String restaurantId,
    required List<CartItem> items,
    required String address,
    required String phone,
    String? note,
    double? lat,
    double? lng,
    required String idempotencyKey,
  }) {
    calls++;
    return result.future;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FlakyCourier implements MarketplaceRepository {
  var calls = 0;

  @override
  Future<OrderCourier?> fetchOrderCourier(String orderId) async {
    calls++;
    if (calls == 1) throw Exception("tarmoq yo'q");
    return OrderCourier(fullName: 'Kuryer $calls', lat: 41.3, lng: 69.2);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets(
    "checkout: buyurtma yaratilgach savat tozalanadi, sahifadan chiqilgan bo'lsa ham",
    (tester) async {
      tester.view.physicalSize = phone * 2;
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);

      final client = await tester.runAsync(_signedInOfflineClient);
      final orders = _SlowOrders();
      final container = ProviderContainer(
        overrides: [
          supabaseProvider.overrideWithValue(client!),
          profileProvider.overrideWith((ref) => customer),
          cartProvider.overrideWith(_FilledCart.new),
          ordersRepositoryProvider.overrideWithValue(orders),
        ],
        retry: (_, _) => null,
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: CheckoutPage()),
        ),
      );
      await tester.pump();

      // Uy joylashuvi xaritada belgilanadi.
      await tester.tap(find.byType(AppMap));
      await tester.pump(const Duration(milliseconds: 500));

      await tester.enterText(
        find.widgetWithText(
          TextFormField,
          "Ko'cha, uy, xonadon, pod'ezd, qavat",
        ),
        "Chilonzor 9, 12-uy",
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Telefon raqami (+998...)'),
        '+998901234567',
      );

      final submit = find.textContaining('Buyurtma berish ·');
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.pump();
      expect(orders.calls, 1);

      // RPC hali tugamagan: foydalanuvchi sahifadan chiqib ketadi.
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: SizedBox()),
        ),
      );
      expect(container.read(cartProvider).isEmpty, isFalse);

      orders.result.complete('order-1');
      await tester.pump();

      expect(container.read(cartProvider).isEmpty, isTrue);
      expect(tester.takeException(), isNull);
    },
  );

  test("profil: tarmoq xatosi 'mijoz' roliga aylanmaydi", () async {
    final client = await _signedInOfflineClient();
    final repo = AuthRepository(client);

    // Oldin har qanday xato yutilib, xodimga customer roli berilardi.
    await expectLater(repo.fetchProfile(), throwsA(isNot(isA<UserProfile>())));
  });

  testWidgets(
    'kuryer joylashuvi: bitta xatodan keyin ham kuzatish davom etadi',
    (tester) async {
      final repo = _FlakyCourier();
      final container = ProviderContainer(
        overrides: [marketplaceRepositoryProvider.overrideWithValue(repo)],
        retry: (_, _) => null,
      );
      final sub = container.listen(orderCourierProvider('o1'), (_, _) {});

      await tester.pump();
      expect(repo.calls, 1);
      expect(sub.read().hasError, isFalse);

      await tester.pump(const Duration(seconds: 10));
      expect(repo.calls, 2);
      expect(sub.read().value?.fullName, 'Kuryer 2');

      await tester.pump(const Duration(seconds: 10));
      expect(repo.calls, 3);

      sub.close();
      container.dispose();
      // Sikldagi kutish taymeri tugashi uchun.
      await tester.pump(const Duration(seconds: 10));
    },
  );
}
