# OsonGo ilovalarini yuklab olish

Versiya: **v1.0.0-beta.5** (sinov versiyasi)

Har kim faqat o'ziga kerakli ilovani o'rnatadi. Ilovalar bir-biri bilan
bog'langan: mijoz buyurtma bersa, do'kon, kuryer va usta uni darhol o'z
ilovasida ko'radi.

## Qaysi faylni olish kerak?

- **arm64** — deyarli barcha telefonlar (2017 yildan keyin chiqqanlar). Avval shuni oling.
- **armv7** — faqat juda eski telefonlar, arm64 o'rnatilmasa.

| Ilova | Kim uchun | Zamonaviy telefon | Eski telefon | Hajmi |
|---|---|---|---|---|
| **OsonGo** | Mijozlar | [arm64](https://github.com/oyatillosadullayev55-u/FoodGO/releases/download/v1.0.0-beta.5/OsonGo-customer-arm64.apk) | [armv7](https://github.com/oyatillosadullayev55-u/FoodGO/releases/download/v1.0.0-beta.5/OsonGo-customer-armv7.apk) | ~10 MB |
| **OsonGo Restoran** | Restoran egalari | [arm64](https://github.com/oyatillosadullayev55-u/FoodGO/releases/download/v1.0.0-beta.5/OsonGo-restaurant-arm64.apk) | [armv7](https://github.com/oyatillosadullayev55-u/FoodGO/releases/download/v1.0.0-beta.5/OsonGo-restaurant-armv7.apk) | ~10 MB |
| **OsonGo Magazin** | Magazin egalari | [arm64](https://github.com/oyatillosadullayev55-u/FoodGO/releases/download/v1.0.0-beta.5/OsonGo-shop-arm64.apk) | [armv7](https://github.com/oyatillosadullayev55-u/FoodGO/releases/download/v1.0.0-beta.5/OsonGo-shop-armv7.apk) | ~10 MB |
| **OsonGo Usta** | Ustalar | [arm64](https://github.com/oyatillosadullayev55-u/FoodGO/releases/download/v1.0.0-beta.5/OsonGo-master-arm64.apk) | [armv7](https://github.com/oyatillosadullayev55-u/FoodGO/releases/download/v1.0.0-beta.5/OsonGo-master-armv7.apk) | ~10 MB |
| **OsonGo Kuryer** | Kuryerlar | [arm64](https://github.com/oyatillosadullayev55-u/FoodGO/releases/download/v1.0.0-beta.5/OsonGo-courier-arm64.apk) | [armv7](https://github.com/oyatillosadullayev55-u/FoodGO/releases/download/v1.0.0-beta.5/OsonGo-courier-armv7.apk) | ~10 MB |
| **OsonGo Admin** | Administrator | [arm64](https://github.com/oyatillosadullayev55-u/FoodGO/releases/download/v1.0.0-beta.5/OsonGo-admin-arm64.apk) | [armv7](https://github.com/oyatillosadullayev55-u/FoodGO/releases/download/v1.0.0-beta.5/OsonGo-admin-armv7.apk) | ~10 MB |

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

## Bu versiyada nima yangi (beta.5)

- **Xavfsizlik:** do'kon egaligi faqat hisob bo'yicha beriladi, kuryer
  mijoz telefoni va manzilini buyurtmani olgandan keyingina ko'radi.
- **Xatolar tuzatildi:**
  - restoran/magazin panelida ruxsat bo'lmasa, mahsulotni saqlash yoki
    o'chirish endi "ruxsat yo'q" deb aytadi (avval jim o'tib ketardi);
  - ilova ochilayotganda tozalangan savat endi qaytib chiqmaydi;
  - takroriy buyurtma, mehmon savati va qidiruvdagi xatolar.
- **Dizayn:** tungi rejimda matnlar aniqroq, tugmalar kattaroq (48 px),
  miqdor tugmalari ekran o'quvchida ishlaydi.

Oldingi versiya (beta.4): Figma dizayni (restoranlar, savat, buyurtma
berish, profil, kirish).

## Bilish kerak

- Bu **sinov versiyasi**: Play Market uchun emas, debug kalit bilan imzolangan.
- To'lov hozircha faqat **naqd**.
- Yangi imkoniyatlar ishlashi uchun administrator Supabase'da
  `supabase/migrations` fayllarini (06-xavfsizlik migratsiyasi ham)
  ishga tushirgan bo'lishi kerak
  ([README](../README.md#malumotlar-bazasi-backend)).
- **Server hozir ishlamayapti.** Supabase loyihasi to'xtatilgan, shuning
  uchun ilovalar ochiladi, lekin ma'lumot yuklanmaydi. Server qayta yoqilgach,
  ilovani qayta o'rnatish shart emas.
- Oldingi versiya o'rnatilgan bo'lsa, beta.5 ni ustidan o'rnating: ma'lumotlar
  (savat, sevimlilar) saqlanib qoladi.
