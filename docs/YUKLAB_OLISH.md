# OsonGo ilovalarini yuklab olish

Versiya: **v1.0.0-beta.3** (sinov versiyasi)

Har kim faqat o'ziga kerakli ilovani o'rnatadi. Ilovalar bir-biri bilan
bog'langan: mijoz buyurtma bersa, do'kon, kuryer va usta uni darhol o'z
ilovasida ko'radi.

## Qaysi faylni olish kerak?

- **arm64** — deyarli barcha telefonlar (2017 yildan keyin chiqqanlar). Avval shuni oling.
- **armv7** — faqat juda eski telefonlar, arm64 o'rnatilmasa.

| Ilova | Kim uchun | Zamonaviy telefon | Eski telefon | Hajmi |
|---|---|---|---|---|
| **OsonGo** | Mijozlar | [arm64](https://github.com/oyatillosadullayev55-u/FoodGO/releases/download/v1.0.0-beta.3/OsonGo-customer-arm64.apk) | [armv7](https://github.com/oyatillosadullayev55-u/FoodGO/releases/download/v1.0.0-beta.3/OsonGo-customer-armv7.apk) | ~10 MB |
| **OsonGo Restoran** | Restoran egalari | [arm64](https://github.com/oyatillosadullayev55-u/FoodGO/releases/download/v1.0.0-beta.3/OsonGo-restaurant-arm64.apk) | [armv7](https://github.com/oyatillosadullayev55-u/FoodGO/releases/download/v1.0.0-beta.3/OsonGo-restaurant-armv7.apk) | ~10 MB |
| **OsonGo Magazin** | Magazin egalari | [arm64](https://github.com/oyatillosadullayev55-u/FoodGO/releases/download/v1.0.0-beta.3/OsonGo-shop-arm64.apk) | [armv7](https://github.com/oyatillosadullayev55-u/FoodGO/releases/download/v1.0.0-beta.3/OsonGo-shop-armv7.apk) | ~10 MB |
| **OsonGo Usta** | Ustalar | [arm64](https://github.com/oyatillosadullayev55-u/FoodGO/releases/download/v1.0.0-beta.3/OsonGo-master-arm64.apk) | [armv7](https://github.com/oyatillosadullayev55-u/FoodGO/releases/download/v1.0.0-beta.3/OsonGo-master-armv7.apk) | ~10 MB |
| **OsonGo Kuryer** | Kuryerlar | [arm64](https://github.com/oyatillosadullayev55-u/FoodGO/releases/download/v1.0.0-beta.3/OsonGo-courier-arm64.apk) | [armv7](https://github.com/oyatillosadullayev55-u/FoodGO/releases/download/v1.0.0-beta.3/OsonGo-courier-armv7.apk) | ~10 MB |
| **OsonGo Admin** | Administrator | [arm64](https://github.com/oyatillosadullayev55-u/FoodGO/releases/download/v1.0.0-beta.3/OsonGo-admin-arm64.apk) | [armv7](https://github.com/oyatillosadullayev55-u/FoodGO/releases/download/v1.0.0-beta.3/OsonGo-admin-armv7.apk) | ~10 MB |

Barcha fayllar bitta sahifada: [Releases](https://github.com/oyatillosadullayev55-u/FoodGO/releases).

## O'rnatish

1. Havolani telefonda bosing, fayl yuklanadi.
2. Yuklangan faylni oching.
3. Telefon "Noma'lum manbalardan o'rnatish"ga ruxsat so'rasa — **Ruxsat berish**.
4. **O'rnatish** ni bosing.

Bir telefonga bir nechta ilovani o'rnatish mumkin: har biri o'z ikonkasi va
rangi bilan turadi.

## Kirish

- **Mijoz** ilovada o'zi ro'yxatdan o'tadi (yoki mehmon sifatida katalogni ko'radi).
- **Restoran, Magazin, Usta, Kuryer** hisoblarini administrator yaratadi
  va email hamda parolni beradi.
- Hisob faqat o'z ilovasiga kiradi. Boshqasiga kirsangiz, qaysi ilovani
  o'rnatish kerakligi aytiladi.

Batafsil: [foydalanuvchi qo'llanmasi](QOLLANMA.md).

## Bu versiyada nima yangi (beta.3)

- **Yuklab olish hajmi ~2 baravar kichik.** Ilova kodi APK ichida siqilgan.
- **Internetsiz ham ko'rinadi.** Avval ochilgan do'kon, mahsulot, kategoriya
  va ustalar telefonda saqlanadi. Sahifaga qaytganda ular qayta yuklanmaydi.
- **Yangi dizayn** (Google Stitch maketi): binafsha ranglar, Plus Jakarta Sans
  shrifti, yangi bosh sahifa.
- **PIN kod bilan topshirish.** Mijoz kuzatuv sahifasidagi 4 xonali kodni
  kuryerga aytadi. Kuryer buyurtmani faqat shu kod bilan yopadi.
- **Buyurtmalar tarixi:** qidiruv va saralash (Faol, Yetkazilgan, Bekor
  qilingan).
- **Baholash:** tezkor teglar ("Tez yetkazildi", "Mazali" va boshqalar).
- **Restoran paneli:** "Bugungi tushum" kartasi. Menyuda stop-list va qidiruv.
- **Kuryer ilovasi:** "Radar qidirmoqda" holati, o'rtacha va oylik daromad.

Oldingi versiya (beta.2): har rolning alohida ilovasi, qidiruv kengaydi,
buyurtma berish sahifasi tuzatildi, ilovalar bir-biriga xabar beradi.

## Bilish kerak

- Bu **sinov versiyasi**: Play Market uchun emas, debug kalit bilan imzolangan.
- To'lov hozircha faqat **naqd**.
- Yangi imkoniyatlar ishlashi uchun administrator Supabase'da
  `supabase/migrations` fayllarini ishga tushirgan bo'lishi kerak
  ([README](../README.md#malumotlar-bazasi-backend)).
- **Server hozir ishlamayapti.** Supabase loyihasi to'xtatilgan, shuning
  uchun ilovalar ochiladi, lekin ma'lumot yuklanmaydi. Server qayta yoqilgach,
  ilovani qayta o'rnatish shart emas.
- beta.2 o'rnatilgan bo'lsa, beta.3 ni ustidan o'rnating: ma'lumotlar
  (savat, sevimlilar) saqlanib qoladi.
