---
name: testing
description: OsonGo testing guide - unit, widget, integration and SQL permission tests, test harness (pumpScreen, closeScreen, provider overrides, demo_data), what to test for each change and how to report results. Use when writing tests, reproducing a bug, or verifying work before saying it is done. Complements osongo-check (commands to run).
---

# Testlash (OsonGo)

Ishga tushirish buyruqlari `osongo-check` skillida. Bu skill — **qanday
test yozish**.

## 1. Joylashuv

| Tur | Joy | Ishga tushirish |
|---|---|---|
| Unit | `packages/osongo_core/test/*_test.dart` | `cd packages/osongo_core && flutter test` |
| Widget | `packages/osongo_core/test/screens_test.dart`, `screens_more_test.dart`, `figma_screens_test.dart` | shu |
| Ilova | `apps/<ilova>/test/app_test.dart` | `cd apps/<ilova> && flutter test` |
| SQL / RLS | `tool/sql_test/run.mjs` (PGlite) | `cd tool/sql_test && npm test` |
| Integration | hozir yo'q (`integration_test/`) | qo'shish uchun ruxsat kerak |

Yordamchilar: `test/support/harness.dart` (`pumpScreen`, `closeScreen`),
`test/support/demo_data.dart` (namunaviy modellar). Avval shularni o'qing.

## 2. Nima o'zgarsa — qanday test

| O'zgarish | Minimal test |
|---|---|
| Model `fromMap` | unit: to'liq map, yetishmagan maydon, `num` → `int` |
| Util (pul, sana, savat) | unit: oddiy, 0, manfiy, juda katta |
| Provider / Notifier | unit: `ProviderContainer(overrides: [...])`, holat o'tishlari |
| Yangi ekran | widget: chiziladi, xato yo'q, asosiy matn/tugma, bo'sh va xato holati |
| Bug | avval **qizil** test, keyin tuzatish, keyin yashil |
| SQL jadval/RPC | SQL: egasi ✔, begona ✘, anon ✘, himoyalangan ustun o'zgarmaydi |

## 3. Unit test namunasi

```dart
test('Product.fromMap narxni int qiladi', () {
  final p = Product.fromMap({'id': '1', 'name': 'Osh', 'price': 25000.0});
  expect(p.price, 25000);
});

test('savat jami', () {
  final c = ProviderContainer(overrides: [/* ... */]);
  addTearDown(c.dispose);
  // ...
});
```

## 4. Widget test namunasi

```dart
testWidgets('Restoranlar sahifasi chiziladi', (tester) async {
  await pumpScreen(
    tester,
    overrides: [
      restaurantsProvider.overrideWith((ref) async => restaurants), // demo_data
    ],
    home: const RestaurantsPage(),   // yoki routes: customerRoutes(), route: '...'
    // size: phone (default) — kenglikni tekshirish uchun boshqa Size bering
  );
  expect(find.text("Restoranlar"), findsWidgets);
  expect(tester.takeException(), isNull);
  await closeScreen(tester);
});
```

`pumpScreen` (`harness.dart`): `overrides` majburiy, `home` yoki
`routes` + `route`, `size`. Ekran o'lchamini o'zi tiklaydi. Haqiqiy
namunalar: `test/screens_test.dart`.

- Haqiqiy Supabase'ga ulanmang: har tarmoq provider'ini override qiling.
- 320 px: `pumpScreen(..., size: const Size(320, 640))`.
- Cheksiz animatsiyada `pumpAndSettle` o'rniga `pump(const Duration(...))`.

## 5. Integration test (kerak bo'lganda)

1. Ruxsat so'rang: `integration_test` (SDK) dev dependency qo'shiladi.
2. `packages/osongo_core/integration_test/` yoki ilova ichida;
   provider'lar override bilan soxta ma'lumotda.
3. Oqim: kirish → katalog → savat → buyurtma → holat.
4. `flutter test integration_test` (qurilma/emulyator kerak). Qurilma yo'q
   bo'lsa — "ishga tushirilmadi" deb ayting.

## 6. Qoidalar

- Testni o'chirmang, `skip` qilmang, kutilgan qiymatni xatoga moslamang.
- Testni o'tkazish uchun ishlab chiqarish kodini o'zgartirmang.
- Har test mustaqil: umumiy global holat yo'q, `addTearDown`.
- Nomi nima tekshirishini aytsin (o'zbekcha bo'lishi mumkin).

## 7. Hisobot (majburiy)

```
dart analyze packages apps   → No issues / N issues
osongo_core flutter test     → +N: All tests passed / -M failed
apps/<x> flutter test        → ...
sql_test npm test            → ... / o'tkazib yuborildi (sabab)
```

Biror buyruq ishga tushmagan bo'lsa, ish **tayyor emas** — "tekshirilmadi"
deb ayting.
