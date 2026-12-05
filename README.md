# OsonGo — barchasi bir ilovada

> 📱 **Ilovani o'rnatish va foydalanish:** [foydalanuvchi qo'llanmasi](docs/QOLLANMA.md) · [APK yuklab olish](docs/YUKLAB_OLISH.md) · [dizayn](docs/DIZAYN.md) · [Figma](https://www.figma.com/design/doP5ImwkCqzK6Q0YoCvEE2)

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

## Ma'lumotlar bazasi (backend)

Backend to'liq Supabase'da: alohida server yo'q. Hammasi `supabase/` ichida.

| Fayl | Vazifasi |
|---|---|
| `migrations/…01_base_schema.sql` | Foydalanuvchi, kategoriya, do'kon, mahsulot, buyurtma jadvallari; `create_order` (narx serverda); qurilma tokenlari; rasm ombori |
| `migrations/…02_roles_and_orders.sql` | Rollar, ruxsat qoidalari (RLS), buyurtma holati va kuryer funksiyalari |
| `migrations/…03_super_app.sql` | Magazin, usta, xizmat so'rovlari, baho, shikoyat, komissiya, tarif, aksiya, moliya, admin statistikasi |
| `migrations/…04_notifications_push_storage.sql` | Ilovalar orasidagi xabarlar, push trigger, rasm ombori ruxsatlari |
| `migrations/…05_delivery_pin.sql` | Buyurtmani mijozning 4 xonali PIN kodi bilan topshirish (`confirm_delivery`) |
| `migrations/…06_security_hardening.sql` | Xavfsizlik tuzatishlari: egalik faqat `owner_id` bo'yicha, ro'yxatdan o'tgan har kim mijoz, bloklanganlar, holat o'tishlari, bitta komissiya, kuryer uchun `available_orders()` (PII siz), mehmon uchun ustun ruxsatlari. O'zi yetarli: eski 01–05 ustidan ham ishlaydi |
| `seed.sql` | Demo ma'lumot (ixtiyoriy) |
| `functions/admin-create-user` | Admin xodim hisobini yaratadi yoki o'chiradi |
| `functions/send-push` | Xabarni telefonlarga yuboradi (Firebase) |

### O'rnatish: Supabase CLI bilan (tavsiya)

```bash
supabase link --project-ref <project-ref>
supabase db push                 # migratsiyalar tartib bilan
supabase functions deploy admin-create-user
supabase functions deploy send-push
```

Lokal sinov uchun (Docker kerak): `supabase start`, keyin `supabase db reset`
(migratsiyalar va `seed.sql`).

### O'rnatish: CLI'siz

Dashboard → **SQL Editor** da `supabase/migrations/` dagi fayllarni nomi
bo'yicha tartib bilan, keyin xohlasangiz `seed.sql` ni ishga tushiring.

- Avval qo'lda sozlangan bazada ham xavfsiz: mavjud jadvallar qayta
  yaratilmaydi, yetishmagan ustunlar qo'shiladi. Baribir **oldin zaxira
  nusxa oling**.
- `…02` ni qayta ishga tushirsangiz, **03–06** ni ham tartib bilan qayta
  ishga tushiring (u RLS siyosatlari va funksiyalarni qayta yozadi; 06
  oxirgi, xavfsiz versiyalarni qaytaradi).
- Migratsiyalar email bo'yicha rol bermaydi: ro'yxatdan o'tgan har kim
  `customer`. Admin tayinlash (SQL Editor, foydalanuvchi id si bilan):

  ```sql
  update public.profiles set role = 'admin' where id = '<user uuid>';
  ```

  Hamkor (do'kon, usta, kuryer) hisoblari admin panelidan
  (`admin-create-user`) yaratiladi.
- Yangi do'kon va usta admin tasdiqlamaguncha mijozlarga ko'rinmaydi.

### Production'ga 06 ni chiqarish (chek-list)

1. **Zaxira nusxa oling** (Dashboard → Database → Backups yoki `pg_dump`).
2. Migratsiyalar qanday qo'llanganini tekshiring: `supabase migration list`
   (CLI bilan) yoki SQL Editor'da qo'lda ishlatilganmi. CLI bilan bo'lsa,
   `supabase db push` faqat 06 ni ishga tushiradi — 06 shu uchun o'zi
   yetarli. Qo'lda bo'lsa, SQL Editor'da faqat 06 ni ishga tushiring.
3. 06 dan **oldin** audit so'rovlari:

   ```sql
   -- Mijoz bo'lmagan profillar (email bo'yicha noto'g'ri berilgan rol yo'qmi?)
   select id, email, role, is_blocked from public.profiles
   where role <> 'customer' order by role, email;
   -- owner_id siz, faqat owner_email li do'konlar
   select id, name, owner_email from public.restaurants
   where owner_email is not null and owner_id is null;
   -- Takroriy komissiyalar
   select order_id, count(*) from public.transactions
   where kind = 'commission' and status <> 'cancelled'
   group by order_id having count(*) > 1;
   ```

4. 06 ni ishga tushiring. `NOTICE: owner_id siz do'konlar ...` xabarida
   egasiz qolgan do'konlar id si chiqadi — ularga `owner_id` ni qo'lda
   qo'ying. 06 dan keyin takroriy komissiyalar `cancelled` bo'ladi
   (o'chirilmaydi); 3-banddagi so'rovlar bilan qayta tekshiring.
5. **Yangi ilova build'ini 06 bilan birga chiqaring.** Eski build'lar
   mehmon (anon) sifatida `select *` qiladi va 06 dan keyin
   "permission denied" oladi.
6. `supabase functions deploy admin-create-user` (bloklangan admin rad
   etiladi, hamkor o'chirilganda do'kon uziladi).
7. Production'da `seed.sql` ni **hech qachon** ishga tushirmang (demo
   hisoblarga rol beradi).

### Push xabarlar (ixtiyoriy)

Sozlanmasa, xabarlar faqat ilova ichida ko'rinadi.

1. Firebase loyihasi: har bir ilovani Android ilova sifatida qo'shing
   (ID'lar yuqoridagi jadvalda) va `google-services.json` ni
   `apps/<ilova>/android/app/` ga qo'ying.
2. Firebase → Project settings → Service accounts → **Generate new private
   key**, so'ng: `supabase secrets set FIREBASE_SERVICE_ACCOUNT="$(cat key.json)"`
   (JSON'ni repoga qo'ymang).
3. SQL Editor'da bir marta:
   ```sql
   select vault.create_secret('https://<project-ref>.supabase.co', 'project_url');
   select vault.create_secret('<service_role kaliti>', 'service_role_key');
   ```

### Ilovalar qanday bog'langan

| Hodisa | Kim xabar oladi |
|---|---|
| Mijoz buyurtma berdi | Do'kon egasi ("Yangi buyurtma") |
| Do'kon "kuryerga tayyor" qildi | Barcha kuryerlar ("Yangi topshiriq") |
| Buyurtma holati o'zgardi | Mijoz |
| Mijoz ustani chaqirdi | Usta |
| Usta holatni o'zgartirdi | Mijoz |
| Shikoyat hal qilindi | Mijoz |
| Admin xabar yubordi | Tanlangan rol yoki hamma |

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
- **Ma'lumotlar telefonda.** Savat, sevimlilar, hudud va tanishtiruv
  `SharedPreferences` da turadi. Katalog (do'konlar, mahsulotlar,
  kategoriyalar, ustalar, xizmatlar) ham saqlanadi:
  [`offline_cache.dart`](packages/osongo_core/lib/core/utils/offline_cache.dart).
  - Internet bo'lsa har doim yangisi olinadi.
  - Internet bo'lmasa oxirgi saqlangan ro'yxat ko'rsatiladi.
  - Sahifadan chiqilgach natija 5 daqiqa xotirada turadi va orqaga
    qaytganda qayta yuklanmaydi.
  - Buyurtma, telefon va manzil keshga yozilmaydi.
- **APK hajmi.** Flutter dvigateli va dastur kodi APK ichida siqilgan
  (`packaging.jniLibs.useLegacyPackaging = true`). Yuklab olinadigan fayl
  taxminan 2 baravar kichik, telefonga o'rnatilgani avvalgicha.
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

> ⚠️ **Eski o'rnatishlar uchun muhim.** Migratsiyalarda ruxsat siyosatlari
> bo'yicha xavfsizlik tuzatishlari bor. Ularni bazada imkon qadar tez
> qayta ishga tushiring.

## Hali qilinmagan

- **Onlayn to'lov yo'q** — faqat naqd. Moliya moduli hisob-kitobni qayd etadi,
  pul o'tkazmaydi.
- Aksiyadagi chegirma foizi bannerda ko'rsatiladi, buyurtma summasiga
  **qo'llanmaydi**. Promokod yo'q.
- Obuna tariflari qayd etiladi, avtomatik cheklov yoki to'lov yo'q.
- Hudud tanlovi hozircha katalogni filtrlamaydi.
- Push uchun Firebase loyihasi va `google-services.json` ni o'zingiz qo'shasiz (yuqoriga qarang); ilovada push hozircha ishga tushirilmaydi.
- Xaritadagi chiziq to'g'ri chiziq, taxminiy vaqt shu masofadan hisoblanadi.
- Kuryer joylashuvi faqat panel ochiq turganda yuboriladi (fon rejimi yo'q).
- Daromad buyurtma **yaratilgan** sana bo'yicha guruhlanadi.
- Profil sahifasidagi "OsonGo Club" ballari va ba'zi menyu bandlari namuna.
- iOS imzo va bundle ID sozlanmagan (Xcode'da qilinadi).

Qo'shimcha: [foydalanuvchi qo'llanmasi](docs/QOLLANMA.md) · [dizayn va ekranlar holati](docs/DIZAYN.md) · [kirish va email sozlamalari](docs/AUTH.md) ·
[ilovalar ro'yxati](tool/apps.json)
