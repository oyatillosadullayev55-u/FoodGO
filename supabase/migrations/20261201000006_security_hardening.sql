-- ============================================================
-- OsonGo: xavfsizlik auditidan keyingi tuzatishlar
--
-- 01–05 dan keyin ishga tushadi. Qayta ishga tushirish xavfsiz.
-- 02, 03, 04 yoki 05 qayta ishga tushirilsa, bu fayl ham qayta ishga
-- tushirilsin.
--
-- Bu fayl O'ZI YETARLI: 01–05 ning eski (tuzatilmagan) versiyalari
-- allaqachon ishlagan bazada (production) `supabase db push` faqat shu
-- faylni ishga tushiradi. Shuning uchun 02/03 dagi tuzatilgan funksiya va
-- siyosatlar bu yerda ham aynan shu ko'rinishda qayta e'lon qilinadi
-- (0-bo'lim). 02/03 ni o'zgartirsangiz, bu yerni ham bir xil qiling.
-- ============================================================

-- ---------- 0. Tuzatilgan funksiya va siyosatlar (02/03 bilan bir xil) ----------
alter table public.profiles
  add column if not exists is_blocked boolean not null default false;

-- 0.1. Ro'yxatdan o'tgan har kim mijoz (02). Email bo'yicha rol berilmaydi.
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  -- Ro'yxatdan o'tgan har kim mijoz. Email bo'yicha rol berilmaydi:
  -- aks holda o'chirilgan hamkor emailini qayta ro'yxatdan o'tkazgan
  -- odam uning huquqlarini olib qo'yardi.
  insert into public.profiles (id, role, full_name, phone, email)
  values (
    new.id,
    'customer',
    coalesce(new.raw_user_meta_data ->> 'full_name', 'Foydalanuvchi'),
    new.raw_user_meta_data ->> 'phone',
    new.email
  )
  on conflict (id) do update
    set email = excluded.email,
        full_name = coalesce(public.profiles.full_name, excluded.full_name),
        phone = coalesce(public.profiles.phone, excluded.phone);

  return new;
end;
$$;

-- 0.2. Rol tekshiruvlari bloklanganlarni hisobga oladi (02).
create or replace function public.is_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.profiles p
    where p.id = auth.uid() and p.role = 'admin' and not p.is_blocked
  );
$$;

create or replace function public.is_courier()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.profiles p
    where p.id = auth.uid() and p.role = 'courier' and not p.is_blocked
  );
$$;

-- Egalik faqat owner_id bo'yicha. Email (owner_email) faqat ma'lumot uchun:
-- u bo'yicha huquq berilmaydi.
create or replace function public.owns_restaurant(p_restaurant_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.restaurants r
    where r.id = p_restaurant_id
      and r.owner_id = auth.uid()
  )
  and not exists (
    select 1 from public.profiles p
    where p.id = auth.uid() and p.is_blocked
  );
$$;

-- 0.3. Usta egaligi (03).
create or replace function public.is_my_master(p_master_id uuid)
returns boolean
language sql stable security definer set search_path = public
as $$
  select exists (
    select 1 from public.masters m
    where m.id = p_master_id and m.user_id = auth.uid()
  )
  and not exists (
    select 1 from public.profiles p
    where p.id = auth.uid() and p.is_blocked
  );
$$;

-- 0.4. Buyurtma holati: yakunlangan qayta ochilmaydi, do'kon/kuryer o'tish
-- xaritasi (02).
create or replace function public.set_order_status(p_order_id uuid, p_new_status text)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  o public.orders;
  v_owner boolean;
  v_courier boolean;
  v_customer boolean;
begin
  select * into o from public.orders where id = p_order_id for update;
  if not found then
    raise exception 'Buyurtma topilmadi';
  end if;

  -- Yakunlangan buyurtma hech kim (admin ham) tomonidan qayta ochilmaydi:
  -- aks holda komissiya va ombor qoldig'i ikki marta hisoblanadi.
  if o.status in ('delivered', 'cancelled', 'rejected') then
    raise exception 'Yakunlangan buyurtmani o''zgartirib bo''lmaydi';
  end if;
  if p_new_status is not distinct from o.status then
    raise exception 'Buyurtma allaqachon shu holatda';
  end if;

  v_owner := public.owns_restaurant(o.restaurant_id);
  v_courier := o.courier_id = auth.uid() and public.is_courier();
  v_customer := o.customer_id = auth.uid();

  if public.is_admin() then
    null;
  elsif v_owner then
    -- Do'kon faqat oldinga yuradi; kuryer olgach buyurtma do'kondan chiqadi.
    if not (
      (o.status = 'pending' and p_new_status in ('accepted', 'rejected'))
      or (o.status = 'accepted' and p_new_status in ('preparing', 'cancelled'))
      or (o.status = 'preparing' and p_new_status = 'ready_for_pickup')
      or (o.status = 'ready_for_pickup' and o.courier_id is null and p_new_status = 'cancelled')
    ) then
      raise exception 'Do''kon buyurtmani bu holatga o''tkaza olmaydi';
    end if;
  elsif v_courier then
    if o.status not in ('courier_assigned', 'picked_up', 'on_the_way') then
      raise exception 'Bu buyurtma hali kuryerga biriktirilmagan';
    end if;
    if not (
      (o.status = 'courier_assigned' and p_new_status = 'picked_up')
      or (o.status = 'picked_up' and p_new_status in ('on_the_way', 'delivered'))
      or (o.status = 'on_the_way' and p_new_status = 'delivered')
    ) then
      raise exception 'Kuryer bu holatga o''tkaza olmaydi';
    end if;
    -- PIN kodli buyurtma faqat confirm_delivery() bilan yopiladi (05-migratsiya).
    if p_new_status = 'delivered'
       and to_regclass('public.order_delivery_codes') is not null then
      if exists (
        select 1 from public.order_delivery_codes where order_id = o.id
      ) then
        raise exception 'Topshirish uchun mijozning PIN kodini kiriting';
      end if;
    end if;
  elsif v_customer then
    if p_new_status <> 'cancelled' then
      raise exception 'Mijoz faqat bekor qila oladi';
    end if;
    if o.status not in ('pending', 'accepted') then
      raise exception 'Bu bosqichda bekor qilib bo''lmaydi';
    end if;
  else
    raise exception 'Ruxsat yo''q';
  end if;

  update public.orders
  set status = p_new_status
  where id = p_order_id;
end;
$$;

-- 0.5. Komissiya: bitta buyurtmaga bitta (03; noyob indeks 3-bo'limda).
create or replace function public.on_order_status()
returns trigger
language plpgsql security definer set search_path = public
as $$
declare
  v_percent numeric;
  v_kind text;
  v_owner uuid;
  v_label text;
begin
  if new.status is not distinct from old.status then
    return new;
  end if;

  if new.status in ('cancelled', 'rejected') and old.status not in ('cancelled', 'rejected') then
    update public.products p
    set stock = p.stock + i.quantity
    from (
      select product_id, sum(quantity)::int as quantity
      from public.order_items where order_id = new.id group by product_id
    ) i
    where p.id = i.product_id and p.stock is not null;
  end if;

  if new.status = 'delivered' then
    select r.kind, r.commission_percent, r.owner_id
      into v_kind, v_percent, v_owner
    from public.restaurants r where r.id = new.restaurant_id;

    if v_percent is null then
      select percent into v_percent from public.commission_rules
      where service_code = case when v_kind = 'shop' then 'shop' else 'food' end;
    end if;

    new.commission_amount := round(coalesce(new.subtotal, 0) * coalesce(v_percent, 0) / 100);
    if new.commission_amount > 0 then
      -- Bitta buyurtmaga bitta komissiya: 06-migratsiyadagi
      -- transactions_order_commission_uidx noyob indeksi bilan.
      insert into public.transactions (kind, amount, user_id, order_id, note)
      values ('commission', new.commission_amount, v_owner, new.id, 'Buyurtma komissiyasi')
      on conflict do nothing;
    end if;
  end if;

  v_label := case new.status
    when 'accepted' then 'Buyurtmangiz qabul qilindi'
    when 'preparing' then 'Buyurtmangiz tayyorlanmoqda'
    when 'ready_for_pickup' then 'Buyurtmangiz tayyor'
    when 'courier_assigned' then 'Kuryer tayinlandi'
    when 'on_the_way' then 'Buyurtmangiz yo''lda'
    when 'delivered' then 'Buyurtmangiz yetkazildi'
    when 'rejected' then 'Buyurtmangiz rad etildi'
    when 'cancelled' then 'Buyurtmangiz bekor qilindi'
  end;
  if v_label is not null and new.customer_id is not null then
    insert into public.notifications (title, body, user_id, data)
    values (v_label, 'Buyurtma #' || left(new.id::text, 8), new.customer_id,
            jsonb_build_object('order_id', new.id, 'target', 'order'));
  end if;
  return new;
end;
$$;

-- 0.6. Siyosatlar: egalik faqat owner_id / user_id bilan (02/03).
-- Kuryer faqat o'ziga biriktirilgan buyurtmani ko'radi; bo'sh buyurtmalar
-- faqat public.available_orders() orqali (5-bo'lim).
drop policy if exists orders_read on public.orders;
create policy orders_read on public.orders
  for select using (
    customer_id = auth.uid()
    or public.is_admin()
    or public.owns_restaurant(restaurant_id)
    or courier_id = auth.uid()
  );

drop policy if exists restaurants_read on public.restaurants;
create policy restaurants_read on public.restaurants for select
  using (
    (is_active and verification_status = 'approved')
    or public.is_admin()
    or owner_id = auth.uid()
  );

drop policy if exists restaurants_owner_update on public.restaurants;
create policy restaurants_owner_update on public.restaurants for update
  using (public.owns_restaurant(id))
  with check (public.owns_restaurant(id));

drop policy if exists masters_owner_update on public.masters;
create policy masters_owner_update on public.masters for update
  using (public.is_my_master(id)) with check (public.is_my_master(id));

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

-- Bog'lanmay qolgan do'konlar (owner_email bor, owner_id yo'q): deployer
-- ularni ko'rib chiqib, owner_id ni qo'lda qo'yishi kerak.
do $$
declare
  v_n int;
  v_ids text;
begin
  select count(*), string_agg(r.id::text, ', ' order by r.id)
    into v_n, v_ids
  from public.restaurants r
  where r.owner_email is not null and r.owner_id is null;
  if v_n > 0 then
    raise notice 'owner_id siz do''konlar (owner_email bor): % ta: %', v_n, v_ids;
  else
    raise notice 'owner_id siz do''konlar (owner_email bor): 0 ta';
  end if;
end;
$$;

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
