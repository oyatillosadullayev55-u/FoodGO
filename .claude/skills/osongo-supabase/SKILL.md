---
name: osongo-supabase
description: OsonGo'da Supabase bazasi bilan ishlaganda ishlating — yangi jadval yoki ustun, RLS siyosati, SQL funksiya (RPC), Edge Function yoki admin panelga yangi boshqaruv moduli. Use for SQL, RLS, RPC and admin resource changes.
---

# OsonGo: Supabase va admin modullari

## Fayllar

`supabase/migrations/` — nomi bo'yicha tartib bilan ishga tushadi:

1. `…01_base_schema.sql` — asosiy jadvallar, `create_order`, qurilma
   tokenlari, rasm ombori
2. `…02_roles_and_orders.sql` — rollar, RLS, buyurtma holati funksiyalari
3. `…03_super_app.sql` — magazin, usta, servislar, admin modullari
4. `…04_notifications_push_storage.sql` — ilovalar orasidagi xabarlar, push

`supabase/seed.sql` — demo ma'lumot. `supabase/config.toml` — CLI sozlamasi.

- `…02` qayta ishga tushirilsa, **keyingilari ham** ishga tushirilishi shart
  (u RLS siyosatlarini qayta yozadi).
- Mavjud funksiyani o'zgartirsangiz, uni yaratgan migratsiyaning o'zida
  o'zgartiring: keyingi faylda `create or replace` qilinsa, oldingi fayl
  qayta ishga tushganda eski versiya qaytib qoladi.
- Magazin alohida jadval emas: `restaurants` da `kind = 'shop'`.

## Qoidalar

- Skriptlar **idempotent** bo'lsin: `create table if not exists`,
  `add column if not exists`, `drop policy if exists` + `create policy`,
  `drop trigger if exists`, `create or replace function`.
- Har bir yangi jadvalda RLS yoqilsin.
- `security definer` funksiyada `set search_path = public` bo'lsin, ichida
  chaqiruvchining huquqi tekshirilsin.
- Yangi RPC: `revoke all ... from public, anon;` keyin kerakli rolga
  `grant execute`.
- Admin huquqi `public.is_admin()` bilan tekshiriladi.
- Foydalanuvchiga ko'rinadigan `raise exception` xabari o'zbek tilida
  (ilova `P0001` kodli xabarni o'zini ko'rsatadi).
- Hamkor o'z tasdiq holati, komissiyasi va reytingini o'zgartira olmasin.
- `service_role` kaliti ilovaga, repoga yoki javobga yozilmaydi.

## Yangi jadval

1. Mos migratsiyaga (yangi modul bo'lsa yangi `…05_*.sql`) `create table if not exists`.
2. `enable row level security`.
3. Admin uchun siyosat (yoki `…03` dagi admin siyosati `do $$` blokidagi
   massivga qo'shing).
4. Boshqa rollar uchun kerakli minimal siyosatlarni yozing.
5. `tool/sql_test/run.mjs` ga ruxsat testi: egasi ko'radi, begona ko'rmaydi
   yoki o'zgartira olmaydi.

## Admin moduli

Oddiy CRUD uchun yangi sahifa yozmang:

1. `packages/osongo_core/lib/features/admin/resources.dart` ga `AdminResource` va `ResourceField`
   lar qo'shing (turlar: `resource/admin_resource.dart` dagi `FieldType`).
2. `packages/osongo_core/lib/features/admin/admin_home_page.dart` da `AdminSection` enumiga qiymat
   qo'shing.
3. `_page()` switch'ida `ResourcePage(resource: ...)` qaytaring.

## Edge Function

- `supabase/functions/admin-create-user` — hisob yaratish va o'chirish.
- `supabase/functions/send-push` — `notifications` ga yozilgan xabarni
  FCM orqali yuboradi; `notifications_push` trigger chaqiradi.

Bu muhitda Deno yo'q: Edge Function'lar lokal sinalmaydi, buni ayting.

## Ehtiyot bo'ling

Haqiqiy bazada SQL ishga tushirish va `supabase functions deploy` faqat
foydalanuvchi aniq so'raganda. Oldin zaxira nusxa kerakligini eslating.
SQL o'zgargach, `osongo-check` dagi SQL testlarini bajaring.
