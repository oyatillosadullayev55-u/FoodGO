-- ============================================================
-- FoodGo: rollar, xavfsizlik (RLS) va kuryer logikasi
-- supabase/migrations tartibida ishga tushadi (README ga qarang).
--
-- Skript idempotent: bir necha marta ishga tushirish xavfsiz.
-- Diqqat: public jadvallaridagi eski RLS siyosatlari o'chirilib,
-- ularning o'rniga quyidagi aniq rollar uchun qayta yoziladi.
-- ============================================================

-- ---------- 1. Ustunlar ----------
alter table public.profiles
  add column if not exists email text,
  -- 03-migratsiyada ham qo'shiladi; bu yerda kerak, chunki quyidagi
  -- is_admin()/is_courier()/owns_restaurant() bloklanganlarni hisobga oladi.
  add column if not exists is_blocked boolean not null default false;

alter table public.restaurants
  add column if not exists owner_id uuid references auth.users (id) on delete set null,
  add column if not exists owner_email text,
  add column if not exists is_active boolean not null default true,
  add column if not exists lat double precision,
  add column if not exists lng double precision;

alter table public.orders
  add column if not exists courier_id uuid references auth.users (id) on delete set null;

create index if not exists restaurants_owner_email_idx
  on public.restaurants (lower(owner_email));
create index if not exists orders_courier_idx
  on public.orders (courier_id);
create index if not exists orders_restaurant_idx
  on public.orders (restaurant_id);

-- ---------- 2. Mavjud foydalanuvchilar emailini to'ldirish ----------
update public.profiles p
set email = u.email
from auth.users u
where u.id = p.id
  and (p.email is null or p.email <> u.email);

-- Profili yo'q foydalanuvchilar har doim 'customer' bo'lib yaratiladi.
-- Admin va hamkor rollari faqat admin tomonidan beriladi (admin-create-user
-- yoki SQL Editor). Email ro'yxati bo'yicha rol berilmaydi.
insert into public.profiles (id, role, full_name, email)
select
  u.id,
  'customer',
  coalesce(u.raw_user_meta_data ->> 'full_name', 'Foydalanuvchi'),
  u.email
from auth.users u
on conflict (id) do update
  set email = excluded.email;

-- ---------- 3. Yangi ro'yxatdan o'tganda profil yaratish ----------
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

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- ---------- 4. Yordamchi funksiyalar ----------
create or replace function public.current_user_role()
returns text
language sql
stable
security definer
set search_path = public
as $$
  select coalesce(
    (select p.role from public.profiles p where p.id = auth.uid()),
    'customer'
  );
$$;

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

-- ---------- 5. Eski RLS siyosatlarini tozalash ----------
do $$
declare
  p record;
begin
  for p in
    select schemaname, tablename, policyname
    from pg_policies
    where schemaname = 'public'
      and tablename in (
        'profiles', 'restaurants', 'products', 'categories',
        'orders', 'order_items'
      )
  loop
    execute format('drop policy if exists %I on %I.%I', p.policyname, p.schemaname, p.tablename);
  end loop;
end;
$$;

alter table public.profiles    enable row level security;
alter table public.restaurants enable row level security;
alter table public.products    enable row level security;
alter table public.categories  enable row level security;
alter table public.orders      enable row level security;
alter table public.order_items enable row level security;

-- ---------- 6. Siyosatlar: profiles ----------
create policy profiles_select on public.profiles
  for select using (id = auth.uid() or public.is_admin());

create policy profiles_insert_self on public.profiles
  for insert with check (id = auth.uid() and role = 'customer');

create policy profiles_update_admin on public.profiles
  for update using (public.is_admin()) with check (public.is_admin());

-- ---------- 7. Siyosatlar: restaurants ----------
create policy restaurants_read on public.restaurants
  for select using (
    is_active
    or public.is_admin()
    or owner_id = auth.uid()
  );

create policy restaurants_admin_write on public.restaurants
  for all using (public.is_admin()) with check (public.is_admin());

create policy restaurants_owner_update on public.restaurants
  for update
  using (public.owns_restaurant(id))
  with check (public.owns_restaurant(id));

-- ---------- 8. Siyosatlar: categories va products ----------
create policy categories_read on public.categories
  for select using (true);

create policy categories_admin_write on public.categories
  for all using (public.is_admin()) with check (public.is_admin());

create policy products_read on public.products
  for select using (
    exists (
      select 1 from public.restaurants r
      where r.id = products.restaurant_id
        and (
          r.is_active
          or public.is_admin()
          or public.owns_restaurant(r.id)
        )
    )
  );

create policy products_write on public.products
  for all
  using (public.is_admin() or public.owns_restaurant(restaurant_id))
  with check (public.is_admin() or public.owns_restaurant(restaurant_id));

-- ---------- 9. Siyosatlar: orders va order_items ----------
-- Mijoz o'z buyurtmasini, restoran o'z buyurtmalarini,
-- kuryer faqat o'ziga biriktirilgan buyurtmani ko'radi. Bo'sh (tayyor,
-- kuryersiz) buyurtmalar ro'yxati faqat public.available_orders() orqali
-- (mijoz telefoni, manzili va koordinatasisiz) beriladi.
create policy orders_read on public.orders
  for select using (
    customer_id = auth.uid()
    or public.is_admin()
    or public.owns_restaurant(restaurant_id)
    or courier_id = auth.uid()
  );

create policy orders_admin_delete on public.orders
  for delete using (public.is_admin());

create policy order_items_read on public.order_items
  for select using (
    exists (
      select 1 from public.orders o
      where o.id = order_items.order_id
        and (
          o.customer_id = auth.uid()
          or public.is_admin()
          or public.owns_restaurant(o.restaurant_id)
          or o.courier_id = auth.uid()
        )
    )
  );

-- ---------- 10. RPC: buyurtma holatini xavfsiz o'zgartirish ----------
drop function if exists public.set_order_status(uuid, text);

create function public.set_order_status(p_order_id uuid, p_new_status text)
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

revoke all on function public.set_order_status(uuid, text) from public, anon;
grant execute on function public.set_order_status(uuid, text) to authenticated;

-- ---------- 11. RPC: kuryer buyurtmani qabul qilishi ----------
create or replace function public.claim_order(p_order_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  o public.orders;
begin
  if not public.is_courier() then
    raise exception 'Faqat kuryer buyurtma qabul qila oladi';
  end if;

  select * into o from public.orders where id = p_order_id for update;
  if not found then
    raise exception 'Buyurtma topilmadi';
  end if;

  if o.status <> 'ready_for_pickup' then
    raise exception 'Buyurtma hali tayyor emas';
  end if;

  if o.courier_id is not null then
    raise exception 'Buyurtma allaqachon boshqa kuryerga biriktirilgan';
  end if;

  update public.orders
  set courier_id = auth.uid(),
      status = 'courier_assigned'
  where id = p_order_id;
end;
$$;

revoke all on function public.claim_order(uuid) from public, anon;
grant execute on function public.claim_order(uuid) to authenticated;

-- ---------- 12. Demo hisoblar ----------
-- Demo rollar va demo do'kon egasi endi faqat supabase/seed.sql da
-- (migratsiyada email bo'yicha rol berilmaydi). Admin tayinlash:
--   update public.profiles set role = 'admin' where id = '<user uuid>';
