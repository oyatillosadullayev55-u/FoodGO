---
name: osongo-check
description: OsonGo'da o'zgarishlarni tekshirish, testlarni yurgizish, ilovani ishga tushirish yoki APK yig'ish kerak bo'lganda ishlating. Use before saying work is done, and to run or build the six apps (customer, restaurant, shop, master, courier, admin).
---

# OsonGo: tekshirish, ishga tushirish, yig'ish

## Tekshiruv

```bash
dart analyze packages apps        # loyiha ildizidan
cd packages/osongo_core
flutter test                      # umumiy kod va barcha ekranlar
```

Ilovaning o'z testi (nomi va yo'llari): `cd apps/<ilova> && flutter test`.

Ikkalasi ham toza o'tishi kerak. Xato bo'lsa, natijasini ayting; testni
o'chirib yoki lintni `ignore` qilib yashirmang.

`supabase/` o'zgargan bo'lsa:

```bash
cd tool/sql_test
npm install    # birinchi marta
npm test
```

SQL testlari xotiradagi Postgres'da ishlaydi, haqiqiy Supabase'ga ulanmaydi.
O'tkazib yuborilgan bo'lsa, buni aytib o'ting.

UI o'zgargan bo'lsa, `packages/osongo_core` ichida skrinshot olib ko'ring
(`packages/osongo_core/build/screenshots/`):

```bash
flutter test --dart-define=SCREENSHOTS=true
```

## Ishga tushirish

Oltita ilova: `apps/customer`, `restaurant`, `shop`, `master`, `courier`,
`admin`. Bog'liqliklar ildizda bir marta o'rnatiladi (`flutter pub get`).

```bash
cd apps/courier
flutter run               # telefon yoki emulyator
flutter run -d chrome     # veb
```

O'z Supabase loyihasi uchun `env.example.json` dan `env.json` yarating va
`--dart-define-from-file=../../env.json` qo'shing. `env.json`, `key.properties` va
keystore fayllari gitga kirmaydi.

## APK

```bash
cd apps/customer
flutter build apk --release --split-per-abi --target-platform android-arm,android-arm64
```

Natija: `build/app/outputs/flutter-apk/app-arm64-v8a-release.apk` (zamonaviy
telefonlar) va `app-armeabi-v7a-release.apk` (eski telefonlar). Imzo kaliti
ildizdagi `key.properties`; bo'lmasa debug kalit.

Ilova nomi, ID yoki rangi o'zgarsa: `tool/apps.json` ni tahrirlab,
`python tool/setup_apps.py` va `python tool/generate_icons.py`.

CI sozlamasi: `.github/workflows/ci.yml`.
