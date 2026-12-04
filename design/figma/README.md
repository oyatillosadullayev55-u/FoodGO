# Figma ekranlari

Figma fayli: https://www.figma.com/design/doP5ImwkCqzK6Q0YoCvEE2

| Fayl | Nima |
|---|---|
| `base.css` | Dizayn tizimi tokenlari: Figma o'zgaruvchilari va `AppColors` bilan bir xil |
| `mijoz.html` | Mijoz ilovasi ekranlari: Restoranlar, Restoran sahifasi, Savat, Buyurtma berish, Profil, Kirish |
| `hamkor.html` | Restoran paneli, Menyu va stop-list, Kuryer radari, PIN bilan topshirish |
| `build.py` | Shablonga shrift, rasm (base64) va ikonkalarni qo'yib, `out/` ga yozadi |

## Yangilash

1. `mijoz.html` yoki `hamkor.html` ni o'zgartiring. Har bir ekran — `class="screen"`.
2. Yig'ing:

   ```powershell
   python design/figma/build.py
   ```

3. Brauzerda `design/figma/out/mijoz.html` ni ochib tekshiring.
4. Figma'ga yuklash Claude Code'dagi Figma MCP orqali bo'ladi: `html_to_figma`
   (`cssSelector: ".screen"`, sahifa: "Mijoz ilovasi" yoki "Hamkor ilovalari").
   Har bir ekran alohida tahrirlanadigan frame bo'lib tushadi.

`out/` gitga kirmaydi: unda base64 shrift va rasmlar bor, har safar qayta yig'iladi.

## Kod bilan bog'liqlik

| Figma ekrani | Flutter fayli |
|---|---|
| 01 Restoranlar katalogi | `features/customer/catalog/restaurants_page.dart`, `store_list_card.dart` |
| 02 Restoran sahifasi | `features/customer/restaurants/restaurant_page.dart`, `products/product_tile.dart` |
| 03 Savat | `features/customer/cart/cart_page.dart` |
| 04 Buyurtma berish | `features/customer/checkout/checkout_page.dart` |
| 05 Profil | `features/customer/profile/profile_page.dart` |
| 06 Kirish | `features/auth/presentation/login_page.dart` |
| Restoran paneli, Menyu | `features/restaurant/order_board.dart`, `menu_view.dart` |
| Kuryer radari, PIN | `features/courier/courier_home_page.dart`, `pin_handover_dialog.dart` |
