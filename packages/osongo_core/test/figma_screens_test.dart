// Figma bo'yicha qayta yozilgan ekranlar: mantiq va tuzatilgan xatolar.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:osongo_core/core/router/app_router.dart';
import 'package:osongo_core/core/router/routes_customer.dart';
import 'package:osongo_core/core/widgets/ui.dart';
import 'package:osongo_core/features/auth/providers/auth_providers.dart';
import 'package:osongo_core/features/customer/catalog/store_list_card.dart';
import 'package:osongo_core/features/customer/restaurants/restaurant_providers.dart';
import 'package:osongo_core/features/marketplace/marketplace_providers.dart';
import 'package:osongo_core/models/restaurant.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'support/demo_data.dart';
import 'support/harness.dart';

Restaurant _store({String? open, String? close}) => Restaurant(
  id: 's1',
  name: 'Burger House',
  rating: 4.8,
  openTime: open,
  closeTime: close,
);

DateTime _at(int h, int m) => DateTime(2026, 12, 4, h, m);

final _offline = SupabaseClient(
  'http://127.0.0.1:1',
  'test',
  authOptions: const AuthClientOptions(autoRefreshToken: false),
);

List<Override> _overrides() => [
  supabaseProvider.overrideWithValue(_offline),
  profileProvider.overrideWith((ref) => customer),
  restaurantProvider.overrideWith((ref, id) => restaurants.first),
  productsProvider.overrideWith(
    (ref, id) => [for (final p in shopProducts) p.product],
  ),
  notificationsProvider.overrideWith((ref) => notifications),
];

void main() {
  setUpAll(() async {
    await loadFonts();
    mockMapCacheDirectory();
  });
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('Restaurant.isOpenAt', () {
    test("ish vaqti kiritilmagan bo'lsa noma'lum", () {
      expect(_store().isOpenAt(_at(12, 0)), isNull);
    });

    test('kunduzgi jadval', () {
      final r = _store(open: '09:00:00', close: '23:00:00');
      expect(r.isOpenAt(_at(8, 59)), isFalse);
      expect(r.isOpenAt(_at(9, 0)), isTrue);
      expect(r.isOpenAt(_at(22, 59)), isTrue);
      expect(r.isOpenAt(_at(23, 0)), isFalse);
      expect(r.closesAt, '23:00');
    });

    test("tundan o'tadigan jadval (18:00 - 02:00)", () {
      final r = _store(open: '18:00', close: '02:00');
      expect(r.isOpenAt(_at(17, 30)), isFalse);
      expect(r.isOpenAt(_at(23, 30)), isTrue);
      expect(r.isOpenAt(_at(1, 59)), isTrue);
      expect(r.isOpenAt(_at(2, 0)), isFalse);
    });

    test('kecha-kunduz (bir xil vaqt) har doim ochiq', () {
      expect(_store(open: '00:00', close: '00:00').isOpenAt(_at(4, 0)), isTrue);
    });

    test("noto'g'ri format e'tiborsiz qoldiriladi", () {
      expect(
        _store(open: 'kun bo\'yi', close: '23:00').isOpenAt(_at(12, 0)),
        isNull,
      );
    });
  });

  for (final (time, label) in [
    (_at(12, 0), 'Ochiq · 23:00 gacha'),
    (_at(23, 30), 'Hozir yopiq'),
  ]) {
    testWidgets('katalog kartasi: "$label"', (tester) async {
      await pumpScreen(
        tester,
        overrides: _overrides(),
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: StoreListCard(
              store: _store(open: '09:00', close: '23:00'),
              now: time,
            ),
          ),
        ),
      );
      expect(find.text(label), findsOneWidget);
      expect(tester.takeException(), isNull);
      await closeScreen(tester);
    });
  }

  testWidgets("restoran sahifasi: yurakcha haqiqatan sevimlilarga qo'shadi, "
      'ulashish matnni nusxalaydi', (tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String?;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );

    await pumpScreen(
      tester,
      overrides: _overrides(),
      routes: customerRoutes(),
      route: AppRoutes.restaurantPath(restaurants.first.id),
    );
    final container = ProviderScope.containerOf(
      tester.element(find.byType(Scaffold).first),
    );
    expect(container.read(favoritesProvider), isEmpty);

    await tester.tap(find.byTooltip("Sevimliga qo'shish"));
    await settle(tester);
    expect(container.read(favoritesProvider), {restaurants.first.id});
    expect(find.byTooltip('Sevimlidan olish'), findsOneWidget);

    await tester.tap(find.byTooltip('Ulashish'));
    await settle(tester);
    expect(copied, contains(restaurants.first.name));
    expect(find.text("Do'kon ma'lumoti nusxalandi"), findsOneWidget);
    expect(tester.takeException(), isNull);
    await closeScreen(tester);
  });

  testWidgets('bosqichlar ko\'rsatkichi joriy bosqichni o\'qiydi', (
    tester,
  ) async {
    await pumpScreen(
      tester,
      overrides: _overrides(),
      home: const Scaffold(
        body: StepIndicator(steps: ['Savat', 'Manzil', 'Tasdiq'], current: 1),
      ),
    );
    expect(find.bySemanticsLabel('Bosqich 2 / 3: Manzil'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await closeScreen(tester);
  });
}
