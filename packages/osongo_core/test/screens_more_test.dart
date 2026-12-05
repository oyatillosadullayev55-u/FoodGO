// Qolgan ekranlar va barcha asosiy dialoglar xatosiz ochilishi.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:osongo_core/core/router/app_router.dart';
import 'package:osongo_core/core/router/routes_customer.dart';
import 'package:osongo_core/features/admin/admin_home_page.dart';
import 'package:osongo_core/features/admin/admin_people_page.dart';
import 'package:osongo_core/features/admin/admin_providers.dart';
import 'package:osongo_core/features/auth/data/user_profile.dart';
import 'package:osongo_core/features/courier/pin_handover_dialog.dart';
import 'package:osongo_core/features/customer/orders/orders_page.dart';
import 'package:osongo_core/features/customer/support/feedback_dialogs.dart';
import 'package:osongo_core/features/auth/providers/auth_providers.dart';
import 'package:osongo_core/features/customer/cart/cart_provider.dart';
import 'package:osongo_core/features/customer/home/home_providers.dart';
import 'package:osongo_core/features/customer/orders/orders_providers.dart';
import 'package:osongo_core/features/customer/restaurants/restaurant_providers.dart';
import 'package:osongo_core/features/delivery/delivery_providers.dart';
import 'package:osongo_core/features/marketplace/marketplace_providers.dart';
import 'package:osongo_core/features/master/master_home_page.dart';
import 'package:osongo_core/features/master/master_providers.dart';
import 'package:osongo_core/features/partner/documents_card.dart';
import 'package:osongo_core/features/restaurant/restaurant_home_page.dart';
import 'package:osongo_core/features/restaurant/restaurant_profile_page.dart';
import 'package:osongo_core/models/cart_item.dart';
import 'package:osongo_core/models/food_order.dart';
import 'package:osongo_core/models/marketplace.dart';
import 'package:osongo_core/repositories/staff_account_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'support/demo_data.dart';
import 'support/harness.dart';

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

List<Override> _overrides([
  UserProfile user = customer,
  List<FoodOrder> orders = const [],
]) => [
  supabaseProvider.overrideWithValue(_offline),
  profileProvider.overrideWith((ref) => user),
  notificationsProvider.overrideWith((ref) => notifications),
  cartProvider.overrideWith(_FilledCart.new),
  restaurantProvider.overrideWith((ref, id) => restaurants.first),
  productsProvider.overrideWith(
    (ref, id) => [for (final p in shopProducts) p.product],
  ),
  restaurantsProvider.overrideWith((ref) => restaurants),
  categoriesByKindProvider.overrideWith((ref, kind) => foodCategories),
  masterProvider.overrideWith((ref, id) => masters.first),
  masterReviewsProvider.overrideWith((ref, id) => <Review>[]),
  myDocumentsProvider.overrideWith((ref) => <Map<String, dynamic>>[]),
  myServiceRequestsProvider.overrideWith(
    (ref) => Stream.value(serviceRequests),
  ),
  ordersProvider.overrideWith((ref) => Stream.value(orders)),
  myRestaurantsProvider.overrideWith((ref) => [shop]),
  restaurantOrdersProvider.overrideWith(
    (ref, id) => Stream.value([order('a1b2c3d4', OrderStatus.pending)]),
  ),
  restaurantProductsProvider.overrideWith(
    (ref, id) => [shopProducts.first.product],
  ),
  orderLinesProvider.overrideWith((ref, id) => orderLines),
  deliveryCodeProvider.overrideWith((ref, id) => '4729'),
  myMasterProvider.overrideWith((ref) => masters.first),
  masterRequestsProvider.overrideWith(
    (ref, id) => Stream.value([
      ServiceRequest(
        id: 'q3000000-0000',
        masterId: 'm1',
        serviceType: 'Rozetka',
        status: ServiceStatus.inProgress,
        addressText: "Farg'ona",
        phone: '+998901112233',
        createdAt: DateTime.now(),
      ),
    ]),
  ),
  staffListProvider.overrideWith(
    (ref) => const [
      StaffMember(id: 's', role: 'restaurant', fullName: 'Sardor'),
    ],
  ),
  adminTableProvider.overrideWith(
    (ref, query) => switch (query.table) {
      'masters' => [
        {
          'id': 'm',
          'full_name': 'Yangi Usta',
          'verification_status': 'pending',
        },
      ],
      'complaints' => [
        {
          'id': 'z',
          'subject': 'Kechikdi',
          'body': 'Kech keldi',
          'status': 'open',
          'created_at': '2026-11-26T10:00:00Z',
          'refund_amount': 0,
        },
      ],
      _ => <Map<String, dynamic>>[],
    },
  ),
];

Future<void> _expectClean(WidgetTester tester) async {
  await settle(tester);
  expect(tester.takeException(), isNull);
}

void main() {
  setUpAll(() async {
    await loadFonts();
    mockMapCacheDirectory();
  });
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets("mehmon buyurtmalar sahifasida kirish taklifini ko'radi", (
    tester,
  ) async {
    await pumpScreen(
      tester,
      overrides: _overrides(
        const UserProfile(
          id: 'guest_user',
          role: UserRole.customer,
          fullName: 'Mehmon',
        ),
      ),
      routes: customerRoutes(),
      route: AppRoutes.customerOrders,
    );
    expect(find.text('Kirish'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    await tester.tap(find.text('Profil'));
    await settle(tester);
    expect(
      find.text('Buyurtma berish uchun hisobingizga kiring'),
      findsOneWidget,
    );
    expect(find.textContaining('+998 90 123 45 67'), findsNothing);
    expect(find.textContaining('ball'), findsNothing);
    expect(tester.takeException(), isNull);
    await closeScreen(tester);
  });

  final routes = <String, String>{
    'restaurant': AppRoutes.restaurantPath('r1'),
    'search': AppRoutes.customerSearch,
    'cart': AppRoutes.customerCart,
    'checkout': AppRoutes.customerCheckout,
    'profile': AppRoutes.customerProfile,
    'login': AppRoutes.login,
    'register': AppRoutes.register,
    'onboarding': AppRoutes.onboarding,
  };

  for (final entry in routes.entries) {
    for (final (suffix, size) in const [
      ('', phone),
      ('_small', Size(320, 640)),
    ]) {
      testWidgets('ekran: ${entry.key}$suffix', (tester) async {
        await pumpScreen(
          tester,
          size: size,
          overrides: _overrides(),
          routes: customerRoutes(),
          route: entry.value,
        );
        expect(tester.takeException(), isNull);
        if (suffix.isEmpty) await capture(tester, 'extra_${entry.key}');
        await closeScreen(tester);
      });
    }
  }

  testWidgets("checkout: manzil va telefon maydonlari ko'rinadi", (
    tester,
  ) async {
    await pumpScreen(
      tester,
      overrides: _overrides(),
      routes: customerRoutes(),
      route: AppRoutes.customerCheckout,
    );
    // Avval pastki tugma butun ekranni egallab, forma ko'rinmas edi.
    expect(find.text('Yetkazib berish manzili'), findsOneWidget);
    expect(find.text('Telefon raqami (+998...)'), findsOneWidget);
    final button = tester.getRect(find.textContaining('Buyurtma berish ·'));
    expect(button.top, greaterThan(phone.height / 2));
    expect(tester.takeException(), isNull);
    await closeScreen(tester);
  });

  testWidgets("qidiruv: mahsulot, usta va do'konlar topiladi", (tester) async {
    await pumpScreen(
      tester,
      overrides: [
        ..._overrides(),
        searchExtrasProvider.overrideWith(
          (ref, q) =>
              (products: [shopProducts.first], masters: [masters.first]),
        ),
      ],
      routes: customerRoutes(),
      route: AppRoutes.customerSearch,
    );
    await tester.tap(find.text('Burger'));
    await settle(tester);
    expect(find.text('Mahsulot va taomlar · 1'), findsOneWidget);
    expect(find.text('Ustalar · 1'), findsOneWidget);
    expect(find.textContaining("Do'konlar ·"), findsOneWidget);
    expect(tester.takeException(), isNull);
    await capture(tester, 'extra_search_results');
    await closeScreen(tester);
  });

  testWidgets("do'kon ma'lumotlarini tahrirlash sahifasi", (tester) async {
    await pumpScreen(
      tester,
      overrides: _overrides(),
      home: RestaurantProfilePage(restaurant: shop),
    );
    expect(tester.takeException(), isNull);
    await closeScreen(tester);
  });

  testWidgets('magazin: mahsulot oynasi va buyurtma tafsiloti', (tester) async {
    await pumpScreen(
      tester,
      overrides: _overrides(),
      home: const RestaurantHomePage(),
    );
    await tester.tap(find.textContaining('#A1B2C3D4').first);
    await _expectClean(tester);
    await tester.tapAt(const Offset(10, 10));
    await _expectClean(tester);

    await tester.tap(find.text('Rad etish').first);
    await _expectClean(tester);
    await tester.tap(find.text("Yo'q"));
    await _expectClean(tester);

    await tester.tap(find.text('Mahsulotlar').last);
    await settle(tester);
    await tester.tap(find.text("Mahsulot qo'shish"));
    await _expectClean(tester);
    expect(find.text("Ombor qoldig'i"), findsOneWidget);
    await tester.tap(find.text('Saqlash'));
    await _expectClean(tester);
    expect(find.text("Nomi va narxini to'g'ri kiriting"), findsOneWidget);
    await closeScreen(tester);
  });

  testWidgets("usta: yakunlashda narx so'raladi", (tester) async {
    await pumpScreen(
      tester,
      overrides: _overrides(),
      home: const MasterHomePage(),
    );
    await tester.tap(find.text('Jarayonda (1)'));
    await settle(tester);
    await tester.tap(find.text('Yakunlash'));
    await _expectClean(tester);
    expect(find.text('Ish narxi'), findsOneWidget);
    await closeScreen(tester);
  });

  testWidgets("mijoz: mehmon bo'lmagan holda usta chaqirish formasi", (
    tester,
  ) async {
    await pumpScreen(
      tester,
      overrides: _overrides(),
      routes: customerRoutes(),
      route: AppRoutes.masterPath('m1'),
    );
    await tester.tap(find.text('Ustani chaqirish'));
    await _expectClean(tester);
    await tester.tap(find.text("So'rov yuborish"));
    await _expectClean(tester);
    expect(find.text("Manzilni to'liq kiriting"), findsOneWidget);
    await closeScreen(tester);
  });

  testWidgets('mijoz: shikoyat va baholash oynalari', (tester) async {
    await pumpScreen(
      tester,
      overrides: _overrides(),
      routes: customerRoutes(),
      route: AppRoutes.customerOrders,
    );
    await tester.tap(find.text('Xizmatlar'));
    await settle(tester);
    await tester.tap(find.text('Baholash'));
    await _expectClean(tester);
    await tester.tap(find.text('Bekor qilish').last);
    await settle(tester);
    await tester.tap(find.text('Shikoyat').first);
    await _expectClean(tester);
    await tester.tap(find.text('Yuborish'));
    await _expectClean(tester);
    expect(find.text('Mavzu va tafsilotni yozing'), findsOneWidget);
    await closeScreen(tester);
  });

  testWidgets('admin: xodim yaratish va chiqarish oynalari', (tester) async {
    await pumpScreen(
      tester,
      size: desktop,
      overrides: _overrides(),
      home: const AdminHomePage(initial: AdminSection.staff),
    );
    await tester.tap(find.byTooltip('Chiqarish'));
    await _expectClean(tester);
    await tester.tap(find.text('Bekor qilish'));
    await settle(tester);
    await tester.tap(find.text('Yangi xodim'));
    await _expectClean(tester);
    await tester.tap(find.text(UserRole.restaurant.label));
    await settle(tester);
    await tester.tap(find.text('Usta').last);
    await _expectClean(tester);
    await closeScreen(tester);
  });

  testWidgets('admin: komissiya va nizo oynalari', (tester) async {
    await pumpScreen(
      tester,
      size: desktop,
      overrides: _overrides(),
      home: const AdminHomePage(initial: AdminSection.verification),
    );
    await tester.tap(find.text('Ustalar'));
    await settle(tester);
    await tester.tap(find.text('Komissiya: umumiy'));
    await _expectClean(tester);
    await tester.tap(find.text('Bekor qilish'));
    await settle(tester);
    await closeScreen(tester);

    await pumpScreen(
      tester,
      size: desktop,
      overrides: _overrides(),
      home: const AdminHomePage(initial: AdminSection.disputes),
    );
    await tester.tap(find.text('Qaror qabul qilish'));
    await _expectClean(tester);
    await tester.tap(find.text('Hal qilindi').last);
    await _expectClean(tester);
    expect(find.text('Qaror matnini yozing'), findsOneWidget);
    await closeScreen(tester);
  });

  testWidgets("buyurtmalar tarixi: qidiruv va holat bo'yicha saralash", (
    tester,
  ) async {
    await pumpScreen(
      tester,
      overrides: _overrides(customer, [
        order('a1b2c3d4', OrderStatus.onTheWay),
        order('b2c3d4e5', OrderStatus.delivered, ago: const Duration(days: 1)),
        order('c3d4e5f6', OrderStatus.cancelled, ago: const Duration(days: 2)),
      ]),
      home: const OrdersPage(),
    );
    expect(find.text('Barchasi (3)'), findsOneWidget);
    expect(find.text('Faol (1)'), findsOneWidget);
    expect(find.text('Kuzatish'), findsOneWidget);
    await capture(tester, 'customer_orders_history');
    await tester.tap(find.text('Yetkazilgan (1)'));
    await settle(tester);
    expect(find.text('Kuzatish'), findsNothing);
    expect(
      find.text('Qayta buyurtma'),
      findsNothing,
      reason: "demo buyurtmada do'kon id yo'q",
    );
    expect(find.text('Chek'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'yoq');
    await settle(tester);
    expect(find.text("Bu bo'limda buyurtma yo'q"), findsOneWidget);
    expect(tester.takeException(), isNull);
    await closeScreen(tester);
  });

  testWidgets('kuzatuvda mijozga PIN kod ko\'rinadi', (tester) async {
    await pumpScreen(
      tester,
      overrides: [
        ..._overrides(),
        orderProvider.overrideWith(
          (ref, id) => order('a1b2c3d4', OrderStatus.onTheWay),
        ),
        orderStatusProvider.overrideWith(
          (ref, id) => Stream.value(OrderStatus.onTheWay),
        ),
        orderCourierProvider.overrideWith((ref, id) => Stream.value(null)),
      ],
      routes: customerRoutes(),
      route: AppRoutes.orderPath('a1b2c3d4-0000-4000-8000-000000000000'),
    );
    await tester.scrollUntilVisible(find.text('Topshirish kodi'), 200);
    for (final d in ['4', '7', '2', '9']) {
      expect(find.text(d), findsWidgets);
    }
    expect(tester.takeException(), isNull);
    await closeScreen(tester);
  });

  testWidgets('kuryer: PIN klaviaturasi, xato va to\'g\'ri kod', (
    tester,
  ) async {
    final sent = <String>[];
    bool? result;
    await pumpScreen(
      tester,
      overrides: _overrides(),
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: FilledButton(
              onPressed: () async {
                result = await showPinHandoverDialog(
                  context,
                  order: order('a1b2c3d4', OrderStatus.onTheWay),
                  onSubmit: (code) async {
                    sent.add(code);
                    return code == '4729' ? null : 3;
                  },
                );
              },
              child: const Text('Topshirish'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Topshirish'));
    await settle(tester);
    for (final d in ['1', '1', '1', '1']) {
      await tester.tap(find.text(d).last);
      await tester.pump();
    }
    await settle(tester);
    expect(find.textContaining("PIN kod noto'g'ri. Yana 3"), findsOneWidget);
    await capture(tester, 'courier_pin');
    for (final d in ['4', '7', '2', '9']) {
      await tester.tap(find.text(d).last);
      await tester.pump();
    }
    await settle(tester);
    expect(sent, ['1111', '4729']);
    expect(result, isTrue);
    expect(tester.takeException(), isNull);
    await closeScreen(tester);
  });

  testWidgets('baholash: tezkor teglar izohga qo\'shiladi', (tester) async {
    await pumpScreen(
      tester,
      overrides: _overrides(),
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: FilledButton(
              onPressed: () => showReviewDialog(context, orderId: 'o1'),
              child: const Text('Ochish'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Ochish'));
    await settle(tester);
    expect(find.text("A'lo daraja (5.0)"), findsOneWidget);
    await tester.tap(find.text('Tez yetkazildi'));
    await settle(tester);
    await tester.tap(find.byTooltip('3 yulduz'));
    await settle(tester);
    expect(find.text("O'rtacha (3.0)"), findsOneWidget);
    expect(tester.takeException(), isNull);
    await capture(tester, 'customer_review');
    await closeScreen(tester);
  });
}
