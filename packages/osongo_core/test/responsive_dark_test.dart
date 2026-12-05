// Asosiy ekranlar tor telefonda (320x640) va tungi rejimda xatosiz,
// overflow'siz chizilishi. SCREENSHOTS=true bo'lsa tungi rasmlar saqlanadi.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:osongo_core/core/router/app_router.dart';
import 'package:osongo_core/core/router/routes_customer.dart';
import 'package:osongo_core/core/theme/app_theme.dart';
import 'package:osongo_core/features/auth/providers/auth_providers.dart';
import 'package:osongo_core/features/customer/cart/cart_provider.dart';
import 'package:osongo_core/features/customer/home/home_providers.dart';
import 'package:osongo_core/features/customer/orders/orders_providers.dart';
import 'package:osongo_core/features/delivery/delivery_providers.dart';
import 'package:osongo_core/features/customer/restaurants/restaurant_providers.dart';
import 'package:osongo_core/features/marketplace/marketplace_providers.dart';
import 'package:osongo_core/features/restaurant/restaurant_home_page.dart';
import 'package:osongo_core/models/cart_item.dart';
import 'package:osongo_core/models/food_order.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'support/demo_data.dart';
import 'support/harness.dart';

const _orderId = 'a1b2c3d4-0000-4000-8000-000000000000';

final _offline = SupabaseClient(
  'http://127.0.0.1:1',
  'test',
  authOptions: const AuthClientOptions(autoRefreshToken: false),
);

class _FilledCart extends CartNotifier {
  @override
  CartState build() => CartState(
    restaurant: restaurants.first,
    items: [CartItem(product: shopProducts.first.product, quantity: 2)],
  );
}

List<Override> _overrides() => [
  supabaseProvider.overrideWithValue(_offline),
  profileProvider.overrideWith((ref) => customer),
  notificationsProvider.overrideWith((ref) => notifications),
  cartProvider.overrideWith(_FilledCart.new),
  restaurantProvider.overrideWith((ref, id) => restaurants.first),
  productsProvider.overrideWith(
    (ref, id) => [for (final p in shopProducts) p.product],
  ),
  restaurantsProvider.overrideWith((ref) => restaurants),
  categoriesByKindProvider.overrideWith((ref, kind) => foodCategories),
  ordersProvider.overrideWith(
    (ref) => Stream.value([order('a1b2c3d4', OrderStatus.onTheWay)]),
  ),
  orderProvider.overrideWith(
    (ref, id) => order('a1b2c3d4', OrderStatus.onTheWay),
  ),
  orderStatusProvider.overrideWith(
    (ref, id) => Stream.value(OrderStatus.onTheWay),
  ),
  orderCourierProvider.overrideWith((ref, id) => Stream.value(null)),
  orderLinesProvider.overrideWith((ref, id) => orderLines),
  deliveryCodeProvider.overrideWith((ref, id) => '4729'),
  myRestaurantsProvider.overrideWith((ref) => [restaurants.first]),
  restaurantOrdersProvider.overrideWith(
    (ref, id) => Stream.value([
      order('a1b2c3d4', OrderStatus.pending),
      order('b2c3d4e5', OrderStatus.pending, ago: const Duration(minutes: 12)),
      order('c3d4e5f6', OrderStatus.preparing, ago: const Duration(minutes: 6)),
    ]),
  ),
  restaurantProductsProvider.overrideWith(
    (ref, id) => [for (final p in shopProducts) p.product],
  ),
];

void main() {
  setUpAll(() async {
    await loadFonts();
    mockMapCacheDirectory();
  });
  setUp(() => SharedPreferences.setMockInitialValues({}));

  const small = Size(320, 640);
  final variants = [
    ('light_small', small, AppTheme.light),
    ('dark', phone, AppTheme.dark),
    ('dark_small', small, AppTheme.dark),
  ];

  final routes = <String, String>{
    'tracking': AppRoutes.orderPath(_orderId),
    'cart': AppRoutes.customerCart,
    'checkout': AppRoutes.customerCheckout,
    'restaurant_menu': AppRoutes.restaurantPath('r1'),
  };

  for (final (variant, size, theme) in variants) {
    for (final entry in routes.entries) {
      testWidgets('${entry.key} ($variant)', (tester) async {
        await pumpScreen(
          tester,
          size: size,
          theme: theme,
          overrides: _overrides(),
          routes: customerRoutes(),
          route: entry.value,
        );
        expect(tester.takeException(), isNull);
        if (entry.key == 'tracking') {
          await tester.scrollUntilVisible(find.text('Topshirish kodi'), 200);
          await settle(tester);
          expect(tester.takeException(), isNull);
        }
        if (variant == 'dark') await capture(tester, 'dark_${entry.key}');
        await closeScreen(tester);
      });
    }

    testWidgets('restoran buyurtmalar paneli ($variant)', (tester) async {
      await pumpScreen(
        tester,
        size: size,
        theme: theme,
        overrides: _overrides(),
        home: const RestaurantHomePage(),
      );
      expect(tester.takeException(), isNull);
      if (variant == 'dark') await capture(tester, 'dark_restaurant_orders');
      if (variant == 'light_small') {
        await capture(tester, 'small_restaurant_orders');
      }
      await closeScreen(tester);
    });
  }

  testWidgets("QuantityStepper tugmalari 44x40 va nomlangan", (tester) async {
    await pumpScreen(
      tester,
      size: small,
      overrides: _overrides(),
      routes: customerRoutes(),
      route: AppRoutes.customerCart,
    );
    final minus = find.bySemanticsLabel('Kamaytirish');
    final plus = find.bySemanticsLabel("Ko'paytirish");
    expect(minus, findsWidgets);
    expect(plus, findsWidgets);
    final box = tester.getSize(plus.first);
    expect(box.width, greaterThanOrEqualTo(44));
    expect(box.height, greaterThanOrEqualTo(40));
    expect(tester.takeException(), isNull);
    await closeScreen(tester);
  });
}
