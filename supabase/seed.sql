-- ============================================================
-- OsonGo demo ma'lumotlari (ixtiyoriy).
-- Barcha migratsiyalardan keyin ishga tushiring. `supabase db reset`
-- buni avtomatik bajaradi. Qayta ishga tushirsa dublikat yaratmaydi.
-- Rasm yo'llari "assets/..." ilova ichidagi namunaviy rasmlardir.
-- ============================================================

-- ---------- Restoranlar va taomlar ----------

insert into public.categories (id, name, icon, sort_order) values
  ('c0000000-0000-4000-8000-000000000001', 'Milliy',     '🍲', 1),
  ('c0000000-0000-4000-8000-000000000002', 'Burger',     '🍔', 2),
  ('c0000000-0000-4000-8000-000000000003', 'Pitsa',      '🍕', 3),
  ('c0000000-0000-4000-8000-000000000004', 'Sushi',      '🍣', 4),
  ('c0000000-0000-4000-8000-000000000005', 'Fastfood',   '🍗', 5),
  ('c0000000-0000-4000-8000-000000000006', 'Qahva',      '☕', 6),
  ('c0000000-0000-4000-8000-000000000007', 'Shirinlik',  '🍰', 7),
  ('c0000000-0000-4000-8000-000000000008', 'Salat',      '🥗', 8)
on conflict (id) do nothing;

insert into public.restaurants
  (id, name, description, address, lat, lng, image_url, rating, open_time, close_time) values
  ('b0000000-0000-4000-8000-000000000001', 'Osh Markazi',
   'Toshkent oshi va milliy taomlar',
   'Chilonzor, Bunyodkor ko''chasi 12', 41.285000, 69.204000,
   'https://images.unsplash.com/photo-1563379091339-03b21ab4a4f8?auto=format&fit=crop&w=900&q=75',
   4.9, '09:00:00', '22:00:00'),

  ('b0000000-0000-4000-8000-000000000002', 'Burger House',
   'Amerika uslubidagi mazali burgerlar',
   'Yunusobod, Amir Temur shoh ko''chasi 108', 41.338000, 69.286000,
   'https://images.unsplash.com/photo-1568901346375-23c9450c58cd?auto=format&fit=crop&w=900&q=75',
   4.7, '10:00:00', '23:00:00'),

  ('b0000000-0000-4000-8000-000000000003', 'Pizza Roma',
   'Italyan pitsasi, o''tin pechda pishirilgan',
   'Mirzo Ulug''bek, Buyuk Ipak yo''li 45', 41.325000, 69.335000,
   'https://images.unsplash.com/photo-1513104890138-7c749659a591?auto=format&fit=crop&w=900&q=75',
   4.6, '11:00:00', '23:30:00'),

  ('b0000000-0000-4000-8000-000000000004', 'Sushi Master',
   'Yapon oshxonasi, har kuni yangi sushi',
   'Shayxontohur, Navoiy ko''chasi 30', 41.326000, 69.231000,
   'https://images.unsplash.com/photo-1579871494447-9811cf80d66c?auto=format&fit=crop&w=900&q=75',
   4.8, '11:00:00', '22:30:00'),

  ('b0000000-0000-4000-8000-000000000005', 'Lavash City',
   'Tez va mazali lavash hamda fastfood',
   'Sergeli, Yangi Sergeli 4-kvartal', 41.219000, 69.217000,
   'https://images.unsplash.com/photo-1529006557810-274b9b2fc783?auto=format&fit=crop&w=900&q=75',
   4.5, '09:00:00', '23:00:00'),

  ('b0000000-0000-4000-8000-000000000006', 'Coffee Point',
   'Qahva, desert va ertalabki nonushta',
   'Yakkasaroy, Shota Rustaveli 22', 41.292000, 69.262000,
   'https://images.unsplash.com/photo-1509042239860-f550ce710b93?auto=format&fit=crop&w=900&q=75',
   4.4, '08:00:00', '21:00:00')
on conflict (id) do update
  set lat = excluded.lat,
      lng = excluded.lng,
      address = excluded.address;

insert into public.products
  (id, restaurant_id, category_id, name, price, description, image_url, is_available) values
  -- Osh Markazi
  ('a0000000-0000-4000-8000-000000000001', 'b0000000-0000-4000-8000-000000000001', 'c0000000-0000-4000-8000-000000000001',
   'Osh', 35000, 'Toshkent oshi, qo''y go''shti va sarimsoq bilan',
   'https://images.unsplash.com/photo-1563379091339-03b21ab4a4f8?auto=format&fit=crop&w=600&q=70', true),
  ('a0000000-0000-4000-8000-000000000002', 'b0000000-0000-4000-8000-000000000001', 'c0000000-0000-4000-8000-000000000001',
   'Norin', 28000, 'Qazi va chuchvara bilan an''anaviy norin',
   'https://images.unsplash.com/photo-1552611052-33e04de081de?auto=format&fit=crop&w=600&q=70', true),
  ('a0000000-0000-4000-8000-000000000003', 'b0000000-0000-4000-8000-000000000001', 'c0000000-0000-4000-8000-000000000001',
   'Manti', 30000, 'Bug''da pishirilgan qo''l mantisi (5 dona)',
   'https://images.unsplash.com/photo-1496116218417-1a781b1c416c?auto=format&fit=crop&w=600&q=70', true),
  ('a0000000-0000-4000-8000-000000000004', 'b0000000-0000-4000-8000-000000000001', 'c0000000-0000-4000-8000-000000000001',
   'Lag''mon', 32000, 'Qo''lda tortilgan lag''mon, sabzavotli',
   'https://images.unsplash.com/photo-1569718212165-3a8278d5f624?auto=format&fit=crop&w=600&q=70', true),
  ('a0000000-0000-4000-8000-000000000005', 'b0000000-0000-4000-8000-000000000001', 'c0000000-0000-4000-8000-000000000001',
   'Somsa', 10000, 'Tandirda pishirilgan somsa',
   'https://images.unsplash.com/photo-1601050690597-df0568f70950?auto=format&fit=crop&w=600&q=70', true),

  -- Burger House
  ('a0000000-0000-4000-8000-000000000006', 'b0000000-0000-4000-8000-000000000002', 'c0000000-0000-4000-8000-000000000002',
   'Klassik Burger', 38000, 'Mol go''shtli kotlet, pishloq va sous',
   'https://images.unsplash.com/photo-1568901346375-23c9450c58cd?auto=format&fit=crop&w=600&q=70', true),
  ('a0000000-0000-4000-8000-000000000007', 'b0000000-0000-4000-8000-000000000002', 'c0000000-0000-4000-8000-000000000002',
   'Chizburger', 42000, 'Ikki qatlam pishloqli chizburger',
   'https://images.unsplash.com/photo-1550547660-d9450f859349?auto=format&fit=crop&w=600&q=70', true),
  ('a0000000-0000-4000-8000-000000000008', 'b0000000-0000-4000-8000-000000000002', 'c0000000-0000-4000-8000-000000000002',
   'Double Beef', 55000, 'Ikki kotletli katta burger',
   'https://images.unsplash.com/photo-1606755962773-d324e0a13086?auto=format&fit=crop&w=600&q=70', true),
  ('a0000000-0000-4000-8000-000000000009', 'b0000000-0000-4000-8000-000000000002', 'c0000000-0000-4000-8000-000000000002',
   'Tovuqli Burger', 35000, 'Xamirli tovuq filesi va yangi sabzavotlar',
   'https://images.unsplash.com/photo-1615297928064-24977384d0da?auto=format&fit=crop&w=600&q=70', true),
  ('a0000000-0000-4000-8000-000000000010', 'b0000000-0000-4000-8000-000000000002', 'c0000000-0000-4000-8000-000000000005',
   'Fri kartoshka', 18000, 'Tuzli, qarsildoq fri kartoshka',
   'https://images.unsplash.com/photo-1573080496219-bb080dd4f877?auto=format&fit=crop&w=600&q=70', true),

  -- Pizza Roma
  ('a0000000-0000-4000-8000-000000000011', 'b0000000-0000-4000-8000-000000000003', 'c0000000-0000-4000-8000-000000000003',
   'Margarita', 55000, 'Mozzarella, pomidor sousi va rayhon',
   'https://images.unsplash.com/photo-1574071318508-1cdbab80d002?auto=format&fit=crop&w=600&q=70', true),
  ('a0000000-0000-4000-8000-000000000012', 'b0000000-0000-4000-8000-000000000003', 'c0000000-0000-4000-8000-000000000003',
   'Pepperoni', 62000, 'Pepperoni kolbasa va mozzarella',
   'https://images.unsplash.com/photo-1628840042765-356cda07504e?auto=format&fit=crop&w=600&q=70', true),
  ('a0000000-0000-4000-8000-000000000013', 'b0000000-0000-4000-8000-000000000003', 'c0000000-0000-4000-8000-000000000003',
   '4 Pishloq', 68000, 'Mozzarella, gorgonzola, parmezan va chedder',
   'https://images.unsplash.com/photo-1513104890138-7c749659a591?auto=format&fit=crop&w=600&q=70', true),
  ('a0000000-0000-4000-8000-000000000014', 'b0000000-0000-4000-8000-000000000003', 'c0000000-0000-4000-8000-000000000003',
   'Tovuqli pitsa', 60000, 'Tovuq, qo''ziqorin va pishloq',
   'https://images.unsplash.com/photo-1565299624946-b28f40a0ae38?auto=format&fit=crop&w=600&q=70', true),
  ('a0000000-0000-4000-8000-000000000015', 'b0000000-0000-4000-8000-000000000003', 'c0000000-0000-4000-8000-000000000008',
   'Sezar salat', 32000, 'Tovuqli sezar, parmezan bilan',
   'https://images.unsplash.com/photo-1512621776951-a57141f2eefd?auto=format&fit=crop&w=600&q=70', true),

  -- Sushi Master
  ('a0000000-0000-4000-8000-000000000016', 'b0000000-0000-4000-8000-000000000004', 'c0000000-0000-4000-8000-000000000004',
   'Filadelfiya', 75000, 'Losos, krem-pishloq va bodring (8 dona)',
   'https://images.unsplash.com/photo-1579871494447-9811cf80d66c?auto=format&fit=crop&w=600&q=70', true),
  ('a0000000-0000-4000-8000-000000000017', 'b0000000-0000-4000-8000-000000000004', 'c0000000-0000-4000-8000-000000000004',
   'Kaliforniya', 68000, 'Qisqichbaqa go''shti, avokado va tobiko',
   'https://images.unsplash.com/photo-1553621042-f6e147245754?auto=format&fit=crop&w=600&q=70', true),
  ('a0000000-0000-4000-8000-000000000018', 'b0000000-0000-4000-8000-000000000004', 'c0000000-0000-4000-8000-000000000004',
   'Sake maki', 45000, 'Lososli klassik maki (6 dona)',
   'https://images.unsplash.com/photo-1617196034796-73dfa7b1fd56?auto=format&fit=crop&w=600&q=70', true),
  ('a0000000-0000-4000-8000-000000000019', 'b0000000-0000-4000-8000-000000000004', 'c0000000-0000-4000-8000-000000000004',
   'Tovuqli uramaki', 52000, 'Tovuq va pishloqli uramaki',
   'https://images.unsplash.com/photo-1615485290382-441e4d049cb5?auto=format&fit=crop&w=600&q=70', true),
  ('a0000000-0000-4000-8000-000000000020', 'b0000000-0000-4000-8000-000000000004', 'c0000000-0000-4000-8000-000000000004',
   'Edamame', 22000, 'Bug''langan yashil soya loviyasi',
   'https://images.unsplash.com/photo-1615485290382-441e4d049cb5?auto=format&fit=crop&w=600&q=70', false),

  -- Lavash City
  ('a0000000-0000-4000-8000-000000000021', 'b0000000-0000-4000-8000-000000000005', 'c0000000-0000-4000-8000-000000000005',
   'Standart lavash', 25000, 'Tovuq, sabzavot va maxsus sous',
   'https://images.unsplash.com/photo-1529006557810-274b9b2fc783?auto=format&fit=crop&w=600&q=70', true),
  ('a0000000-0000-4000-8000-000000000022', 'b0000000-0000-4000-8000-000000000005', 'c0000000-0000-4000-8000-000000000005',
   'Pishloqli lavash', 32000, 'Ikki xil pishloq bilan',
   'https://images.unsplash.com/photo-1594007654729-407eedc4be65?auto=format&fit=crop&w=600&q=70', true),
  ('a0000000-0000-4000-8000-000000000023', 'b0000000-0000-4000-8000-000000000005', 'c0000000-0000-4000-8000-000000000005',
   'Tovuqli lavash', 28000, 'Grilda pishirilgan tovuq bilan',
   'https://images.unsplash.com/photo-1546069901-ba9599a7e63c?auto=format&fit=crop&w=600&q=70', true),
  ('a0000000-0000-4000-8000-000000000024', 'b0000000-0000-4000-8000-000000000005', 'c0000000-0000-4000-8000-000000000005',
   'Hot-dog', 18000, 'Sosiska, ketchup va xantal',
   'https://images.unsplash.com/photo-1619740455993-9e612b1af08a?auto=format&fit=crop&w=600&q=70', true),
  ('a0000000-0000-4000-8000-000000000025', 'b0000000-0000-4000-8000-000000000005', 'c0000000-0000-4000-8000-000000000005',
   'Ayran', 8000, 'Salqin milliy ichimlik',
   'https://images.unsplash.com/photo-1571091718767-18b5b1457add?auto=format&fit=crop&w=600&q=70', true),

  -- Coffee Point
  ('a0000000-0000-4000-8000-000000000026', 'b0000000-0000-4000-8000-000000000006', 'c0000000-0000-4000-8000-000000000006',
   'Latte', 22000, 'Mayin sutli espresso',
   'https://images.unsplash.com/photo-1509042239860-f550ce710b93?auto=format&fit=crop&w=600&q=70', true),
  ('a0000000-0000-4000-8000-000000000027', 'b0000000-0000-4000-8000-000000000006', 'c0000000-0000-4000-8000-000000000006',
   'Kapuchino', 20000, 'Ko''pikli klassik kapuchino',
   'https://images.unsplash.com/photo-1572442388796-11668a67e53d?auto=format&fit=crop&w=600&q=70', true),
  ('a0000000-0000-4000-8000-000000000028', 'b0000000-0000-4000-8000-000000000006', 'c0000000-0000-4000-8000-000000000006',
   'Amerika', 18000, 'Kuchli qora qahva',
   'https://images.unsplash.com/photo-1495474472287-4d71bcdd2085?auto=format&fit=crop&w=600&q=70', true),
  ('a0000000-0000-4000-8000-000000000029', 'b0000000-0000-4000-8000-000000000006', 'c0000000-0000-4000-8000-000000000007',
   'Chizkeyk', 28000, 'New York uslubidagi chizkeyk',
   'https://images.unsplash.com/photo-1551024506-0bccd828d307?auto=format&fit=crop&w=600&q=70', true),
  ('a0000000-0000-4000-8000-000000000030', 'b0000000-0000-4000-8000-000000000006', 'c0000000-0000-4000-8000-000000000007',
   'Kruassan', 15000, 'Yangi pishirilgan fransuz kruassani',
   'https://images.unsplash.com/photo-1555507036-ab1f4038808a?auto=format&fit=crop&w=600&q=70', true)
on conflict (id) do nothing;

-- Demo restoranlar darhol mijozlarga ko'rinsin (yangi do'kon odatda
-- admin tasdiqlaguncha yashirin turadi).
update public.restaurants
set verification_status = 'approved', is_active = true
where id::text like 'b0000000-0000-4000-8000-%';

-- ---------- Hududlar, magazinlar, ustalar, aksiyalar ----------
insert into public.regions (id, name, kind, parent_id, sort_order) values
  ('d1000000-0000-4000-8000-000000000001', 'Farg''ona viloyati', 'viloyat', null, 1),
  ('d1000000-0000-4000-8000-000000000002', 'Toshkent shahri',    'viloyat', null, 2),
  ('d1000000-0000-4000-8000-000000000003', 'Farg''ona',  'shahar', 'd1000000-0000-4000-8000-000000000001', 1),
  ('d1000000-0000-4000-8000-000000000004', 'Marg''ilon', 'shahar', 'd1000000-0000-4000-8000-000000000001', 2),
  ('d1000000-0000-4000-8000-000000000005', 'Qo''qon',    'shahar', 'd1000000-0000-4000-8000-000000000001', 3),
  ('d1000000-0000-4000-8000-000000000006', 'Chilonzor',  'tuman',  'd1000000-0000-4000-8000-000000000002', 1),
  ('d1000000-0000-4000-8000-000000000007', 'Yunusobod',  'tuman',  'd1000000-0000-4000-8000-000000000002', 2)
on conflict (id) do nothing;

insert into public.categories (id, name, icon, sort_order, kind) values
  ('c1000000-0000-4000-8000-000000000001', 'Elektronika', '🎧', 1, 'shop'),
  ('c1000000-0000-4000-8000-000000000002', 'Kiyim',       '👕', 2, 'shop'),
  ('c1000000-0000-4000-8000-000000000003', 'Maishiy',     '🧺', 3, 'shop'),
  ('c1000000-0000-4000-8000-000000000004', 'Meva',        '🍎', 4, 'shop'),
  ('c1000000-0000-4000-8000-000000000005', 'Sabzavot',    '🍅', 5, 'shop'),
  ('c2000000-0000-4000-8000-000000000001', 'Santexnik',   '🔧', 1, 'master'),
  ('c2000000-0000-4000-8000-000000000002', 'Elektrik',    '💡', 2, 'master'),
  ('c2000000-0000-4000-8000-000000000003', 'Ta''mir',     '🛠️', 3, 'master')
on conflict (id) do nothing;

update public.restaurants set delivery_time = '30–40 daqiqa'
where kind = 'restaurant' and delivery_time is null;

insert into public.restaurants
  (id, name, description, address, lat, lng, image_url, rating, open_time, close_time,
   kind, delivery_time, verification_status, is_active) values
  ('b1000000-0000-4000-8000-000000000001', 'TechnoMart', 'Elektronika va gadjetlar',
   'Farg''ona, Al-Farg''oniy ko''chasi 14', 40.3864, 71.7864,
   'assets/images/headphones.webp', 4.8, '09:00:00', '21:00:00',
   'shop', '40–60 daqiqa', 'approved', true),
  ('b1000000-0000-4000-8000-000000000002', 'Dehqon Bozori', 'Yangi meva va sabzavotlar',
   'Farg''ona, Mustaqillik ko''chasi 7', 40.3842, 71.7893,
   'assets/images/apple.webp', 4.7, '07:00:00', '20:00:00',
   'shop', '25–35 daqiqa', 'approved', true)
on conflict (id) do nothing;

insert into public.products
  (id, restaurant_id, category_id, name, price, description, image_url, is_available, stock, unit) values
  ('a1000000-0000-4000-8000-000000000001', 'b1000000-0000-4000-8000-000000000001', 'c1000000-0000-4000-8000-000000000001',
   'AirPods Pro', 1990000, 'Simsiz quloqchin', 'assets/images/airpods.webp', true, 15, 'dona'),
  ('a1000000-0000-4000-8000-000000000002', 'b1000000-0000-4000-8000-000000000001', 'c1000000-0000-4000-8000-000000000001',
   'Smart Watch', 1499000, 'Aqlli soat', 'assets/images/watch.webp', true, 9, 'dona'),
  ('a1000000-0000-4000-8000-000000000003', 'b1000000-0000-4000-8000-000000000001', 'c1000000-0000-4000-8000-000000000001',
   'Telefon', 5999000, '128 GB smartfon', 'assets/images/phone.webp', true, 6, 'dona'),
  ('a1000000-0000-4000-8000-000000000004', 'b1000000-0000-4000-8000-000000000001', 'c1000000-0000-4000-8000-000000000001',
   'Noutbuk', 7999000, '15.6 dyuymli noutbuk', 'assets/images/laptop.webp', true, 4, 'dona'),
  ('a1000000-0000-4000-8000-000000000005', 'b1000000-0000-4000-8000-000000000002', 'c1000000-0000-4000-8000-000000000004',
   'Olma', 12000, 'Yangi uzilgan olma', 'assets/images/apple.webp', true, 120, 'kg'),
  ('a1000000-0000-4000-8000-000000000006', 'b1000000-0000-4000-8000-000000000002', 'c1000000-0000-4000-8000-000000000005',
   'Pomidor', 14000, 'Issiqxona pomidori', 'assets/images/tomato.webp', true, 80, 'kg'),
  ('a1000000-0000-4000-8000-000000000007', 'b1000000-0000-4000-8000-000000000002', 'c1000000-0000-4000-8000-000000000004',
   'Banan', 18000, 'Pishgan banan', 'assets/images/banana.webp', true, 60, 'kg'),
  ('a1000000-0000-4000-8000-000000000008', 'b1000000-0000-4000-8000-000000000002', 'c1000000-0000-4000-8000-000000000004',
   'Uzum', 22000, 'Shirin uzum', 'assets/images/grape.webp', true, 45, 'kg')
on conflict (id) do nothing;

insert into public.masters
  (id, full_name, category_id, phone, photo_url, about, price_from, eta,
   rating, rating_count, region_id, verification_status) values
  ('e1000000-0000-4000-8000-000000000001', 'Ali Usta', 'c2000000-0000-4000-8000-000000000001',
   '+998901234501', 'assets/images/master_1.webp', 'Santexnika o''rnatish va ta''mirlash, 8 yillik tajriba.',
   80000, '20–30 daqiqa', 4.9, 2100, 'd1000000-0000-4000-8000-000000000003', 'approved'),
  ('e1000000-0000-4000-8000-000000000002', 'Rustam Usta', 'c2000000-0000-4000-8000-000000000003',
   '+998901234502', 'assets/images/master_2.webp', 'Uy ta''miri va duradgorlik ishlari.',
   100000, '30–40 daqiqa', 4.8, 856, 'd1000000-0000-4000-8000-000000000003', 'approved'),
  ('e1000000-0000-4000-8000-000000000003', 'Bekzod Usta', 'c2000000-0000-4000-8000-000000000002',
   '+998901234503', 'assets/images/master_3.webp', 'Elektr tarmoqlari, rozetka va yoritish.',
   70000, '20–35 daqiqa', 4.9, 730, 'd1000000-0000-4000-8000-000000000003', 'approved')
on conflict (id) do nothing;

insert into public.promotions (id, title, subtitle, service_code, image_url, sort_order) values
  ('f1000000-0000-4000-8000-000000000001', 'Eng mazali taomlar faqat OsonGo''da!', null,
   'food', 'assets/images/promo_pizza.webp', 1),
  ('f1000000-0000-4000-8000-000000000002', 'Ustalar xizmatlari tez va ishonchli', null,
   'master', 'assets/images/promo_master.webp', 2)
on conflict (id) do nothing;

insert into public.subscription_plans (id, title, audience, price, period_days, features) values
  ('f2000000-0000-4000-8000-000000000001', 'Restoran Start', 'restaurant', 199000, 30, 'Menyu va buyurtmalar'),
  ('f2000000-0000-4000-8000-000000000002', 'Magazin Pro', 'shop', 299000, 30, 'Ombor va savdo statistikasi'),
  ('f2000000-0000-4000-8000-000000000003', 'Usta Premium', 'master', 99000, 30, 'Qidiruvda yuqorida chiqish')
on conflict (id) do nothing;

-- ---------- Demo hisoblar (faqat lokal/demo baza uchun) ----------
-- Migratsiyalar email bo'yicha rol bermaydi. Demo hisoblar avval Auth'da
-- ro'yxatdan o'tgan bo'lsa, bu yerda ularga rol beriladi. Haqiqiy
-- (production) bazada seed.sql ni ishga tushirmang.
-- Admin tayinlash (SQL Editor'da, foydalanuvchi id si bilan):
--   update public.profiles set role = 'admin' where id = '<user uuid>';
update public.profiles
set role = 'restaurant'
where lower(email) = 'owner.foodgo@example.com' and role = 'customer';

update public.profiles
set role = 'courier'
where lower(email) = 'courier.foodgo@example.com' and role = 'customer';

-- Demo restoran egasi "Osh Markazi"ni boshqaradi (egalik owner_id bo'yicha).
update public.restaurants r
set owner_id = p.id,
    owner_email = p.email
from public.profiles p
where r.id = 'b0000000-0000-4000-8000-000000000001'
  and r.owner_id is null
  and lower(p.email) = 'owner.foodgo@example.com'
  and p.role = 'restaurant';
