# OsonGo — barchasi bir ilovada

Ovqat, ustalar, magazinlar va yetkazib berish ekotizimi.
**Flutter + Riverpod + GoRouter + Supabase.** Oltita alohida ilova; hammasi
bitta Supabase bazasi orqali bir-biri bilan ishlaydi.

| Ilova | Kim uchun | Papka | Android ID |
|---|---|---|---|
| **OsonGo** | Mijozlar | `apps/customer` | `uz.osongo.app` |
| **OsonGo Restoran** | Restoran egalari | `apps/restaurant` | `uz.osongo.restaurant` |
| **OsonGo Magazin** | Magazin egalari | `apps/shop` | `uz.osongo.shop` |
| **OsonGo Usta** | Ustalar | `apps/master` | `uz.osongo.master` |
| **OsonGo Kuryer** | Kuryerlar | `apps/courier` | `uz.osongo.courier` |
| **OsonGo Admin** | Super Admin | `apps/admin` | `uz.osongo.admin` |

**Ilovalar qanday bog'langan:** mijoz buyurtma beradi → restoran yoki magazin
uni qabul qilib tayyorlaydi → kuryer olib ketib yetkazadi → mijoz holatni
jonli kuzatadi. Mijoz ustani chaqiradi → usta so'rovni bajaradi. Admin
hammasini tasdiqlaydi va kuzatadi. Ma'lumot almashuvi Supabase orqali
(Realtime va RPC), har kim faqat o'ziga ruxsat etilganini ko'radi (RLS).

Hisob qaysi ilovaga tegishli bo'lsa, faqat o'sha ilovaga kiradi; boshqasiga
kirsa, qaysi ilovani o'rnatish kerakligi aytiladi.

| Bosh sahifa | Restoranlar | Ustalar | Magazinlar | Kuzatuv |
|---|---|---|---|---|
| ![Bosh sahifa](docs/screenshots/customer_home.png) | ![Restoranlar](docs/screenshots/customer_restaurants.png) | ![Ustalar](docs/screenshots/customer_masters.png) | ![Magazinlar](docs/screenshots/customer_shops.png) | ![Kuzatuv](docs/screenshots/customer_tracking.png) |

| Restoran: buyurtmalar taxtasi | Super Admin: statistika |
|---|---|
| ![Buyurtmalar taxtasi](docs/screenshots/restaurant_orders_desktop.png) | ![Statistika](docs/screenshots/admin_dashboard_desktop.png) |

> Skrinshotlar testlarda **namunaviy ma'lumot** bilan chizilgan (xarita
> kafellari testda yuklanmaydi). `assets/images/` dagi rasmlar dizayn
> maketidan kesib olingan vaqtinchalik namunalar — ishga chiqarishdan oldin
> sifatli rasmlarga almashtiring.

## Mundarija

- [Imkoniyatlar](#imkoniyatlar)
- [Tez boshlash](#tez-boshlash)
- [Ma'lumotlar bazasi](#malumotlar-bazasi)
- [Testlar](#testlar)
- [Arxitektura](#arxitektura)
- [Xavfsizlik](#xavfsizlik)
- [Hali qilinmagan](#hali-qilinmagan)

## Imkoniyatlar

### Mijoz (`apps/customer`)

- Restoranlar va taomlar, magazinlar va mahsulotlar, bitta savat va buyurtma.
- Ustalar: yo'nalish bo'yicha tanlash, qo'ng'iroq, uyga chaqirish.
- Yetkazib berishni kuzatish: bosqichlar, kuryer joylashuvi va telefoni.
- Mahsulot va xizmat buyurtmalari tarixi, baholash, shikoyat.
- Xabarlar, hudud tanlash, sevimli do'konlar.

### Hamkorlar (`apps/restaurant`, `apps/shop`, `apps/master`, `apps/courier`)

| Rol | Panel | Imkoniyatlar |
|---|---|---|
| Restoran egasi | `/restaurant` | Buyurtmalar taxtasi (qabul / rad / tayyorlanmoqda / kuryerga tayyor), menyu va narxlar, kunlik va oylik daromad, tarix |
| Magazin egasi | `/restaurant` | Yuqoridagilar + **ombor qoldig'i** va kam qoldiq ogohlantirishi |
| Usta | `/master` | Yangi so'rovlar, mijoz manzili, ish holati, narx, daromad, baholar |
| Kuryer | `/courier` | Yangi vazifalar, xarita va manzil, holatlar, daromad, joylashuvni ulashish |

Har bir hamkor tekshiruv uchun hujjat yuklaydi va admin xabarlarini oladi.

### Super Admin (`apps/admin`)

| Modul | Vazifasi |
|---|---|
| Statistika | Savdo, komissiya, buyurtmalar, kunlik diagramma, eng yaxshi do'konlar |
| Buyurtmalar | Barcha buyurtma va xizmat so'rovlari, bekor qilish |
| Foydalanuvchilar | Qidirish, rol berish, bloklash |
| Xodimlar | Restoran, magazin, usta va kuryer hisobini yaratish / chiqarish |
| Tasdiqlash | Do'kon va ustalarni tasdiqlash, hujjatlar, alohida komissiya |
| Servislar | Bosh sahifa bo'limlarini yaratish, tahrirlash, o'chirish |
| Kategoriyalar | Kategoriya va subkategoriya |
| Komissiyalar | Har bir servis uchun foiz |
| Tariflar / Obunalar | Hamkor tariflari va biriktirish |
| Aksiyalar | Reklama kampaniyalari va chegirma bannerlari |
| Xabarnomalar | Rol bo'yicha yoki hammaga xabar |
| Hududlar | Viloyat, shahar, tuman |
| Moliya | Komissiya, to'lov, qaytarish qaydlari |
| Nizolar | Shikoyatni ko'rib chiqish va qaror |
| Firibgarlik | Qoidaga asoslangan shubhali holatlar |

## Tez boshlash

Kerak: Flutter (stable, Dart ≥ 3.13), VS Code + Flutter kengaytmasi yoki
Android Studio, Supabase loyihasi.

```bash
git clone https://github.com/oyatillosadullayev55-u/FoodGO.git
cd FoodGO
flutter pub get        # barcha ilovalar uchun bir marta (pub workspace)
```

### VS Code

Papkani oching, **Run and Debug** (`Ctrl+Shift+D`) bo'limida konfiguratsiyani
tanlang: har bir ilova uchun *Chrome* va *Android* varianti bor
(masalan, *Kuryer · Android*). Test va tahlil: **Terminal → Run Task**.

### Terminal

```bash
cd apps/customer          # yoki restaurant, shop, master, courier, admin
flutter run               # ulangan telefon yoki emulyator
flutter run -d chrome     # veb
```

APK (kichik, protsessor bo'yicha bo'lingan):

```bash
cd apps/courier
flutter build apk --release --split-per-abi --target-platform android-arm,android-arm64
```

Zamonaviy telefonlar uchun `app-arm64-v8a-release.apk`, eski telefonlar uchun
`app-armeabi-v7a-release.apk`. Imzo kaliti barcha ilovalar uchun bitta: repo
ildizidagi `key.properties` (gitga kirmaydi); bo'lmasa debug kalit ishlatiladi.

### Supabase manzili

Standart qiymat [`env.dart`](packages/osongo_core/lib/core/constants/env.dart) da.
O'z loyihangiz uchun `env.example.json` dan `env.json` yarating (u gitga
kirmaydi):

```bash
cd apps/customer
flutter run -d chrome --dart-define-from-file=../../env.json
```

## Ma'lumotlar bazasi

> Asosiy jadvallar (`profiles`, `restaurants`, `categories`, `products`,
> `orders`, `order_items`) va `create_order()` funksiyasi Supabase loyihasida
> **oldindan mavjud bo'lishi kerak** — ularning DDL'i bu repoda yo'q.

Dashboard → **SQL Editor** da fayllarni shu tartibda ishga tushiring:

| # | Fayl | Vazifasi |
|---|---|---|
| 1 | `supabase/seed_demo.sql` | Demo restoran va taomlar (ixtiyoriy) |
| 2 | `supabase/roles_setup.sql` | Rollar, RLS, buyurtma holati funksiyalari |
| 3 | `supabase/super_app.sql` | **Super-app:** magazin, usta, servislar, admin modullari |
| 4 | `supabase/seed_super_demo.sql` | Demo magazinlar, ustalar, hududlar (ixtiyoriy) |

Ishga tushirishdan oldin zaxira nusxa oling. Skriptlar qayta ishga
tushirilishi mumkin. **`roles_setup.sql` ni qayta ishga tushirsangiz, undan
keyin `super_app.sql` ni ham qayta ishga tushiring** (birinchisi RLS
siyosatlarini qayta yozadi).

`roles_setup.sql` dagi admin emailini o'zingiznikiga moslang (fayl ichida
bir necha joyda uchraydi).

Keyin xodim yaratish funksiyasini joylang:

```bash
supabase functions deploy admin-create-user
```

`super_app.sql` ishga tushirilmaguncha restoranlar oqimi avvalgidek ishlaydi,
yangi bo'limlar esa "baza hali tayyorlanmagan" xabarini ko'rsatadi. Yangi
yaratilgan do'kon va usta admin tasdiqlamaguncha mijozlarga ko'rinmaydi.

### Buyurtma va xizmat holatlari

```
Buyurtma: pending → accepted → preparing → ready_for_pickup
          → courier_assigned → picked_up → on_the_way → delivered
Xizmat:   new → accepted → on_the_way → in_progress → completed
```

Bekor qilingan yoki rad etilgan buyurtmada ombor qoldig'i qaytariladi.
`delivered` va `completed` holatida komissiya serverda hisoblanadi.

## Testlar

```bash
dart analyze packages apps
cd packages/osongo_core
flutter test                      # logika va barcha asosiy ekranlar
cd ../../tool/sql_test
npm install
npm test                          # SQL va ruxsatlar (xotiradagi Postgres)
```

- Ekran testlari telefon, tor telefon (320 px) va desktop o'lchamida
  layout xatolarini ushlaydi. Skrinshot olish:
  `flutter test --dart-define=SCREENSHOTS=true` → `build/screenshots/`.
- SQL testlari haqiqiy Supabase'ga ulanmaydi: asosiy jadvallarning soxta
  nusxasida (`tool/sql_test/stubs.sql`) ishlaydi. Shuning uchun haqiqiy
  bazangizdagi tuzilish farq qilsa, avval sinov loyihasida tekshiring.

## Arxitektura

```
apps/                 oltita ilova: har birida faqat main.dart, ikonka, nom
│                     va platforma sozlamalari (android, ios, web)
├── customer/  restaurant/  shop/  master/  courier/  admin/
packages/osongo_core/ umumiy kod: barcha ekranlar, dizayn, modellar, Supabase
├── lib/core/         router (har ilova uchun routes_*.dart), tema, widgetlar
├── lib/models/       buyurtma, do'kon, mahsulot, marketplace modellari
├── lib/repositories/ Supabase bilan ishlash
├── lib/features/     auth, customer, restaurant, master, courier, admin ...
├── assets/           rasmlar va logotip
└── test/             logika va ekran testlari
supabase/             SQL va Edge Function
tool/                 ilovalarni sozlash, ikonkalar, SQL testlari
```

- Har bir ilova faqat o'z yo'llarini (`routes_<ilova>.dart`) ulaydi, shuning
  uchun boshqa ilovalarning ekranlari uning APK'siga kirmaydi.
- Ilova nomi, ID'si va rangi [`tool/apps.json`](tool/apps.json) da.
  O'zgartirgach: `python tool/setup_apps.py` va `python tool/generate_icons.py`.

- Magazin `restaurants` jadvalida `kind = 'shop'` bilan saqlanadi, shuning
  uchun savat, buyurtma, kuryer va daromad oqimi restoran bilan umumiy.
- Oddiy admin modullari bitta tavsifdan quriladi
  ([`resources.dart`](packages/osongo_core/lib/features/admin/resources.dart)):
  yangi jadval boshqaruvi uchun `AdminResource` qo'shish kifoya.

## Xavfsizlik

- Rol `profiles.role` dan olinadi; mijoz uni o'zgartira olmaydi.
- Barcha jadvallarda RLS. Admin ruxsati server tomonda `is_admin()` bilan
  tekshiriladi — ilovadagi tekshiruv faqat qulaylik uchun.
- Buyurtma va xizmat holati faqat RPC orqali o'zgaradi.
- Hamkor o'z tasdiq holati, komissiyasi va reytingini o'zgartira olmaydi.
- Hujjatlar yopiq `partner-docs` bucket'ida; faqat egasi va admin ko'radi.
- `service_role` kalitini ilovaga yoki repoga qo'ymang.

> ⚠️ **Eski o'rnatishlar uchun muhim.** `roles_setup.sql` va `super_app.sql`
> da ruxsat siyosatlari bo'yicha xavfsizlik tuzatishlari bor. Ularni bazada
> imkon qadar tez qayta ishga tushiring.

## Hali qilinmagan

- **Onlayn to'lov yo'q** — faqat naqd. Moliya moduli hisob-kitobni qayd etadi,
  pul o'tkazmaydi.
- Aksiyadagi chegirma foizi bannerda ko'rsatiladi, buyurtma summasiga
  **qo'llanmaydi**. Promokod yo'q.
- Obuna tariflari qayd etiladi, avtomatik cheklov yoki to'lov yo'q.
- Hudud tanlovi hozircha katalogni filtrlamaydi.
- Xabarnomalar ilova ichida; push yuborish (FCM) server qismi sozlanmagan.
- Xaritadagi chiziq to'g'ri chiziq, taxminiy vaqt shu masofadan hisoblanadi.
- Kuryer joylashuvi faqat panel ochiq turganda yuboriladi (fon rejimi yo'q).
- Daromad buyurtma **yaratilgan** sana bo'yicha guruhlanadi.
- Profil sahifasidagi "OsonGo Club" ballari va ba'zi menyu bandlari namuna.
- iOS imzo va bundle ID sozlanmagan (Xcode'da qilinadi).

Qo'shimcha: [kirish va email sozlamalari](docs/AUTH.md) ·
[ilovalar ro'yxati](tool/apps.json)
