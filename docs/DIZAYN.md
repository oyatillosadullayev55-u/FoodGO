# OsonGo dizayni: Stitch maketi va ilova

Maket: Google Stitch loyihasi "stitch_marketplace_platform_ui_design"
(44 ta ekran, 8 ta sxema rasmi va "Hyper-Commerce Modern" dizayn tizimi).

Bu hujjatda:

- dizayn tizimi kodga qanday o'tkazilgani;
- maketdagi har bir ekran ilovada qayerda ekani va qay darajada mos kelishi;
- nima hali qilinmagani va nega.

![Stitch va ilova: bosh sahifa](screenshots/stitch_bosh_sahifa.png)

## Figma fayli

**https://www.figma.com/design/doP5ImwkCqzK6Q0YoCvEE2**

| Sahifa | Ichida |
|---|---|
| Dizayn tizimi | Ranglar, matn uslublari, soyalar; Button, Chip, Status badge, Input komponentlari |
| Mijoz ilovasi | Restoranlar, Restoran sahifasi, Savat, Buyurtma berish, Profil, Kirish |
| Hamkor ilovalari | Restoran paneli, Menyu va stop-list, Kuryer radari, PIN bilan topshirish |

- Ranglar, oraliqlar va burchaklar Figma'da **o'zgaruvchi** (Variables):
  `Primitives` → `Color` → `Layout`. Komponentlar shu o'zgaruvchilarga
  bog'langan.
- Har bir tokenning kod sintaksisida Flutter'dagi nomi turadi
  (`AppColors.primary`, `AppSpace.md`, `AppRadius.lg`). Shuning uchun
  Figma'dagi nom kodda ham shunday topiladi.
- Ekranlar [`design/figma/`](../design/figma) dagi HTML'dan yig'ilgan:
  `python design/figma/build.py`, so'ng `html_to_figma`. Bu HTML Flutter
  ekranlari uchun ham namuna bo'ladi.
- Figma bepul (Starter) tarifida: 3 ta sahifa va o'zgaruvchilarda bitta
  rejim. Shuning uchun Figma'da faqat yorug' rejim bor, tungi rejim kodda.

![Figma: mijoz ilovasi](screenshots/figma_mijoz.png)

---

## 1. Dizayn tizimi

Hammasi bitta joyda: `packages/osongo_core/lib/core/theme/`. Oltita ilova
shu mavzuni ishlatadi, shuning uchun o'zgarish hammasiga birdan tushadi.

### Ranglar — `app_colors.dart`

| Vazifa | Rang | Nom |
|---|---|---|
| Asosiy tugma, faol holat | `#5B21B6` | `AppColors.primary` |
| Gradient oxiri | `#7C3AED` | `AppColors.primaryLight` |
| Indigo urg'u, "Barchasi" havolalari | `#4F46E5` | `AppColors.secondary` |
| Mayin binafsha fon | `#F5F3FF` | `AppColors.primarySoft` |
| Ikkinchi darajali tugma chegarasi | `#DDD6FE` | `AppColors.primaryBorder` |
| Asosiy matn | `#0F172A` | `AppColors.dark` |
| Izoh matni | `#64748B` | `AppColors.grey` |
| Chegara | `#E2E8F0` | `AppColors.borderLight` |
| Ekran foni | `#FAF8FF` | `AppColors.scaffold` |
| Muvaffaqiyat / Ogohlantirish / Xato | `#10B981` / `#F59E0B` / `#EF4444` | `success` / `warning` / `error` |

Soyalar ham maketdagidek uch darajada:

- `AppColors.cardShadow` — kartalar;
- `AppColors.overlayShadow` — menyu va oynalar;
- `AppColors.primaryGlow` — asosiy tugma nuri.

### Shrift

**Plus Jakarta Sans** (400, 500, 600, 700, 800) ilova ichiga qo'shilgan:
`packages/osongo_core/assets/fonts/`. Internetsiz ham ishlaydi, hajmi ~400 KB.
Faqat lotin harflari va belgilar qoldirilgan. Litsenziya: SIL OFL 1.1
(`assets/fonts/OFL.txt`).

Maketda matnlar uchun Inter ham bor. Uni ataylab qo'shmadim: butun ilova
bitta shriftda yaxlit ko'rinadi va APK kichikroq bo'ladi.

### Oraliq va burchaklar — `app_tokens.dart`

Figma'dagi `Layout` o'zgaruvchilari bilan bir xil nomlangan.

| Token | Qiymat | Qayerda |
|---|---|---|
| `AppSpace.xs` / `sm` / `md` / `lg` / `xl` | 4 / 8 / 16 / 24 / 32 | belgi va matn / yaqin elementlar / karta ichi / bo'limlar / katta bloklar |
| `AppRadius.sm` / `md` / `lg` / `xl` / `full` | 8 / 12 / 16 / 24 / 999 | ichki rasm / maydon va rasm / karta / banner va oyna / chip va tugma |

### Umumiy komponentlar — `core/widgets/ui.dart`

| Widget | Figma | Vazifasi |
|---|---|---|
| `SoftCard` | Elevation/Card | Oq karta, ingichka chegara va soya |
| `ImagePill` | — | Rasm ustidagi "30–40 daq", "Tugagan" |
| `RatingPill` | — | "★ 4.8 (12.5K)" |
| `StatusChip` | Status badge | Buyurtma holati |
| `StepIndicator` | — | "✓ Savat ── 2 Manzil ── 3 Tasdiq" |
| `SummaryRow` | — | Hisob qatori |
| `BottomActionBar` | Elevation/Overlay | Pastdagi asosiy tugma paneli |
| `OpenStatePill` | — | "● Ochiq · 23:00 gacha" (ish vaqtidan hisoblanadi) |

### Shakllar — `app_theme.dart`

| Element | Maket | Ilovada |
|---|---|---|
| Karta, katalog katakchasi | 16 px | `AppTheme.radius` |
| Kiritish maydoni | 12 px, `#F8FAFC` fon, `#E2E8F0` chegara | `inputDecorationTheme` |
| Banner, pastdan chiqadigan oyna | 24 px | `InkCard`, `PromoBanner`, `bottomSheetTheme` |
| Chip, holat belgisi, kichik tugma | to'liq dumaloq | `chipTheme`, `FilledButton`, `StatusChip` |
| Katta tugma | 52 px balandlik | `ElevatedButton` |

---

## 2. Ekranlar bo'yicha holat

Belgilar:

- ✅ — maketdagi tuzilishga keltirildi;
- 🎨 — yangi ranglar, shrift va kartalar bor, joylashuv avvalgicha;
- ⏳ — ekran yo'q yoki uning uchun backend imkoniyati yo'q.

### Mijoz ilovasi (OsonGo)

| Maketdagi ekran | Holat | Ilovada |
|---|---|---|
| `osongo_bosh_sahifa_superapp` | ✅ | Bosh sahifa: logotip, manzil, qidiruv, tezkor tugmalar, banner, "Xizmatlar katalogi", faol buyurtma qatori, tanlangan restoran va usta, "OsonGo biznes" |
| `buyurtmalar_tarixi_osongo` | ✅ | Buyurtmalar: qidiruv, Barchasi / Faol / Yetkazilgan / Bekor qilingan saralash, "Kuzatish", "Chek", "Qayta buyurtma" |
| `buyurtmani_baholash_va_sharh_qoldirish_osongo` | ✅ | Baholash oynasi: yulduz, daraja nomi ("A'lo daraja (5.0)"), tezkor teglar. Rasm yuklash va choy puli yo'q |
| `jonli_buyurtma_va_kuryer_kuzatuvi_osongo` | ✅ | Kuzatuv: xarita, bosqichlar, kuryer, tarkib va **topshirish PIN kodi** |
| `restoranlar_katalogi_osongo` | ✅ | Restoranlar: qidiruv, kategoriyalar, katta kartalar (vaqt, sevimli, reyting, "Ochiq · 23:00 gacha") |
| `restoran_va_taom_konstruktori_osongo` | ✅ | Restoran sahifasi: katta rasm, ma'lumot kartasi, bo'limga o'tkazuvchi chiplar, o'ngda rasmli mahsulotlar. Taom "konstruktori" (porsiya, qo'shimchalar) yo'q: bazada variant jadvali yo'q |
| `magazinlar_va_supermarket_katalogi_osongo` | 🎨 | Magazinlar va Mahsulotlar |
| `mahsulot_kartochkasi_pdp_osongo` | 🎨 | Mahsulot do'kon sahifasida. Alohida mahsulot sahifasi, rang/xotira tanlash va bo'lib to'lash yo'q |
| `marketplace_savatchasi_osongo`, `savat_va_to_lov_osongo` | ✅ | Savat: do'kon, rasmli mahsulotlar, yetkazish va to'lov, hisob. Bir savatda faqat bitta do'kon; promokod va keshbek yo'q |
| `buyurtmani_rasmiylashtirish_va_to_lov_osongo` | ✅ | Buyurtma berish: bosqichlar, manzil va xarita, aloqa, "Eshik oldida qoldirish", to'lov, pastda jami summa. To'lov faqat naqd |
| `buyurtma_va_kafolatlangan_to_lov` | ⏳ | Escrow (kafolatlangan) to'lov yo'q: to'lov tizimi ulanmagan |
| `buyurtma_cheki_va_tafsilotlari_osongo` | 🎨 | Kuzatuv sahifasidagi tarkib va summa. QR chek va PDF yo'q |
| `usta_chaqirish_va_xizmatlar_oqimi_osongo` | 🎨 | Usta sahifasi → "Ustani chaqirish". Muammo turlari narxi, shoshilinch/rejali vaqt va rasm yo'q |
| `kuryer_bilan_aloqa_va_chat_osongo` | ⏳ | Chat yo'q. Hozir kuryerga qo'ng'iroq tugmasi bor |
| `mijoz_profili_va_osongo_pay_hamyoni_osongo` | ✅ | Profil: gradient sarlavha, haqiqiy ko'rsatkichlar (buyurtma, sevimli, xizmat), ishlaydigan bandlar. OsonGo Pay hamyoni, kartalar va keshbek yo'q |
| `ro_yxatdan_o_tish_va_rolni_tanlash_osongo` | ✅ | Kirish: gradient sarlavha, forma kartasi, "Mehmon sifatida davom etish". Ro'yxatdan o'tishda rol tanlanmaydi: har rolning o'z ilovasi bor |
| `profilni_to_ldirish_va_xush_kelibsiz_osongo` | 🎨 | Ro'yxatdan o'tish shaklida ism va telefon |
| `sms_tasdiqlash_va_xavfsizlik_osongo` | ⏳ | SMS kod yo'q: kirish email va parol bilan |
| `hisobni_tiklash_osongo`, `yangi_parol_o_rnatish_osongo`, `tiklash_muvaffaqiyatli_va_sessiyalar_osongo` | 🎨 | Parolni tiklash: emailga 6 xonali kod. Faol qurilmalar ro'yxati yo'q |
| `telefon_raqamni_almashtirish_osongo` | ⏳ | Raqamni almashtirish oqimi yo'q |

### Restoran va Magazin ilovalari

| Maketdagi ekran | Holat | Ilovada |
|---|---|---|
| `buyurtmalar_osongo_hamkor` | ✅ | Bosh sahifa: "Bugungi tushum" gradient kartasi, yangi va faol buyurtmalar soni, buyurtma kartalari |
| `menyu_va_stop_list_osongo_hamkor` | ✅ | Menyu: jami / stop-listdagi soni, qidiruv, sotuvdan olish, "Barchasini faollashtirish" |
| `moliya_va_balans_osongo_hamkor` | 🎨 | Statistika: bugungi, oylik, komissiyadan keyingi summa, 14 kunlik diagramma. Pul yechish va e-faktura yo'q |
| `muassasa_profili_osongo_hamkor` | 🎨 | Profil: nom, manzil, ish vaqti, xarita, hujjatlar. Xodimlar, POS va printer ulash yo'q |
| `hamkor_boshqaruv_paneli_crm` | 🎨 | Kompyuterda: buyurtmalar ustunlarda |

### Kuryer ilovasi

| Maketdagi ekran | Holat | Ilovada |
|---|---|---|
| `buyurtmalar_radari_osongo_kuryer` | ✅ | Topshiriqlar: bugungi daromad, o'rtacha, oylik; "Radar qidirmoqda" holati; masofa va daromadli taklif |
| `buyurtma_topshirish_va_pin_kod_tasdiqlash_osongo_kuryer` | ✅ | "Yetkazib berdim" → mijoz PIN kodi va raqamli klaviatura. Rasm bilan topshirish va "Mijoz eshik ochmadi" yo'q |
| `jonli_marshrut_va_yetkazish_osongo_kuryer` | 🎨 | Xarita bo'limi. Burilishma-burilish navigatsiya yo'q |
| `daromad_va_balans_osongo_kuryer` | 🎨 | Daromad: kunlik va oylik. Kartaga yechish va kvestlar yo'q |
| `kuryer_profili_va_termosumka_osongo` | 🎨 | Profil va hujjatlar. Termosumka tekshiruvi va transport turi yo'q |

### Usta ilovasi

Maketda ustaning alohida ekrani yo'q. Usta ilovasi 🎨 holatida: so'rovlar,
daromad, baholar va profil.

### Admin ilovasi

| Maketdagi ekran | Holat | Ilovada |
|---|---|---|
| `hamkorlar_ro_yxati_va_nazorat` | 🎨 | Tasdiqlash va Foydalanuvchilar |
| `hamkor_hujjatlari_va_kyc_tekshiruv` | 🎨 | Tasdiqlash → hujjatlarni ko'rish |
| `yangi_hamkor_qo_shish_anketa` | 🎨 | Xodimlar → hisob yaratish |
| `hamkor_muvaffaqiyatli_qo_shildi_success_qr` | 🎨 | Parol bir marta ko'rsatiladi. QR va PDF yo'q |
| `komissiya_shartnomasi_va_tarif_sozlamasi` | 🎨 | Komissiyalar va Tariflar |
| `osongo_biznes_va_tariflar` | 🎨 | Tariflar va Obunalar |

### Taqdimot sahifalari

`osongo_ekotizimi_master_taqdimot…`, `osongo_investorlar_uchun_moliyaviy_reja…`
va `image.png_1…8` ilova ekrani emas. Ular investor taqdimoti va maket
sxemalari, shuning uchun kodga o'tkazilmagan.

---

## 3. Yangi imkoniyat: buyurtmani PIN kod bilan topshirish

Maketdagi "Buyurtmani topshirish va PIN tasdiqlash" ekrani backend bilan
birga qilindi.

1. Buyurtma yaratilganda baza 4 xonali kod beradi.
2. Kodni faqat mijoz ko'radi: kuzatuv sahifasidagi **Topshirish kodi** kartasi.
3. Kuryer **Yetkazib berdim** ni bossa, PIN klaviaturasi ochiladi.
   Buyurtma faqat to'g'ri kod bilan "Yetkazildi" bo'ladi.
4. Har bir xato kod sanaladi. 5 marta xato bo'lsa, buyurtmani faqat
   administrator yopa oladi.

| Qism | Fayl |
|---|---|
| Jadval, trigger, `confirm_delivery()` | `supabase/migrations/20261201000005_delivery_pin.sql` |
| Kodsiz "Yetkazildi"ni taqiqlash | `set_order_status()` — `…02_roles_and_orders.sql` |
| Mijoz kartasi | `features/customer/orders/delivery_pin_card.dart` |
| Kuryer klaviaturasi | `features/courier/pin_handover_dialog.dart` |
| SQL testi | `tool/sql_test/run.mjs` — "PIN kod: …" |

Kod alohida `order_delivery_codes` jadvalida turadi. Unga RLS qo'yilgan:
kuryer, do'kon va boshqalar uni o'qiy olmaydi, hech kim qo'lda yoza olmaydi.

Migratsiya qo'llanmagan bazada ilova avvalgidek ishlaydi: kod chiqmaydi,
kuryer buyurtmani PINsiz yopadi.

> Supabase'ga `05_delivery_pin.sql` ni qo'llang va `02_roles_and_orders.sql`
> ni qayta ishga tushiring. `set_order_status()` o'sha faylda yangilangan.

![Kuryer: PIN kod](screenshots/courier_pin.png)

---

## 4. Keyingi bosqich (backend kerak)

Bu imkoniyatlar maketda bor, lekin ular uchun avval server tomoni kerak:

| Imkoniyat | Nima kerak |
|---|---|
| OsonGo Pay, Uzcard/Humo, Click/Payme, escrow | To'lov provayderi bilan shartnoma va Edge Function |
| Promokod va keshbek | `promotions` jadvalidan kod tekshiruvi `create_order` ichida |
| Kuryer bilan chat | `messages` jadvali va Realtime |
| SMS bilan kirish va raqam almashtirish | SMS provayderi (Eskiz, Play Mobile) va Supabase Phone Auth |
| Taom variantlari va qo'shimchalar | `product_options` jadvali, `create_order` da narx hisobi |
| QR / PDF chek | Chek raqami va PDF yaratuvchi funksiya |
| Faol qurilmalar ro'yxati | Supabase sessiyalarini boshqarish |

---

## 5. Tekshirish

```powershell
cd packages\osongo_core; flutter test
```

```powershell
cd tool\sql_test; npm test
```

Ekran rasmlarini qayta olish:

```powershell
cd packages\osongo_core; flutter test --dart-define=SCREENSHOTS=true
```

Rasmlar `packages/osongo_core/build/screenshots/` ga tushadi.
