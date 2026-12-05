-- ============================================================
-- OsonGo: xavfsizlik auditidan keyingi tuzatishlar
--
-- 01–05 dan keyin ishga tushadi. Qayta ishga tushirish xavfsiz.
-- 02 yoki 04 qayta ishga tushirilsa, bu fayl ham qayta ishga tushirilsin.
--
-- Funksiyalarning asosiy tuzatishlari (egalik faqat owner_id bo'yicha,
-- bloklanganlar, holat o'tishlari, rollar) ularni yaratgan 02/03/05 da.
-- Bu yerda: ma'lumotni to'g'rilash, ruxsatlar (grant), indekslar va
-- kuryer joylashuvi cheklovlari.
-- ============================================================

-- ---------- 1. owner_id ni owner_email bo'yicha to'ldirish ----------
-- Faqat hamkor roli (restaurant/shop) bor va bloklanmagan profilga.
-- Oddiy ro'yxatdan o'tgan foydalanuvchi har doim 'customer' bo'lgani uchun
-- o'chirilgan hamkor emailini qayta ro'yxatdan o'tkazgan odam do'konni
-- bu yo'l bilan ham ololmaydi.
update public.restaurants r
set owner_id = p.id
from public.profiles p
where r.owner_id is null
  and r.owner_email is not null
  and p.email is not null
  and lower(p.email) = lower(r.owner_email)
  and p.role in ('restaurant', 'shop')
  and not p.is_blocked
  and (
    select count(*) from public.profiles x
    where x.email is not null and lower(x.email) = lower(r.owner_email)
  ) = 1;

-- ---------- 2. Do'kon egasiga xabar: faqat owner_id ----------
-- 04 dagi versiya owner_email bo'yicha ham qidirardi. 04 ni o'zgartirmaslik
-- uchun funksiya shu yerda qayta yoziladi (04 qayta ishga tushsa, 06 ham).
create or replace function public.notify_order_parties()
returns trigger
language plpgsql security definer set search_path = public
as $$
declare
  v_store public.restaurants;
begin
  if tg_op = 'INSERT' and new.status = 'pending' then
    select * into v_store from public.restaurants where id = new.restaurant_id;
    if v_store.owner_id is not null then
      insert into public.notifications (title, body, user_id, data)
      values ('Yangi buyurtma',
              'Buyurtma #' || left(new.id::text, 8) || ' · ' || new.total || ' so''m',
              v_store.owner_id,
              jsonb_build_object('order_id', new.id, 'target', 'store'));
    end if;
  elsif tg_op = 'UPDATE' and new.status = 'ready_for_pickup'
        and old.status is distinct from 'ready_for_pickup' and new.courier_id is null then
    select * into v_store from public.restaurants where id = new.restaurant_id;
    insert into public.notifications (title, body, audience, data)
    values ('Yangi topshiriq',
            coalesce(v_store.name, 'Do''kon') || ': buyurtma olib ketishga tayyor',
            'courier',
            jsonb_build_object('order_id', new.id, 'target', 'courier'));
  end if;
  return null;
end;
$$;

-- ---------- 3. Bitta buyurtmaga bitta komissiya ----------
-- Avval takroriy komissiyalar (eng birinchisidan tashqari) bekor qilinadi:
-- o'chirilmaydi, status = 'cancelled' bo'ladi va izohga belgi qo'yiladi.
update public.transactions t
set status = 'cancelled',
    note = coalesce(t.note, '') || ' (takroriy komissiya, avtomatik bekor qilindi)'
where t.kind = 'commission'
  and t.order_id is not null
  and t.status <> 'cancelled'
  and exists (
    select 1 from public.transactions x
    where x.kind = 'commission'
      and x.order_id = t.order_id
      and x.status <> 'cancelled'
      and (x.created_at, x.id) < (t.created_at, t.id)
  );

create unique index if not exists transactions_order_commission_uidx
  on public.transactions (order_id)
  where kind = 'commission' and status <> 'cancelled';

-- ---------- 4. RPC ruxsatlari: anon va public chaqira olmaydi ----------
-- Supabase yangi funksiyaga anon uchun ham execute beradi, shuning uchun
-- faqat "from public" yetarli emas.
revoke all on function public.set_order_status(uuid, text) from public, anon;
revoke all on function public.claim_order(uuid) from public, anon;
revoke all on function public.confirm_delivery(uuid, text) from public, anon;
grant execute on function public.set_order_status(uuid, text) to authenticated;
grant execute on function public.claim_order(uuid) to authenticated;
grant execute on function public.confirm_delivery(uuid, text) to authenticated;

-- ---------- 5. Kuryer uchun bo'sh buyurtmalar (shaxsiy ma'lumotsiz) ----------
-- Mijoz telefoni, manzili va koordinatasi qaytarilmaydi: ular faqat kuryer
-- buyurtmani claim_order() bilan olgandan keyin orders jadvalida ko'rinadi.
drop function if exists public.available_orders();
create function public.available_orders()
returns table (
  id uuid,
  restaurant_id uuid,
  restaurant_name text,
  restaurant_address text,
  restaurant_lat double precision,
  restaurant_lng double precision,
  total int,
  delivery_fee int,
  created_at timestamptz
)
language plpgsql
stable
security definer
set search_path = public
as $$
begin
  if not public.is_courier() then
    raise exception 'Faqat kuryer uchun';
  end if;

  return query
  select o.id, o.restaurant_id, r.name::text, r.address::text, r.lat, r.lng,
         o.total, o.delivery_fee, o.created_at
  from public.orders o
  join public.restaurants r on r.id = o.restaurant_id
  where o.status = 'ready_for_pickup'
    and o.courier_id is null
  order by o.created_at;
end;
$$;

revoke all on function public.available_orders() from public, anon;
grant execute on function public.available_orders() to authenticated;

-- ---------- 6. Mehmon (anon) maxfiy ustunlarni o'qiy olmaydi ----------
-- Ustun darajasidagi ruxsat: anon jadvalni faqat ro'yxatdagi ustunlar bilan
-- o'qiydi. Diqqat: select('*') anon uchun "permission denied" beradi,
-- ilova aniq ustunlar ro'yxatiga o'tishi kerak. Keyin qo'shilgan yangi
-- ustun anon'ga avtomatik ochilmaydi: bu faylni qayta ishga tushiring.
do $$
declare
  spec record;
  v_cols text;
begin
  for spec in
    select * from (values
      ('restaurants', array['owner_id', 'owner_email', 'commission_percent']),
      ('masters',     array['user_id', 'commission_percent']),
      ('reviews',     array['customer_id'])
    ) as v(tbl, hidden)
  loop
    select string_agg(format('%I', a.attname), ', ' order by a.attnum)
      into v_cols
    from pg_attribute a
    where a.attrelid = format('public.%I', spec.tbl)::regclass
      and a.attnum > 0
      and not a.attisdropped
      and a.attname <> all (spec.hidden);

    execute format('revoke all on public.%I from anon', spec.tbl);
    execute format('grant select (%s) on public.%I to anon', v_cols, spec.tbl);
  end loop;
end;
$$;

-- ---------- 7. Indekslar ----------
create index if not exists orders_ready_for_pickup_idx
  on public.orders (created_at)
  where status = 'ready_for_pickup' and courier_id is null;
create index if not exists reviews_master_created_idx
  on public.reviews (master_id, created_at desc);
create index if not exists reviews_restaurant_idx
  on public.reviews (restaurant_id);
create index if not exists notifications_broadcast_idx
  on public.notifications (audience, created_at desc)
  where user_id is null;
create index if not exists transactions_user_idx
  on public.transactions (user_id);
create index if not exists transactions_order_idx
  on public.transactions (order_id);
create index if not exists complaints_user_idx
  on public.complaints (user_id);
create index if not exists partner_documents_user_idx
  on public.partner_documents (user_id);
create index if not exists subscriptions_user_idx
  on public.subscriptions (user_id);
create index if not exists restaurants_owner_id_idx
  on public.restaurants (owner_id);
create index if not exists masters_category_idx
  on public.masters (category_id);

-- ---------- 8. Kuryer joylashuvi ----------
-- Vaqtni mijoz emas, server qo'yadi; koordinata chegaradan chiqmaydi.
create or replace function public.touch_courier_location()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  new.updated_at := now();
  return new;
end;
$$;

drop trigger if exists courier_locations_touch on public.courier_locations;
create trigger courier_locations_touch
  before insert or update on public.courier_locations
  for each row execute function public.touch_courier_location();

alter table public.courier_locations
  drop constraint if exists courier_locations_lat_check,
  drop constraint if exists courier_locations_lng_check;
-- not valid: eski noto'g'ri qatorlar migratsiyani to'xtatmaydi,
-- yangi va o'zgartirilgan qatorlar tekshiriladi.
alter table public.courier_locations
  add constraint courier_locations_lat_check check (lat between -90 and 90) not valid,
  add constraint courier_locations_lng_check check (lng between -180 and 180) not valid;

do $$
begin
  alter table public.courier_locations validate constraint courier_locations_lat_check;
  alter table public.courier_locations validate constraint courier_locations_lng_check;
exception when check_violation then
  raise notice 'courier_locations: chegaradan tashqari eski koordinatalar bor, tekshiruv faqat yangi qatorlarga.';
end;
$$;
