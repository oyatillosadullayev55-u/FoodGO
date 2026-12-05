---
name: ui-ux-design
description: OsonGo UI/UX workflow - match Flutter screens to the Figma design, use design tokens (AppColors, app_tokens, Plus Jakarta Sans), shared widgets, responsive layout, dark mode, accessibility and screenshot comparison. Use when creating or polishing any screen, or editing design/figma.
---

# UI/UX dizayn (OsonGo)

## 1. Manbalar

| Nima | Qayerda |
|---|---|
| Figma fayli | https://www.figma.com/design/doP5ImwkCqzK6Q0YoCvEE2 |
| Ekran ↔ fayl jadvali | `design/figma/README.md` ("Kod bilan bog'liqlik") |
| Tokenlar (CSS) | `design/figma/base.css` |
| Tokenlar (Flutter) | `packages/osongo_core/lib/core/theme/app_colors.dart`, `app_tokens.dart`, `app_theme.dart` |
| Tayyor widgetlar | `packages/osongo_core/lib/core/widgets/` (`ui.dart` va boshqalar) |
| Qo'llanma | `docs/DIZAYN.md` |

Figma MCP ulangan bo'lsa (`get_design_context`, `get_screenshot`,
`get_variable_defs`), qiymatlarni ko'z bilan emas, shu yerdan oling.
Ulanmagan bo'lsa, `design/figma/*.html` va `base.css` dan oling.

## 2. Figma'ga moslash tartibi

1. Ekranni Figma'da va kodda toping (jadval bo'yicha).
2. Solishtirish jadvalini tuzing:

   | Element | Figma | Kod |
   |---|---|---|
   | Sarlavha | 20/700, `#1B1B1F` | 18/600 |
   | Karta radiusi | 16 | 12 |

3. Faqat farqlarni tuzating. Qiymatni **tokendan** oling; yo'q bo'lsa,
   tokenga qo'shishni taklif qiling, kodga qattiq yozmang.
4. Skrinshot oling va qayta solishtiring (7-bo'lim).

## 3. Dizayn tizimi

- **Rang:** faqat `AppColors` va `Theme.of(context).colorScheme`.
  `Color(0xFF...)` ni sahifaga yozmang.
- **Shrift:** Plus Jakarta Sans (paket ichida; ilovada
  `packages/osongo_core/PlusJakartaSans`). Og'irliklar: 400, 500, 600,
  700, 800. Uslubni `Theme.of(context).textTheme` dan oling.
- **Oraliq va radius:** `app_tokens.dart` dagi qiymatlar. 4/8 px panjara.
- **Ikonka:** mavjud to'plam (Material/Cupertino); yangi ikonka to'plami
  qo'shishdan oldin ruxsat.

## 4. Komponentlar

Yangi widget yozishdan oldin tekshiring: `SoftCard`, `SectionHeader`,
`ChipsBar`, `AppImage`, `PromoBanner`, `StatusPill`, `StatTile`,
`AdaptiveGrid`, `RatingLine`, `AsyncValueView`, `EmptyView`, `ErrorView`,
`ContentFrame`, `QuantityStepper`, `CatalogScaffold`.
Yangi umumiy komponent — faqat 2+ joyda kerak bo'lsa.

## 5. UX qoidalari

- Har ekranda 4 holat: **yuklanish** (skeleton/indikator), **bo'sh**
  (tushuntirish + harakat tugmasi), **xato** (`friendlyError` +
  "Qayta urinish"), **ma'lumot**.
- Asosiy harakat bitta va ko'zga tashlanadigan; xavfli harakat
  (bekor qilish, o'chirish) tasdiq dialogi bilan.
- Forma: inline validatsiya, to'g'ri klaviatura turi
  (`TextInputType.phone`), "Yuborilmoqda..." holatida tugma disabled.
- Pul: `formatSom()`. Sana: `intl`.
- Matn o'zbek tilida, qisqa va aniq.

## 6. Responsiv va accessibility

- 320 px kenglikda overflow yo'q (uzun nomlarda `maxLines` + `ellipsis`).
- Planshet/desktop: `ContentFrame`, `AdaptiveGrid`, `LayoutBuilder`.
- Tungi rejim: har yangi rangni ikkala rejimda tekshiring.
- Bosiladigan joy ≥ 48×48; kontrast ≥ 4.5:1; ikonka-tugmada `tooltip`;
  rasmda `semanticLabel`; `textScaler` 1.3 da buzilmasin.

## 7. Vizual tekshiruv

```bash
cd packages/osongo_core
flutter test --dart-define=SCREENSHOTS=true
```

Natija `packages/osongo_core/build/screenshots/`. Figma ekrani bilan yonma-yon
solishtiring. Figma ekranlari testi: `test/figma_screens_test.dart`.

`design/figma/*.html` o'zgarsa: `python design/figma/build.py`, keyin
`design/figma/out/` ni brauzerda oching. Figma faylining o'ziga yozish
(`html_to_figma`) — faqat foydalanuvchi so'rasa.

## 8. Yakun

`dart analyze packages apps` va `flutter test` toza o'tsin; skrinshot
natijasini ayting. Mantiqqa tegadigan o'zgarish kerak bo'lsa —
`flutter-expert` ga topshiring.
