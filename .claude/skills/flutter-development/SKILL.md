---
name: flutter-development
description: OsonGo Flutter/Dart standards - Clean Architecture layers, SOLID, Riverpod 3, GoRouter 18, Supabase/REST data access, error handling and performance. Use when writing or changing any Dart code in packages/osongo_core or apps/*. Complements osongo-feature (step-by-step feature recipe).
---

# Flutter development (OsonGo)

Bu skill **qanday sifatda** yozishni belgilaydi. Yangi funksiyani
**qaysi tartibda** qo'shish `osongo-feature` skillida — ikkalasiga amal qiling.

## 0. Stackni tekshirish

Kod yozishdan oldin:

```bash
cat packages/osongo_core/pubspec.yaml
```

Hozir: Riverpod 3 (`flutter_riverpod`), GoRouter 18, `supabase_flutter` 2,
Dart `^3.13.4`. Kod generatsiyasi (`riverpod_generator`, `freezed`,
`json_serializable`) **ishlatilmaydi** — qo'lda yozilgan providerlar va
`fromMap`. Ruxsatsiz generator qo'shmang.

## 1. Clean Architecture — loyihadagi ko'rinishi

| Qatlam | Joy | Mas'uliyat | Bog'liqlik |
|---|---|---|---|
| Presentation | `features/<bo'lim>/*_page.dart`, widgetlar | UI, foydalanuvchi harakati | provider |
| State | `features/<bo'lim>/*_providers.dart` | holat, kesh, yuklanish | repository |
| Data | `repositories/`, `features/auth/data/` | Supabase/HTTP so'rovlar, map → model | `SupabaseClient` |
| Domain | `models/` | sof Dart ma'lumot klasslari | hech narsa |

Qoidalar:

- Bog'liqlik faqat pastga: sahifa → provider → repository → model.
- `models/` Flutter yoki Supabase import qilmaydi.
- Sahifada `Supabase.instance` yoki `.from('table')` bo'lmasin.
- Alohida `domain/usecases` qatlamini **qo'shmang** — loyiha uni
  ishlatmaydi; murakkab mantiq providerda yoki serverda (RPC).

## 2. SOLID amalda

- **S:** bitta repository = bitta resurs (buyurtma, restoran...).
  500+ qatorli sahifani kichik widgetlarga bo'ling (shu fayl ichida
  `_Private` widget yoki `widgets/`).
- **O:** yangi turdagi holat uchun `switch` ga qiymat qo'shing, mavjud
  klassni buzmang.
- **L/I:** abstrakt interfeys faqat haqiqiy almashtirish (test, ikki
  manba) kerak bo'lsa.
- **D:** `SupabaseClient` repository konstruktoriga beriladi; provider
  uni `ref.watch(supabaseProvider)` dan oladi — testda override qilinadi.

## 3. Model

```dart
class Product {
  const Product({required this.id, required this.name, required this.price});

  final String id;
  final String name;
  final int price; // so'm, int

  factory Product.fromMap(Map<String, dynamic> map) => Product(
        id: map['id'] as String,
        name: map['name'] as String? ?? '',
        price: (map['price'] as num).toInt(),
      );
}
```

- Ustun nomlari `snake_case`, Dart maydonlari `camelCase`.
- Pul — `int` (so'm), `double` emas.
- Ixtiyoriy maydon uchun default yoki nullable; `!` bilan majburlamang.

## 4. Repository va API

```dart
class ProductRepository {
  ProductRepository(this._db);
  final SupabaseClient _db;

  Future<List<Product>> byStore(String storeId) async {
    final rows = await _db
        .from('products')
        .select('id, name, price')       // kerakli ustunlar, '*' emas
        .eq('restaurant_id', storeId)
        .order('name');
    return rows.map(Product.fromMap).toList();
  }
}
```

- Holat o'zgarishi va hisob-kitob: `_db.rpc('set_order_status', params: {...})`.
- Jonli ma'lumot: `liveQuery` (`core/utils/live_query.dart`).
- Tashqi REST API kerak bo'lsa: alohida repository, `http`/`dio` paketini
  qo'shishdan oldin ruxsat so'rang, timeout va status kodlarini tekshiring,
  JSON'ni modelda parse qiling.

## 5. Riverpod 3

```dart
final storeProductsProvider = FutureProvider.autoDispose
    .family<List<Product>, String>((ref, storeId) {
  return ref.watch(productRepositoryProvider).byStore(storeId);
});
```

- Build'da `ref.watch`, tugma bosilganda `ref.read`.
- `autoDispose` — ekranga bog'liq ma'lumot uchun doim.
- Notifier'da `await` dan keyin: `if (!ref.mounted) return;`.
- Mutatsiyadan keyin `ref.invalidate(...)` bilan yangilang.
- Provider ichida `BuildContext` ishlatmang.

## 6. GoRouter

- Yo'l nomi: `core/router/app_router.dart` → `AppRoutes`.
- Sahifa faqat o'z ilovasining `routes_<ilova>.dart` faylida bog'lanadi.
- Parametr: `state.pathParameters['id']!`; murakkab obyekt `extra` orqali
  emas, id orqali (deep link va qayta yuklash uchun).
- Rol bo'yicha himoya: `role_guard.dart` (qulaylik), haqiqiy himoya — RLS.

## 7. Xatolar

- UI'da: `AsyncValueView` (`onRetry` bilan).
- Matn: `friendlyError(e)`; jadval hali yo'q bo'lsa `isMissingSchema(e)`.
- `catch (e)` ni yutib yubormang; foydalanuvchiga xabar yoki qayta urinish.
- `await` dan keyin `context.mounted` tekshiring.

## 8. Performance

- `const` konstruktorlar; ro'yxatda `ListView.builder` / `SliverList`.
- Rasm: `AppImage` / `cached_network_image`.
- `build` ichida so'rov, sort yoki og'ir hisob yo'q.
- Stream, `TextEditingController`, `AnimationController` — `dispose`.
- `select((s) => s.field)` bilan faqat kerakli qismni kuzating.

## 9. Uslub

- `flutter_lints` (analysis_options.yaml). `// ignore` qo'shmang.
- Ko'rinadigan matn va izohlar o'zbekcha; apostrofli matn qo'sh tirnoqda.
- Mavjud kodni faqat vazifa talab qilsa o'zgartiring.

## 10. Yakun

```bash
dart analyze packages apps
cd packages/osongo_core && flutter test
```

Natijani ayting. Testlar uchun `testing` skilliga, to'liq tekshiruv
uchun `osongo-check` ga qarang.
