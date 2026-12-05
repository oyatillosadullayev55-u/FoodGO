// Asosiy ekranlar tor telefonda (320x640) va tungi rejimda xatosiz,
// overflow'siz chizilishi. SCREENSHOTS=true bo'lsa tungi rasmlar saqlanadi.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:osongo_core/core/router/app_router.dart';
import 'package:osongo_core/core/router/routes_customer.dart';
import 'package:osongo_core/core/theme/app_theme.dart';
import 'package:osongo_core/core/widgets/quantity_stepper.dart';
import 'package:osongo_core/core/widgets/ui.dart' show PillAction;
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

  testWidgets("QuantityStepper tugmalari 48x48 va nomlangan", (tester) async {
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
    expect(tester.getSize(plus.first).width, greaterThanOrEqualTo(48));
    // Bosish maydoni: stepperning to'liq balandligi.
    final stepper = find.byType(QuantityStepper).first;
    expect(tester.getSize(stepper).height, greaterThanOrEqualTo(48));
    // Ko'rinadigan pilldan tashqaridagi (yuqori chekka) bosish ham ishlaydi.
    final rect = tester.getRect(stepper);
    final plusRect = tester.getRect(plus.first);
    await tester.tapAt(Offset(plusRect.center.dx, rect.top + 1));
    await settle(tester);
    expect(
      find.descendant(of: stepper, matching: find.text('3')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
    await closeScreen(tester);
  });

  testWidgets('QuantityStepper ekran o\'quvchi bilan bosiladi', (tester) async {
    final handle = tester.ensureSemantics();
    var qty = 2;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: Center(
            child: StatefulBuilder(
              builder: (context, setState) => QuantityStepper(
                quantity: qty,
                onMinus: () => setState(() => qty--),
                onPlus: () => setState(() => qty++),
              ),
            ),
          ),
        ),
      ),
    );
    tester.semantics.tap(find.semantics.byLabel("Ko'paytirish"));
    await tester.pump();
    expect(qty, 3);
    tester.semantics.tap(find.semantics.byLabel('Kamaytirish'));
    await tester.pump();
    expect(qty, 2);
    handle.dispose();
  });

  testWidgets('PillAction bosish maydoni 48 px dan kam emas', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: Center(child: PillAction('OK', onPressed: () => taps++)),
        ),
      ),
    );
    final pill = find.byType(PillAction);
    final size = tester.getSize(pill);
    expect(size.height, greaterThanOrEqualTo(48));
    expect(size.width, greaterThanOrEqualTo(48));
    await tester.tapAt(tester.getRect(pill).topCenter + const Offset(0, 1));
    expect(taps, 1);
  });
}
