# OsonGo — foydalanuvchi qo'llanmasi

OsonGo — ovqat, magazinlar, ustalar va yetkazib berish xizmati. U oltita
ilovadan iborat: har kim faqat o'ziga keragini o'rnatadi. Ilovalar bir-biri
bilan bog'langan: mijoz buyurtma bersa, do'kon, kuryer va usta buni darhol
o'z ilovasida ko'radi.

| Ilova | Kim uchun | Nima qiladi |
|---|---|---|
| **OsonGo** | Mijozlar | Taom, mahsulot buyurtma qilish, usta chaqirish, kuzatish |
| **OsonGo Restoran** | Restoran egalari | Buyurtmalarni qabul qilish, menyu, daromad |
| **OsonGo Magazin** | Magazin egalari | Buyurtmalar, mahsulot va ombor, savdo |
| **OsonGo Usta** | Ustalar | Xizmat so'rovlari, ish holati, daromad, baholar |
| **OsonGo Kuryer** | Kuryerlar | Yetkazish vazifalari, xarita, daromad |
| **OsonGo Admin** | Administrator | Hamkorlarni tasdiqlash, statistika, sozlamalar |

![Mijoz ilovasi](screenshots/customer_home.png)

---

## O'rnatish

1. [Yuklab olish sahifasi](YUKLAB_OLISH.md) yoki [Releases](https://github.com/oyatillosadullayev55-u/FoodGO/releases)
   sahifasini telefoningizda oching.
2. O'zingizga kerakli ilovani yuklab oling:
   - **`…-arm64.apk`** — deyarli barcha zamonaviy telefonlar uchun (2017 yildan keyingi).
   - **`…-armv7.apk`** — faqat juda eski telefonlar uchun, birinchisi o'rnatilmasa.
3. Faylni oching. Telefon "Noma'lum manbalardan o'rnatish"ga ruxsat
   so'rasa, ruxsat bering.
4. Bir telefonga bir nechta ilovani o'rnatish mumkin: ular alohida
   ikonka bilan turadi.

---

## Mijoz: OsonGo

### Birinchi marta

- Ilova ochilganda qisqa tanishtiruv chiqadi; **O'tkazib yuborish**
  bilan darhol boshlashingiz mumkin.
- Kirmasdan ham katalogni ko'ra olasiz (**Mehmon sifatida davom etish**).
  Buyurtma berish uchun **Ro'yxatdan o'tish**: ism, telefon, email va parol.

### Taom yoki mahsulot buyurtma qilish

1. **Bosh sahifa** → **Restoranlar** yoki **Magazinlar** (yoki tepadagi
   qidiruv: taom, mahsulot, do'kon yoki usta nomini yozing).
2. Do'konni oching, kerakli narsaning yonidagi **Qo'shish** tugmasini bosing.
   Miqdorni **−** / **+** bilan o'zgartiring.
3. Pastdagi **Savatga o'tish** → **Buyurtma berish**.
4. Manzilni yozing, telefonni tekshiring va **xaritada uyingizni bosib
   belgilang** (kuryer aynan shu nuqtaga keladi).
5. Kerak bo'lsa izoh qoldiring (mo'ljal, domofon kodi) yoki
   **Eshik oldida qoldirish** ni yoqing.
6. **Buyurtma berish** — to'lov naqd, kuryerga beriladi.

> Bir savatga faqat bitta do'kondan narsa qo'shiladi. Boshqa do'kondan
> qo'shsangiz, ilova eski savatni tozalashni so'raydi.

![Buyurtma berish](screenshots/extra_checkout.png)

### Buyurtmani kuzatish

**Buyurtmalar** bo'limida buyurtmani oching: bosqichlar
(Buyurtma → Tayyor → Yo'lda → Yetkazildi), xaritada kuryer joylashuvi,
taxminiy vaqt va kuryerga qo'ng'iroq tugmasi ko'rinadi. Holat o'zgarsa,
**Xabarlar** bo'limiga xabar keladi.

**Topshirish kodi.** Kuzatuv sahifasida 4 xonali kod turadi. Buyurtmani
qo'lingizga olgach, shu kodni kuryerga ayting: kuryer kodsiz buyurtmani
"Yetkazildi" qila olmaydi. Kodni oldindan hech kimga bermang.

Buyurtmani do'kon tayyorlashni boshlaguncha bekor qilish mumkin.
Yetkazilgandan keyin **Baholash** va muammo bo'lsa **Muammo haqida xabar
berish** tugmalari chiqadi.

### Usta chaqirish

1. **Bosh sahifa** → **Ustalar**, yo'nalishni tanlang (Santexnik, Elektrik...).
2. Ustani oching: reyting, narx va boshqa mijozlar fikri ko'rinadi.
3. **Ustani chaqirish** → xizmat turi, manzil, telefon va muammo tavsifi.
4. Holatni **Buyurtmalar → Xizmatlar** bo'limida kuzating. Ish tugagach
   ustani baholang.

---

## Restoran va Magazin egasi

Hisobni administrator beradi (email va parol). Yangi do'kon admin
tasdiqlaguncha mijozlarga ko'rinmaydi — tepada sariq ogohlantirish turadi.

- **Buyurtmalar.** Yangi buyurtma kelganda xabar keladi. **Qabul qilish**
  → **Tayyorlashni boshlash** (magazinda **Yig'ishni boshlash**) →
  **Kuryerga tayyor**. Shundan keyin buyurtma kuryerlarga ko'rinadi.
  Kerak bo'lsa **Rad etish**.
  Kutish vaqti rangli ko'rsatiladi: yashil — yangi, sariq — 4 daqiqadan
  ko'p, qizil — 10 daqiqadan ko'p kutyapti. Avval qizillarini qabul qiling.
- **Menyu / Mahsulotlar.** **Qo'shish** tugmasi: nom, narx, kategoriya,
  rasm. Magazinda **ombor qoldig'i** ham kiritiladi; qoldiq kamaysa
  ogohlantirish chiqadi, tugasa mijoz uni buyurtma qila olmaydi.
  Vaqtincha yo'q narsani o'chirgich bilan sotuvdan oling.
- **Statistika.** Bugungi va oylik daromad, komissiyadan keyingi summa,
  14 kunlik diagramma va tarix.
- **Profil.** Nom, manzil, ish vaqti, xaritadagi joylashuv. Tekshiruv uchun
  pasport yoki guvohnoma rasmini shu yerda yuklang.

![Restoran paneli](screenshots/restaurant_orders_phone.png)

---

## Usta: OsonGo Usta

- **Buyurtmalar** — **Yangi**, **Jarayonda**, **Tugagan** bo'limlari.
  Yangi so'rovni **Qabul qilish** yoki **Rad etish**, so'ng
  **Yo'lga chiqdim** → **Ishni boshlash** → **Yakunlash**.
  Yakunlashda mijozdan olingan summani kiritasiz.
- Mijozga qo'ng'iroq qilish uchun uning telefonini bosing.
- **Daromad**, **Baholar** va **Profil** (narx, yo'nalish, "Buyurtma qabul
  qilaman" o'chirgichi, hujjatlar).

![Usta paneli](screenshots/master_requests.png)

---

## Kuryer: OsonGo Kuryer

1. **Topshiriqlar** bo'limida do'konlar tayyorlagan buyurtmalar chiqadi:
   olib ketish va yetkazish manzili, masofa, daromad.
2. **Qabul qilish** — buyurtma sizga biriktiriladi (boshqa kuryer endi
   ololmaydi).
3. Do'kondan olgach **Olib ketdim** → **Yo'lga chiqdim** →
   **Yetkazib berdim**. Mijozdan naqd summani oling.
4. **Yetkazib berdim** bosilganda raqamli klaviatura chiqadi. Mijozdan
   ilovasidagi 4 xonali **PIN kod**ni so'rang va kiriting. 5 marta xato
   kiritilsa, buyurtmani administrator yopadi.
5. **Xarita** bo'limida yo'nalish ko'rinadi. Faol buyurtma paytida
   joylashuvingiz mijozga ko'rinadi — ilovani ochiq tuting.
6. **Daromad** — kunlik va oylik hisob.

Joylashuvga ruxsat so'ralganda **Ruxsat berish** ni tanlang.

![Kuryer paneli](screenshots/courier_new.png)

---

## Administrator: OsonGo Admin

Telefonda ham, kompyuterda ham ishlaydi. Chap menyuda bo'limlar:

- **Umumiy ko'rinish** — savdo, buyurtmalar, tasdiq kutayotganlar.
- **Xodimlar** — restoran, magazin, usta va kuryer hisobini yaratish.
  Parol faqat bir marta ko'rsatiladi: nusxalab, xodimga bering.
- **Tasdiqlash** — yangi do'kon va ustalarni tasdiqlash, hujjatlarni
  ko'rish, alohida komissiya belgilash.
- **Foydalanuvchilar** — qidirish, rol berish, bloklash.
- **Xizmatlar katalogi, Kategoriyalar, Komissiyalar, Tariflar, Marketing,
  Xabarnomalar, Hududlar, Moliya, Shikoyatlar, Firibgarlik.**

![Admin paneli](screenshots/admin_dashboard_desktop.png)

---

## Ko'p beriladigan savollar

**"Bu hisob boshqa ilovaga tegishli" chiqdi.**
Har hisob faqat o'z ilovasiga kiradi. Masalan, kuryer hisobi bilan
OsonGo Kuryer ilovasiga kiring. Ekranda qaysi ilova kerakligi yozilgan.

**"Internet bilan aloqa yo'q".**
Internetni tekshiring va **Qayta urinish** ni bosing. Avval ochilgan
do'kon, mahsulot va ustalar internetsiz ham ko'rinadi. Buyurtma berish
uchun esa internet kerak.

**Savatim yo'qolmaydimi?**
Yo'q. Savat, sevimlilar va tanlangan shahar telefonda saqlanadi: ilovani
yopib ochsangiz ham joyida turadi.

**Parolni unutdim.**
Kirish sahifasida **Parolni unutdingizmi?** → emailingizga kelgan
6 xonali kod bilan yangi parol o'rnating.

**Buyurtma tugmasi ishlamayapti.**
Xaritada uy joylashuvi belgilanganini, manzil va telefon to'liq
yozilganini tekshiring. Do'kon yopiq bo'lsa, buyurtma qabul qilinmaydi.

**To'lov qanday?**
Hozircha faqat naqd — kuryerga yoki ustaga beriladi.

---

Texnik hujjat (dasturchilar uchun): [README](../README.md).
Dizayn va ekranlar holati: [DIZAYN.md](DIZAYN.md).
