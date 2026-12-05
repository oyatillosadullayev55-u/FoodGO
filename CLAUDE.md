# OsonGo (Foodgo) — Claude uchun loyiha qo'llanmasi

Ovqat, magazin, usta va yetkazib berish ekotizimi. Oltita Flutter ilova va
bitta umumiy paket, hammasi bitta Supabase bazasi bilan ishlaydi.

## Stack (haqiqiy holat)

| Qatlam | Texnologiya |
|---|---|
| Ilovalar | Flutter, Dart `^3.13.4`, pub workspace (monorepo) |
| Holat | `flutter_riverpod` 3 |
| Navigatsiya | `go_router` 18 |
| Backend | **Supabase**: PostgreSQL, RLS, RPC (SQL funksiyalar), Realtime, Auth (JWT), Storage, Edge Functions (Deno) |
| Push | Firebase Cloud Messaging |
| Xarita | `flutter_map` + `latlong2`, `geolocator` |
| Testlar | `flutter_test` (unit + widget), SQL testlari `tool/sql_test` (PGlite, Node) |
| CI | `.github/workflows/ci.yml` |

**FastAPI hozir loyihada yo'q.** REST API o'rniga Supabase (PostgREST + RPC)
ishlatiladi. Python faqat `tool/` va `design/figma/build.py` skriptlarida.
Alohida FastAPI servis qo'shish arxitektura qarori: foydalanuvchi aniq
so'ramaguncha qilinmaydi.

## Tuzilma

```
apps/<customer|restaurant|shop|master|courier|admin>/   faqat main.dart + platforma sozlamalari
packages/osongo_core/lib/
  core/        config, router (app_router + routes_*), theme, widgets, utils, services, errors
  features/    auth, customer/*, restaurant, courier, master, partner, admin, delivery, marketplace
  models/      fromMap modellari
  repositories/ Supabase so'rovlari shu yerda
packages/osongo_core/test/   unit va widget testlar, support/ (harness, demo_data)
supabase/      migrations/, functions/, seed.sql, config.toml
tool/          apps.json, setup_apps.py, generate_icons.py, sql_test/
design/figma/  Figma ekranlarining HTML manbasi
```

## Buyruqlar

```bash
flutter pub get                                  # ildizda, bir marta
dart analyze packages apps                       # ildizda
cd packages/osongo_core && flutter test          # asosiy testlar
cd apps/<ilova> && flutter test                  # ilova testi
cd tool/sql_test && npm test                     # supabase/ o'zgarganda
cd apps/<ilova> && flutter run [-d chrome]       # ishga tushirish
```

## Majburiy qoidalar (barcha agentlar uchun)

1. **Avval o'qi, keyin yoz.** Ishni boshlashdan oldin tegishli `pubspec.yaml`,
   eng o'xshash mavjud fayl va kerakli skillni o'qing. Taxmin qilmang.
2. **Mavjud kodni sababsiz o'zgartirmang.** Faqat vazifa uchun kerakli
   joyni tahrirlang. Qayta nomlash, formatlash, "yaxshilash" uchun tegmang.
   Yangi paket (dependency) qo'shishdan oldin so'rang.
3. **Testsiz "tayyor" demang.** Ish tugagach `dart analyze` va tegishli
   `flutter test` (SQL o'zgarsa `npm test` ham) ishga tushirilsin va
   natija aynan aytilsin. Ishga tushirib bo'lmasa: "tekshirilmadi" deb
   sababini ayting.
4. **Xavfli amallardan oldin ruxsat so'rang:** haqiqiy Supabase bazasida SQL,
   `supabase db push/reset`, `supabase functions deploy`, ma'lumot yoki
   fayl o'chirish, migratsiyani qayta yozish, `git push`, `reset --hard`,
   `force`, branch o'chirish, maxfiy kalitlar bilan ishlash.
5. **Sirlar:** `env.json`, `key.properties`, keystore, `service_role` kaliti
   hech qachon kodga, gitga yoki javobga yozilmaydi.
6. **Til:** foydalanuvchiga ko'rinadigan matn va izohlar o'zbek tilida.
   Apostrofli matn qo'sh tirnoqda: `"Do'konlar"`.

## Agentlar jamoasi (`.claude/agents/`)

| Agent | Vazifa | Skill |
|---|---|---|
| `flutter-expert` | Ekran, provider, repository, route, model | `flutter-development` (+ `osongo-feature`) |
| `ui-ux-expert` | Figma'ga mos UI, dizayn tizimi, responsivlik | `ui-ux-design` |
| `backend-expert` | Supabase SQL, RLS, RPC, Edge Function, API xavfsizligi | `backend-development` (+ `osongo-supabase`) |
| `qa-engineer` | Unit, widget, integration va SQL testlar | `testing` (+ `osongo-check`) |
| `code-reviewer` | Xato, xavfsizlik, performance tekshiruvi (faqat o'qiydi) | `code-review` |

### Hamkorlik tartibi

Subagentlar bir-birini to'g'ridan-to'g'ri chaqirmaydi: asosiy sessiya
(orkestr) ularni ketma-ket ishga tushiradi va natijani keyingisiga uzatadi.
Har bir agent javobi oxirida **"Keyingi agent uchun"** bo'limini yozadi.

Odatiy oqim:

```
backend-expert (kerak bo'lsa: jadval/RPC)
   → flutter-expert (model, repository, provider, sahifa)
   → ui-ux-expert (Figma bilan moslik, sayqal)
   → qa-engineer (testlar yozadi va ishga tushiradi)
   → code-reviewer (yakuniy tekshiruv)
```

Agent o'z sohasidan tashqaridagi muammoni ko'rsa, o'zi tuzatmaydi:
"Keyingi agent uchun" bo'limida kim nima qilishi kerakligini yozadi.
