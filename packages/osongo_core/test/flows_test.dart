// Asosiy foydalanuvchi oqimlari (mijoz, hamkor, kuryer, admin, kirish)
// soxta (override) ma'lumot bilan. Serverga ulanmaydi.
import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:osongo_core/bootstrap.dart';
import 'package:osongo_core/core/constants/app_constants.dart';
import 'package:osongo_core/core/router/app_router.dart';
import 'package:osongo_core/core/router/routes_customer.dart';
import 'package:osongo_core/core/utils/money.dart';
import 'package:osongo_core/core/widgets/app_map.dart';
import 'package:osongo_core/features/admin/admin_home_page.dart';
import 'package:osongo_core/features/admin/admin_providers.dart';
import 'package:osongo_core/features/auth/data/auth_repository.dart';
import 'package:osongo_core/features/auth/data/user_profile.dart';
import 'package:osongo_core/features/auth/presentation/register_page.dart';
import 'package:osongo_core/features/auth/providers/auth_providers.dart';
import 'package:osongo_core/features/courier/courier_home_page.dart';
import 'package:osongo_core/features/courier/courier_location.dart';
import 'package:osongo_core/features/customer/cart/cart_provider.dart';
import 'package:osongo_core/features/customer/orders/order_detail_page.dart';
import 'package:osongo_core/features/customer/orders/orders_page.dart';
import 'package:osongo_core/features/customer/orders/orders_providers.dart';
import 'package:osongo_core/features/customer/products/product_tile.dart';
import 'package:osongo_core/features/customer/restaurants/restaurant_providers.dart';
import 'package:osongo_core/features/delivery/delivery_providers.dart';
import 'package:osongo_core/features/marketplace/marketplace_providers.dart';
import 'package:osongo_core/features/partner/documents_card.dart';
import 'package:osongo_core/features/restaurant/order_board.dart';
import 'package:osongo_core/models/cart_item.dart';
import 'package:osongo_core/models/food_order.dart';
import 'package:osongo_core/models/marketplace.dart';
import 'package:osongo_core/models/product.dart';
import 'package:osongo_core/models/restaurant.dart';
import 'package:osongo_core/repositories/admin_repository.dart';
import 'package:osongo_core/repositories/delivery_repository.dart';
import 'package:osongo_core/repositories/marketplace_repository.dart';
import 'package:osongo_core/repositories/orders_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'support/demo_data.dart';
import 'support/harness.dart';

const _orderId = 'a1b2c3d4-0000-4000-8000-000000000000';

/// Almashtirilmagan so'rov tashqariga chiqmasligi uchun mahalliy manzil.
SupabaseClient _offlineClient() => SupabaseClient(
  'http://127.0.0.1:1',
  'test',
  authOptions: const AuthClientOptions(autoRefreshToken: false),
);

/// Serverga ulanmaydigan, lekin tizimga kirgan foydalanuvchili client.
Future<SupabaseClient> _signedInClient() async {
  final client = _offlineClient();
  await client.auth.setInitialSession(
    jsonEncode({
      'access_token': 'test-token',
      'token_type': 'bearer',
      'refresh_token': 'test-refresh',
      'user': {
        'id': 'customer-1',
        'aud': 'authenticated',
        'email': 'customer@example.com',
        'app_metadata': <String, dynamic>{},
        'user_metadata': <String, dynamic>{},
        'created_at': '2026-01-01T00:00:00Z',
      },
    }),
  );
  return client;
}

const _burger = Product(
  id: 'f1',
  restaurantId: 'r1',
  name: 'Klassik Burger',
  price: 38000,
  isAvailable: true,
  description: 'Mol go\'shti, pishloq',
);
const _cola = Product(
  id: 'f2',
  restaurantId: 'r1',
  name: 'Coca-Cola 0.5',
  price: 8000,
  isAvailable: true,
);

FoodOrder _order(
  String id,
  OrderStatus status, {
  String store = 'Burger House',
  String phone = '+998901234567',
  Duration ago = const Duration(minutes: 3),
}) => FoodOrder(
  id: id,
  status: status,
  addressText: "Farg'ona, Al-Farg'oniy 14",
  phone: phone,
  subtotal: 76000,
  deliveryFee: 10000,
  total: 86000,
  createdAt: DateTime.now().subtract(ago),
  restaurantId: 'r1',
  restaurantName: store,
  restaurantAddress: "Mustaqillik ko'chasi 7",
  restaurantLat: 40.3842,
  restaurantLng: 71.7893,
  lat: 40.3911,
  lng: 71.7810,
);

/// Bir provider ikki marta override qilinmasligi uchun almashtiriladiganlari
/// alohida parametr.
List<Override> _common({
  required SupabaseClient client,
  UserProfile user = customer,
  List<Restaurant>? stores,
  Override? orders,
  Override? order,
  Override? orderStatus,
  Override? lines,
  Override? storesOverride,
  Override? mastersOverride,
}) => [
  supabaseProvider.overrideWithValue(client),
  profileProvider.overrideWith((ref) => user),
  notificationsProvider.overrideWith((ref) => notifications),
  servicesProvider.overrideWith((ref) => kDefaultServices),
  promotionsProvider.overrideWith((ref) => <Promotion>[]),
  categoriesByKindProvider.overrideWith(
    (ref, kind) => switch (kind) {
      'shop' => shopCategories,
      'master' => masterCategories,
      _ => foodCategories,
    },
  ),
  storesOverride ??
      storesProvider.overrideWith(
        (ref, args) => args.kind == 'shop' ? [shop] : (stores ?? restaurants),
      ),
  shopProductsProvider.overrideWith((ref, category) => shopProducts),
  mastersOverride ?? mastersProvider.overrideWith((ref, category) => masters),
  masterProvider.overrideWith((ref, id) => masters.first),
  masterReviewsProvider.overrideWith((ref, id) => <Review>[]),
  myServiceRequestsProvider.overrideWith(
    (ref) => Stream.value(<ServiceRequest>[]),
  ),
  restaurantProvider.overrideWith((ref, id) => (stores ?? restaurants).first),
  productsProvider.overrideWith((ref, id) => const [_burger, _cola]),
  orders ?? ordersProvider.overrideWith((ref) => Stream.value(<FoodOrder>[])),
  order ??
      orderProvider.overrideWith(
        (ref, id) => _order(_orderId, OrderStatus.pending),
      ),
  orderStatus ??
      orderStatusProvider.overrideWith(
        (ref, id) => Stream.value(OrderStatus.pending),
      ),
  deliveryCodeProvider.overrideWith((ref, id) => '4729'),
  lines ?? orderLinesProvider.overrideWith((ref, id) => orderLines),
  orderCourierProvider.overrideWith((ref, id) => Stream.value(null)),
  myDocumentsProvider.overrideWith((ref) => <Map<String, dynamic>>[]),
];

ProviderContainer _container(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(Scaffold).first));

class _RecordingOrders implements OrdersRepository {
  final calls = <Map<String, Object?>>[];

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
  }) async {
    calls.add({
      'restaurantId': restaurantId,
      'items': {for (final i in items) i.product.id: i.quantity},
      'address': address,
      'phone': phone,
      'hasLocation': lat != null && lng != null,
    });
    return _orderId;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Hamkor va kuryer RPC larini yozib oladi, serverga chiqmaydi.
class _FakeDelivery extends DeliveryRepository {
  _FakeDelivery(super.client);

  final statusCalls = <(String, OrderStatus)>[];
  final claimed = <String>[];
  Object? error;
  void Function(String id, OrderStatus status)? onStatus;
  void Function(String id)? onClaim;
  Restaurant? restaurant;
  List<Product> products = const [];

  @override
  Future<void> setStatus(String orderId, OrderStatus status) async {
    statusCalls.add((orderId, status));
    if (error != null) throw error!;
    onStatus?.call(orderId, status);
  }

  @override
  Future<void> claimOrder(String orderId) async {
    claimed.add(orderId);
    if (error != null) throw error!;
    onClaim?.call(orderId);
  }

  @override
  Future<Restaurant> fetchRestaurant(String id) async => restaurant!;

  @override
  Future<List<Product>> fetchProducts(String restaurantId) async => products;
}

/// available_orders RPC va kuryer xabarlari oqimini almashtiradi.
class _SignalDelivery extends DeliveryRepository {
  _SignalDelivery(super.client);

  final signals = StreamController<Object?>.broadcast();
  var rpcCalls = 0;
  List<FoodOrder> next = const [];

  @override
  Future<List<FoodOrder>> fetchAvailableOrders() async {
    rpcCalls++;
    return next;
  }

  @override
  Stream<Object?> courierBroadcasts() => signals.stream;
}

class _FakeMarketplace implements MarketplaceRepository {
  final shared = <LatLng>[];

  @override
  Future<void> upsertCourierLocation(double lat, double lng) async {
    shared.add(LatLng(lat, lng));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeAdmin extends AdminRepository {
  _FakeAdmin(super.client);

  final updates = <(String, Object, Map<String, dynamic>)>[];

  @override
  Future<void> update(String table, Object id, DbRow values) async {
    updates.add((table, id, values));
  }
}

class _FakeAuth extends AuthRepository {
  _FakeAuth(super.client, {this.profileError});

  final Object? profileError;
  var signOuts = 0;

  @override
  Future<void> signOut() async => signOuts++;

  @override
  Future<SignUpResult> signUp({
    required String email,
    required String password,
    required String fullName,
    required String phone,
  }) async => const SignUpResult(SignUpStatus.signedIn);

  @override
  Future<UserProfile> fetchProfile() async {
    if (profileError != null) throw profileError!;
    return customer;
  }
}

Finder _inTile(String product, Finder matching) => find.descendant(
  of: find.widgetWithText(ProductTile, product),
  matching: matching,
);

void main() {
  setUpAll(() async {
    await loadFonts();
    mockMapCacheDirectory();
  });
  setUp(() => SharedPreferences.setMockInitialValues({}));

  // ------------------------------------------------------------------
  // Mijoz
  // ------------------------------------------------------------------

  testWidgets(
    'mijoz: bosh sahifa → restoranlar → menyu (+/−) → savat → checkout → buyurtma',
    (tester) async {
      final client = (await tester.runAsync(_signedInClient))!;
      final orders = _RecordingOrders();
      await pumpScreen(
        tester,
        overrides: [
          ..._common(client: client),
          ordersRepositoryProvider.overrideWithValue(orders),
        ],
        routes: customerRoutes(),
        route: AppRoutes.customerHome,
      );

      await tester.tap(find.text('Restoranlar'));
      await settle(tester);
      expect(find.text('Pizza Time'), findsWidgets);
      await tester.tap(find.text('Burger House').first);
      await settle(tester);

      // Menyu: "+" → stepper, keyin + va −.
      expect(find.text('Klassik Burger'), findsOneWidget);
      await tester.tap(
        _inTile('Klassik Burger', find.byTooltip("Savatga qo'shish")),
      );
      await settle(tester);
      final cart = _container(tester);
      expect(cart.read(cartProvider).quantityOf('f1'), 1);
      expect(_inTile('Klassik Burger', find.text('1')), findsOneWidget);

      await tester.tap(_inTile('Klassik Burger', find.byIcon(Icons.add)));
      await tester.pump();
      expect(cart.read(cartProvider).quantityOf('f1'), 2);
      await tester.tap(_inTile('Klassik Burger', find.byIcon(Icons.add)));
      await tester.pump();
      await tester.tap(_inTile('Klassik Burger', find.byIcon(Icons.remove)));
      await tester.pump();
      expect(cart.read(cartProvider).quantityOf('f1'), 2);
      expect(cart.read(cartProvider).subtotal, 2 * 38000);
      expect(tester.takeException(), isNull);

      // Savat
      await tester.tap(find.text("Savatga o'tish"));
      await settle(tester);
      final checkoutLabel =
          'Rasmiylashtirish · ${formatSom(2 * 38000 + kDeliveryFee)}';
      expect(find.text(checkoutLabel), findsOneWidget);
      await tester.tap(find.text(checkoutLabel));
      await settle(tester);

      // Checkout
      await tester.tap(find.byType(AppMap));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.enterText(
        find.widgetWithText(
          TextFormField,
          "Ko'cha, uy, xonadon, pod'ezd, qavat",
        ),
        'Chilonzor 9, 12-uy',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Telefon raqami (+998...)'),
        '+998 90 123 45 67',
      );
      final submit = find.textContaining('Buyurtma berish ·');
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await settle(tester);

      expect(orders.calls, [
        {
          'restaurantId': 'r1',
          'items': {'f1': 2},
          'address': 'Chilonzor 9, 12-uy',
          'phone': '+998901234567',
          'hasLocation': true,
        },
      ]);
      // Buyurtma sahifasiga o'tildi, savat bo'shadi.
      expect(find.text('Yetkazib berish'), findsWidgets);
      expect(cart.read(cartProvider).isEmpty, isTrue);
      expect(tester.takeException(), isNull);
      await closeScreen(tester);
    },
  );

  testWidgets("mehmon: katalog (faqat ochiq ustunlardan qurilgan modellar) va "
      "rasmiylashtirishda kirishga yo'naltirish", (tester) async {
    // 06-migratsiyadan keyingi mehmon javobi: owner_*, commission yo'q.
    Restaurant fromAnonRow(Restaurant r) {
      final row =
          <String, dynamic>{
            for (final c in Restaurant.selectColumns.split(RegExp(r',\s*')))
              c: null,
          }..addAll({
            'id': r.id,
            'name': r.name,
            'rating': r.rating,
            'image_url': r.imageUrl,
            'address': r.address,
            'open_time': '00:00:00',
            'close_time': '23:59:00',
            'is_active': true,
            'kind': r.kind,
            'delivery_time': r.deliveryTime,
            'rating_count': r.ratingCount,
            'verification_status': 'approved',
          });
      return Restaurant.fromMap(row);
    }

    final anonStores = [for (final r in restaurants) fromAnonRow(r)];
    await pumpScreen(
      tester,
      overrides: [
        ..._common(
          client: _offlineClient(),
          user: const UserProfile(
            id: 'guest_user',
            role: UserRole.customer,
            fullName: 'Mehmon',
          ),
          stores: anonStores,
        ),
      ],
      routes: customerRoutes(),
      route: AppRoutes.restaurants,
    );
    for (final r in anonStores) {
      expect(find.text(r.name), findsWidgets, reason: r.name);
    }
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Burger House').first);
    await settle(tester);
    await tester.tap(
      _inTile('Klassik Burger', find.byTooltip("Savatga qo'shish")),
    );
    await settle(tester);
    await tester.tap(find.text("Savatga o'tish"));
    await settle(tester);
    await tester.tap(find.textContaining('Rasmiylashtirish'));
    await settle(tester);
    expect(
      find.text("Buyurtma berish uchun tizimga kiring yoki ro'yxatdan o'ting."),
      findsOneWidget,
    );
    // Kirish sahifasi ochildi, savat saqlanib qoldi.
    expect(find.text('Kirish'), findsWidgets);
    expect(_container(tester).read(cartProvider).quantityOf('f1'), 1);
    expect(tester.takeException(), isNull);
    await closeScreen(tester);
  });

  group('buyurtmalar tarixi (ListView.builder)', () {
    List<FoodOrder> many() => [
      for (var i = 0; i < 60; i++)
        _order(
          '${(0x10000000 + i).toRadixString(16)}-0000-4000-8000-000000000000',
          i % 3 == 0
              ? OrderStatus.delivered
              : i % 3 == 1
              ? OrderStatus.cancelled
              : OrderStatus.onTheWay,
          store: "Do'kon $i",
          ago: Duration(hours: i),
        ),
    ];

    Future<void> pump(WidgetTester tester, List<FoodOrder> list) => pumpScreen(
      tester,
      overrides: [
        ..._common(
          client: _offlineClient(),
          orders: ordersProvider.overrideWith((ref) => Stream.value(list)),
        ),
      ],
      home: const OrdersPage(),
    );

    testWidgets("60 ta buyurtma: hisoblagichlar, qidiruv va saralash", (
      tester,
    ) async {
      await pump(tester, many());
      expect(find.text('Barchasi (60)'), findsOneWidget);
      expect(find.text('Faol (20)'), findsOneWidget);
      expect(find.text('Yetkazilgan (20)'), findsOneWidget);
      expect(find.text('Bekor qilingan (20)'), findsOneWidget);
      // Dangasa ro'yxat: oxirgi karta hali qurilmagan.
      expect(find.text("Do'kon 59"), findsNothing);

      await tester.enterText(find.byType(TextField), "do'kon 59");
      await settle(tester);
      expect(find.text("Do'kon 59"), findsOneWidget);
      expect(find.text("Do'kon 5"), findsNothing);

      // Buyurtma raqami (id boshi, 59-buyurtma) bo'yicha.
      await tester.enterText(find.byType(TextField), '1000003b');
      await settle(tester);
      expect(find.text("Do'kon 59"), findsOneWidget);

      // Qidiruv + holat: 59 yo'lda, bekor qilinganlarda yo'q.
      Future<void> chip(String label) async {
        await tester.ensureVisible(find.text(label));
        await tester.tap(find.text(label));
        await settle(tester);
      }

      await chip('Bekor qilingan (20)');
      expect(find.text("Bu bo'limda buyurtma yo'q"), findsOneWidget);
      await chip('Faol (20)');
      expect(find.text("Do'kon 59"), findsOneWidget);
      expect(find.text('Kuzatish'), findsOneWidget);

      // Qidiruv tozalansa, faol 20 ta qaytadi; pastga aylantirib oxirgisi.
      await tester.enterText(find.byType(TextField), '');
      await settle(tester);
      await tester.scrollUntilVisible(
        find.text("Do'kon 59"),
        400,
        scrollable: find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(find.text("Do'kon 59"), findsOneWidget);
      expect(tester.takeException(), isNull);
      await closeScreen(tester);
    });

    // Regressiya: qidiruv kartadagi "#" belgisini e'tiborsiz qoldiradi.
    testWidgets("kartadagi '#1000003B' ko'rinishida qidirsa topiladi", (
      tester,
    ) async {
      await pump(tester, many());
      // Nazorat: '#' siz topiladi.
      await tester.enterText(find.byType(TextField), '1000003B');
      await settle(tester);
      expect(find.text("Do'kon 59"), findsOneWidget);
      expect(find.textContaining('#1000003B'), findsOneWidget);
      // Kartada ko'ringanidek '#' bilan.
      await tester.enterText(find.byType(TextField), '#1000003B');
      await settle(tester);
      expect(find.text("Do'kon 59"), findsOneWidget);
      await closeScreen(tester);
    });

    testWidgets("bo'sh tarix va yuklash xatosida qayta urinish", (
      tester,
    ) async {
      var calls = 0;
      await pumpScreen(
        tester,
        overrides: [
          ..._common(
            client: _offlineClient(),
            orders: ordersProvider.overrideWith((ref) {
              calls++;
              if (calls == 1) {
                return Stream.error(Exception('SocketException: refused'));
              }
              return Stream.value(<FoodOrder>[]);
            }),
          ),
        ],
        home: const OrdersPage(),
      );
      expect(find.text("Internet bilan aloqa yo'q"), findsOneWidget);
      await tester.tap(find.text('Qayta urinish'));
      await settle(tester);
      expect(calls, 2);
      expect(find.text("Buyurtmalar tarixi bo'sh"), findsOneWidget);
      expect(tester.takeException(), isNull);
      await closeScreen(tester);
    });
  });

  testWidgets(
    "buyurtma tafsiloti: tarkib yuklanmasa 'Qayta urinish' ishlaydi",
    (tester) async {
      var calls = 0;
      await pumpScreen(
        tester,
        overrides: [
          ..._common(
            client: _offlineClient(),
            order: orderProvider.overrideWith(
              (ref, id) => _order(_orderId, OrderStatus.delivered),
            ),
            orderStatus: orderStatusProvider.overrideWith(
              (ref, id) => Stream.value(OrderStatus.delivered),
            ),
            lines: orderLinesProvider.overrideWith((ref, id) async {
              calls++;
              if (calls == 1) throw Exception('SocketException: refused');
              return orderLines;
            }),
          ),
        ],
        home: const OrderDetailPage(orderId: _orderId),
      );
      expect(find.text("Internet bilan aloqa yo'q"), findsOneWidget);
      expect(find.text('2 × Klassik Burger'), findsNothing);
      final retry = find.text('Qayta urinish');
      await tester.ensureVisible(retry);
      await tester.tap(retry);
      await settle(tester);
      expect(calls, 2);
      expect(find.text('2 × Klassik Burger'), findsOneWidget);
      expect(find.text(formatSom(76000)), findsWidgets);
      expect(tester.takeException(), isNull);
      await closeScreen(tester);
    },
  );

  // ------------------------------------------------------------------
  // Hamkor (restoran / magazin) buyurtmalar taxtasi
  // ------------------------------------------------------------------

  group('hamkor taxtasi: set_order_status', () {
    const pendingId = 'a0000001-0000-4000-8000-000000000000';
    const acceptedId = 'a0000002-0000-4000-8000-000000000000';
    const preparingId = 'a0000003-0000-4000-8000-000000000000';

    Future<_FakeDelivery> pumpBoard(
      WidgetTester tester, {
      required Size size,
      bool isShop = false,
    }) async {
      final repo = _FakeDelivery(_offlineClient());
      await pumpScreen(
        tester,
        size: size,
        overrides: [
          ..._common(client: _offlineClient()),
          deliveryRepositoryProvider.overrideWithValue(repo),
          restaurantOrdersProvider.overrideWith(
            (ref, id) => Stream.value([
              _order(pendingId, OrderStatus.pending),
              _order(acceptedId, OrderStatus.accepted),
              _order(preparingId, OrderStatus.preparing),
            ]),
          ),
        ],
        home: Scaffold(
          body: OrderBoard(restaurantId: 'r1', isShop: isShop),
        ),
      );
      return repo;
    }

    Future<void> tapText(WidgetTester tester, String text) async {
      final f = find.text(text).first;
      await tester.ensureVisible(f);
      await tester.tap(f);
      await settle(tester);
    }

    testWidgets('telefon: qabul, tayyorlash, kuryerga tayyor', (tester) async {
      final repo = await pumpBoard(tester, size: phone);
      await tapText(tester, 'Qabul qilish');
      await tapText(tester, 'Tayyorlash');
      await tapText(tester, 'Kuryerga tayyor');
      expect(repo.statusCalls, [
        (pendingId, OrderStatus.accepted),
        (acceptedId, OrderStatus.preparing),
        (preparingId, OrderStatus.readyForPickup),
      ]);
      expect(tester.takeException(), isNull);
      await closeScreen(tester);
    });

    testWidgets("telefon: rad etish tasdiq so'raydi, \"Yo'q\" bekor qiladi", (
      tester,
    ) async {
      final repo = await pumpBoard(tester, size: phone);
      await tapText(tester, 'Rad etish');
      expect(find.text('Buyurtmani rad etasizmi?'), findsOneWidget);
      await tester.tap(find.text("Yo'q"));
      await settle(tester);
      expect(repo.statusCalls, isEmpty);

      await tapText(tester, 'Rad etish');
      await tester.tap(find.text('Rad etish').last);
      await settle(tester);
      expect(repo.statusCalls, [(pendingId, OrderStatus.rejected)]);
      await closeScreen(tester);
    });

    testWidgets("magazin (telefon): \"Yig'ish\" tugmasi preparing yuboradi", (
      tester,
    ) async {
      final repo = await pumpBoard(tester, size: phone, isShop: true);
      await tapText(tester, "Yig'ish");
      expect(repo.statusCalls, [(acceptedId, OrderStatus.preparing)]);
      await closeScreen(tester);
    });

    testWidgets('kompyuter: ustunlardagi tugmalar va rad etish', (
      tester,
    ) async {
      final repo = await pumpBoard(tester, size: desktop);
      expect(find.text('YANGI'), findsOneWidget);
      await tapText(tester, 'Qabul qilish');
      await tapText(tester, 'Tayyorlashni boshlash');
      await tapText(tester, 'Kuryerga tayyor');
      await tester.tap(find.byTooltip('Rad etish'));
      await settle(tester);
      await tester.tap(find.text('Rad etish').last);
      await settle(tester);
      expect(repo.statusCalls, [
        (pendingId, OrderStatus.accepted),
        (acceptedId, OrderStatus.preparing),
        (preparingId, OrderStatus.readyForPickup),
        (pendingId, OrderStatus.rejected),
      ]);
      expect(tester.takeException(), isNull);
      await closeScreen(tester);
    });

    testWidgets("P0001 server xabari friendlyError orqali ko'rinadi", (
      tester,
    ) async {
      final repo = await pumpBoard(tester, size: phone);
      const message = "Do'kon buyurtmani bu holatga o'tkaza olmaydi";
      repo.error = const PostgrestException(message: message, code: 'P0001');
      await tapText(tester, 'Qabul qilish');
      expect(find.text(message), findsOneWidget);
      // Xatodan keyin tugma yana faol.
      await tapText(tester, 'Qabul qilish');
      expect(repo.statusCalls.length, 2);
      expect(tester.takeException(), isNull);
      await closeScreen(tester);
    });
  });

  // ------------------------------------------------------------------
  // Kuryer
  // ------------------------------------------------------------------

  testWidgets(
    "kuryer: bo'sh buyurtma (PII siz) → qabul qilish → faol karta → telefon",
    (tester) async {
      final available = FoodOrder.fromAvailableMap({
        'id': _orderId,
        'total': 86000,
        'delivery_fee': 10000,
        'created_at': DateTime.now().toUtc().toIso8601String(),
        'restaurant_id': 'r1',
        'restaurant_name': 'Burger House',
        'restaurant_address': "Mustaqillik ko'chasi 7",
        'restaurant_lat': 40.3842,
        'restaurant_lng': 71.7893,
      });
      final mine = StreamController<List<FoodOrder>>.broadcast();
      addTearDown(mine.close);
      final availableStream = StreamController<List<FoodOrder>>.broadcast();
      addTearDown(availableStream.close);

      final repo = _FakeDelivery(_offlineClient());
      final market = _FakeMarketplace();
      // Server: claim_order dan keyin buyurtma kuryerniki, telefon ochiladi.
      repo.onClaim = (id) {
        availableStream.add([]);
        mine.add([
          _order(id, OrderStatus.courierAssigned, phone: '+998901112233'),
        ]);
      };
      repo.onStatus = (id, s) =>
          mine.add([_order(id, s, phone: '+998901112233')]);

      await pumpScreen(
        tester,
        size: const Size(320, 640),
        overrides: [
          ..._common(client: _offlineClient(), user: courierProfile),
          deliveryRepositoryProvider.overrideWithValue(repo),
          marketplaceRepositoryProvider.overrideWithValue(market),
          courierPositionProvider.overrideWith(
            (ref) => Stream.value(const LatLng(40.3860, 71.7870)),
          ),
          courierOrdersProvider.overrideWith((ref) => mine.stream),
          availableOrdersProvider.overrideWith((ref) => availableStream.stream),
          courierIncomeProvider.overrideWith((ref) => <FoodOrder>[]),
        ],
        home: const CourierHomePage(),
      );
      mine.add([]);
      availableStream.add([available]);
      await settle(tester);

      expect(find.text('Restoran: Burger House'), findsOneWidget);
      expect(find.text("Manzil buyurtmani olgach ko'rinadi"), findsOneWidget);
      expect(find.byIcon(Icons.phone_rounded), findsNothing);
      expect(find.textContaining('+998'), findsNothing);

      final claim = find.text('Qabul qilish');
      await tester.ensureVisible(claim);
      await tester.tap(claim);
      await settle(tester);
      expect(repo.claimed, [_orderId]);
      expect(find.text('Faol yetkazma'), findsOneWidget);
      expect(find.text('Olib ketdim'), findsOneWidget);
      // Olingan zahoti joylashuv mijozga yuboriladi.
      expect(market.shared, isNotEmpty);
      // Restoranga ketayotganda mijoz telefoni hali tugma emas.
      expect(find.byIcon(Icons.phone_rounded), findsNothing);

      await tester.ensureVisible(find.text('Olib ketdim'));
      await tester.tap(find.text('Olib ketdim'));
      await settle(tester);
      expect(repo.statusCalls, [(_orderId, OrderStatus.pickedUp)]);
      expect(find.text("Yo'lga chiqdim"), findsOneWidget);
      expect(find.byIcon(Icons.phone_rounded), findsOneWidget);
      expect(find.text('+998901112233'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await closeScreen(tester);
    },
  );

  testWidgets("kuryer: olishda server rad etsa xabar chiqadi, ro'yxat qoladi", (
    tester,
  ) async {
    final repo = _FakeDelivery(_offlineClient())
      ..error = const PostgrestException(
        message: 'Buyurtma allaqachon boshqa kuryerga biriktirilgan',
        code: 'P0001',
      );
    await pumpScreen(
      tester,
      overrides: [
        ..._common(client: _offlineClient(), user: courierProfile),
        deliveryRepositoryProvider.overrideWithValue(repo),
        marketplaceRepositoryProvider.overrideWithValue(_FakeMarketplace()),
        courierPositionProvider.overrideWith(
          (ref) => Stream.value(const LatLng(40.3860, 71.7870)),
        ),
        courierOrdersProvider.overrideWith((ref) => Stream.value([])),
        availableOrdersProvider.overrideWith(
          (ref) => Stream.value([_order(_orderId, OrderStatus.readyForPickup)]),
        ),
        courierIncomeProvider.overrideWith((ref) => <FoodOrder>[]),
      ],
      home: const CourierHomePage(),
    );
    await tester.tap(find.text('Qabul qilish'));
    await settle(tester);
    expect(
      find.text('Buyurtma allaqachon boshqa kuryerga biriktirilgan'),
      findsOneWidget,
    );
    expect(find.text('Faol yetkazma'), findsNothing);
    expect(tester.takeException(), isNull);
    await closeScreen(tester);
  });

  test('kuryer: courier xabari available_orders ni qayta o\'qitadi', () async {
    final repo = _SignalDelivery(_offlineClient());
    final emitted = <List<FoodOrder>>[];
    final sub = repo.watchAvailableOrders().listen(emitted.add);
    await pumpEventQueue();
    expect(repo.rpcCalls, 1);
    expect(emitted.single, isEmpty);

    // Trigger: buyurtma ready_for_pickup -> notifications (audience=courier).
    repo.next = [_order(_orderId, OrderStatus.readyForPickup)];
    repo.signals.add({'audience': 'courier'});
    await pumpEventQueue();
    expect(repo.rpcCalls, 2);
    expect(emitted.last.single.id, _orderId);

    await sub.cancel();
    await repo.signals.close();
  });

  testWidgets("kuryer: olish rad etilsa ro'yxat darhol yangilanadi", (
    tester,
  ) async {
    final repo = _FakeDelivery(_offlineClient())
      ..error = const PostgrestException(
        message: 'Buyurtma allaqachon boshqa kuryerga biriktirilgan',
        code: 'P0001',
      );
    var loads = 0;
    await pumpScreen(
      tester,
      overrides: [
        ..._common(client: _offlineClient(), user: courierProfile),
        deliveryRepositoryProvider.overrideWithValue(repo),
        marketplaceRepositoryProvider.overrideWithValue(_FakeMarketplace()),
        courierPositionProvider.overrideWith(
          (ref) => Stream.value(const LatLng(40.3860, 71.7870)),
        ),
        courierOrdersProvider.overrideWith((ref) => Stream.value([])),
        // Birinchi o'qish: buyurtma bor; qayta o'qishda uni boshqa kuryer olgan.
        availableOrdersProvider.overrideWith((ref) {
          loads++;
          return Stream.value(
            loads == 1 ? [_order(_orderId, OrderStatus.readyForPickup)] : [],
          );
        }),
        courierIncomeProvider.overrideWith((ref) => <FoodOrder>[]),
      ],
      home: const CourierHomePage(),
    );
    expect(find.text('Qabul qilish'), findsOneWidget);
    await tester.tap(find.text('Qabul qilish'));
    await settle(tester);
    expect(loads, greaterThanOrEqualTo(2));
    expect(find.text('Qabul qilish'), findsNothing);
    expect(tester.takeException(), isNull);
    await closeScreen(tester);
  });

  // ------------------------------------------------------------------
  // Admin: alohida komissiya oynasi
  // ------------------------------------------------------------------

  group('admin: komissiya (0–100 yoki bo\'sh)', () {
    Future<_FakeAdmin> open(WidgetTester tester) async {
      final admin = _FakeAdmin(_offlineClient());
      await pumpScreen(
        tester,
        size: desktop,
        overrides: [
          ..._common(client: _offlineClient()),
          adminRepositoryProvider.overrideWithValue(admin),
          adminTableProvider.overrideWith(
            (ref, query) => switch (query.table) {
              'restaurants' => [
                {
                  'id': 's1',
                  'name': 'Yangi Magazin',
                  'kind': 'shop',
                  'verification_status': 'pending',
                  'commission_percent': 12,
                },
              ],
              _ => <Map<String, dynamic>>[],
            },
          ),
        ],
        home: const AdminHomePage(initial: AdminSection.verification),
      );
      await tester.tap(find.text('Komissiya: 12%'));
      await settle(tester);
      expect(find.text('Alohida komissiya'), findsOneWidget);
      return admin;
    }

    Future<void> save(WidgetTester tester, String text) async {
      await tester.enterText(find.byType(TextField).last, text);
      await tester.tap(find.widgetWithText(FilledButton, 'Saqlash'));
      await settle(tester);
    }

    testWidgets(
      "100 dan katta, nuqtasi ko'p yoki manfiy qiymat qabul qilinmaydi",
      (tester) async {
        final admin = await open(tester);
        for (final bad in ['150', '100.01', '1.2.3', '.']) {
          await save(tester, bad);
          expect(find.text('Alohida komissiya'), findsOneWidget, reason: bad);
        }
        // Minus belgisi kiritilmaydi: "-5" → "5".
        await tester.enterText(find.byType(TextField).last, '-5');
        await tester.pump();
        expect(find.text('5'), findsOneWidget);
        expect(admin.updates, isEmpty);
        await tester.tap(find.text('Bekor qilish'));
        await settle(tester);
        expect(admin.updates, isEmpty);
        await closeScreen(tester);
      },
    );

    for (final (input, expected) in [
      ('0', 0),
      ('12.5', 12.5),
      ('100', 100),
      ('', null),
    ]) {
      testWidgets("'$input' saqlanadi → commission_percent = $expected", (
        tester,
      ) async {
        final admin = await open(tester);
        await save(tester, input);
        expect(find.text('Alohida komissiya'), findsNothing);
        expect(admin.updates, hasLength(1));
        final (table, id, values) = admin.updates.single;
        expect((table, id), ('restaurants', 's1'));
        expect(values, {'commission_percent': expected});
        expect(tester.takeException(), isNull);
        await closeScreen(tester);
      });
    }
  });

  // ------------------------------------------------------------------
  // Kirish / chiqish
  // ------------------------------------------------------------------

  testWidgets(
    "chiqish: savat va sevimlilar (qurilmadagi nusxasi bilan) tozalanadi",
    (tester) async {
      SharedPreferences.setMockInitialValues({
        'cart_v1': jsonEncode({
          'restaurant_id': 'r1',
          'items': [
            {'product_id': 'f1', 'quantity': 2},
          ],
        }),
        'favorite_stores': ['r1', 'r2'],
      });
      final client = (await tester.runAsync(_signedInClient))!;
      final auth = _FakeAuth(client);
      final delivery = _FakeDelivery(client)
        ..restaurant = restaurants.first
        ..products = const [_burger, _cola];
      await pumpScreen(
        tester,
        overrides: [
          ..._common(client: client),
          authRepositoryProvider.overrideWithValue(auth),
          deliveryRepositoryProvider.overrideWithValue(delivery),
        ],
        routes: customerRoutes(),
        route: AppRoutes.customerProfile,
      );
      final container = _container(tester);
      expect(container.read(cartProvider).quantityOf('f1'), 2);
      expect(container.read(favoritesProvider), {'r1', 'r2'});

      final button = find.text('Hisobdan chiqish');
      await tester.scrollUntilVisible(
        button,
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(button);
      await settle(tester);

      expect(auth.signOuts, 1);
      expect(container.read(cartProvider).isEmpty, isTrue);
      expect(container.read(favoritesProvider), isEmpty);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('cart_v1'), isNull);
      expect(prefs.getStringList('favorite_stores'), isNull);
      expect(find.text('Hisobdan chiqish'), findsNothing);
      expect(tester.takeException(), isNull);
      await closeScreen(tester);
    },
  );

  testWidgets(
    "ro'yxatdan o'tish: profil yuklanmasa xabar chiqadi va gate ga o'tiladi",
    (tester) async {
      final client = _offlineClient();
      final auth = _FakeAuth(
        client,
        profileError: Exception('SocketException: refused'),
      );
      await pumpScreen(
        tester,
        overrides: [
          ..._common(client: client),
          authRepositoryProvider.overrideWithValue(auth),
        ],
        routes: [
          GoRoute(
            path: AppRoutes.register,
            builder: (_, _) => const RegisterPage(),
          ),
          GoRoute(
            path: AppRoutes.gate,
            builder: (_, _) => const Scaffold(body: Text('GATE')),
          ),
          GoRoute(
            path: AppRoutes.login,
            builder: (_, _) => const Scaffold(body: Text('LOGIN')),
          ),
        ],
        route: AppRoutes.register,
      );

      Future<void> fill(String hint, String text) =>
          tester.enterText(find.widgetWithText(TextFormField, hint), text);
      await fill('Ism va familiya', 'Dilnoza Karimova');
      await fill('Telefon: +998 90 123 45 67', '+998 90 123 45 67');
      await fill('Email', 'dilnoza@example.com');
      await fill('Parol (kamida 6 ta belgi)', 'parol123');
      await fill('Parolni qayta kiriting', 'parol123');
      final submit = find.widgetWithText(ElevatedButton, "Ro'yxatdan o'tish");
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await settle(tester);

      expect(find.text('GATE'), findsOneWidget);
      expect(find.text("Internet bilan aloqa yo'q"), findsOneWidget);
      // Rol "mijoz" deb taxmin qilinmadi: sahifa tanlash oynasi ochilmadi.
      expect(find.text("Qaysi sahifaga o'tamiz?"), findsNothing);
      expect(tester.takeException(), isNull);
      await closeScreen(tester);
    },
  );

  testWidgets(
    "BootstrapErrorApp: xabar ko'rinadi, qayta urinish bir marta chaqiriladi",
    (tester) async {
      var calls = 0;
      final done = Completer<void>();
      await tester.pumpWidget(
        BootstrapErrorApp(
          message: "Internet bilan aloqa yo'q",
          onRetry: () {
            calls++;
            return done.future;
          },
        ),
      );
      expect(find.text("Ilovani ishga tushirib bo'lmadi"), findsOneWidget);
      expect(find.text("Internet bilan aloqa yo'q"), findsOneWidget);

      await tester.tap(find.text('Qayta urinish'));
      await tester.pump();
      expect(calls, 1);
      // Kutilayotganda tugma o'chiq: ikkinchi bosish yangi urinish emas.
      await tester.tap(find.text('Qayta urinish'), warnIfMissed: false);
      await tester.pump();
      expect(calls, 1);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      done.complete();
      await tester.pump();
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsNothing);
      await tester.tap(find.text('Qayta urinish'));
      await tester.pump();
      expect(calls, 2);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    "mijoz: server javob bermasa 'Ommabop' ostida xabar va qayta urinish",
    (tester) async {
      final client = (await tester.runAsync(_signedInClient))!;
      var calls = 0;
      await pumpScreen(
        tester,
        overrides: _common(
          client: client,
          storesOverride: storesProvider.overrideWith((ref, args) {
            calls++;
            throw Exception('SocketException: Failed host lookup');
          }),
          mastersOverride: mastersProvider.overrideWith(
            (ref, category) => throw Exception('SocketException: refused'),
          ),
        ),
        routes: customerRoutes(),
        route: AppRoutes.customerHome,
      );

      final message = find.text(
        "Serverga ulanib bo'lmadi. Internetni tekshiring. "
        'Qayta urinish uchun bosing.',
      );
      await tester.scrollUntilVisible(
        message,
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(message, findsOneWidget);
      final before = calls;
      await tester.tap(message);
      await settle(tester);
      expect(calls, greaterThan(before));
      expect(tester.takeException(), isNull);
      await closeScreen(tester);
    },
  );
}
