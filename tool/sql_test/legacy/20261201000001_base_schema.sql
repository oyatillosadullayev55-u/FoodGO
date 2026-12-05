-- ============================================================
-- OsonGo: asosiy sxema
--
-- Foydalanuvchilar, kategoriyalar, do'konlar, mahsulotlar, buyurtmalar,
-- buyurtma yaratish (create_order), qurilma tokenlari va rasm ombori.
--
-- Bo'sh loyihada ham, avval qo'lda sozlangan loyihada ham xavfsiz:
-- jadval bo'lsa qayta yaratilmaydi, yetishmagan ustunlar qo'shiladi.
-- Ruxsat qoidalari (RLS) keyingi migratsiyada yoziladi.
-- ============================================================

-- ---------- Foydalanuvchi profili ----------
create table if not exists public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  role text not null default 'customer',
  full_name text,
  phone text,
  email text,
  created_at timestamptz not null default now()
);
alter table public.profiles
  add column if not exists email text,
  add column if not exists created_at timestamptz not null default now();

-- ---------- Kategoriyalar ----------
create table if not exists public.categories (
  id uuid primary key default gen_random_uuid(),
  name text not null check (length(trim(name)) > 0),
  icon text,
  sort_order int not null default 0
);

-- ---------- Do'konlar (restoran va magazin) ----------
create table if not exists public.restaurants (
  id uuid primary key default gen_random_uuid(),
  name text not null check (length(trim(name)) > 0),
  description text,
  address text,
  lat double precision,
  lng double precision,
  image_url text,
  rating numeric(2, 1) not null default 0,
  open_time time,
  close_time time,
  created_at timestamptz not null default now()
);
alter table public.restaurants
  add column if not exists created_at timestamptz not null default now();

-- ---------- Mahsulotlar ----------
create table if not exists public.products (
  id uuid primary key default gen_random_uuid(),
  restaurant_id uuid not null references public.restaurants (id) on delete cascade,
  category_id uuid references public.categories (id) on delete set null,
  name text not null check (length(trim(name)) > 0),
  price int not null check (price > 0),
  description text,
  image_url text,
  is_available boolean not null default true,
  created_at timestamptz not null default now()
);
alter table public.products
  add column if not exists created_at timestamptz not null default now();
create index if not exists products_restaurant_idx on public.products (restaurant_id);
create index if not exists products_category_idx on public.products (category_id);

-- ---------- Buyurtmalar ----------
create table if not exists public.orders (
  id uuid primary key default gen_random_uuid(),
  customer_id uuid not null references auth.users (id) on delete cascade,
  restaurant_id uuid not null references public.restaurants (id) on delete restrict,
  status text not null default 'pending',
  address_text text not null,
  lat double precision,
  lng double precision,
  phone text not null,
  note text,
  subtotal int not null check (subtotal >= 0),
  delivery_fee int not null default 0 check (delivery_fee >= 0),
  total int not null check (total >= 0),
  payment_method text not null default 'cash',
  idempotency_key text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
alter table public.orders
  add column if not exists lat double precision,
  add column if not exists lng double precision,
  add column if not exists note text,
  add column if not exists payment_method text not null default 'cash',
  add column if not exists idempotency_key text,
  add column if not exists updated_at timestamptz not null default now();

alter table public.orders drop constraint if exists orders_status_check;
alter table public.orders
  add constraint orders_status_check check (status in (
    'pending', 'accepted', 'preparing', 'ready_for_pickup', 'courier_assigned',
    'picked_up', 'on_the_way', 'delivered', 'cancelled', 'rejected'));
alter table public.orders drop constraint if exists orders_payment_method_check;
alter table public.orders
  add constraint orders_payment_method_check check (payment_method in ('cash'));

create index if not exists orders_customer_idx on public.orders (customer_id, created_at desc);
-- Bitta tugma ikki marta bosilsa, ikkinchi buyurtma yaratilmaydi.
create unique index if not exists orders_idempotency_idx
  on public.orders (customer_id, idempotency_key) where idempotency_key is not null;

create or replace function public.touch_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at := now();
  return new;
end;
$$;

drop trigger if exists orders_touch on public.orders;
create trigger orders_touch
  before update on public.orders
  for each row execute function public.touch_updated_at();

-- ---------- Buyurtma tarkibi ----------
-- Nom va narx buyurtma paytidagi holatda saqlanadi: keyin menyu o'zgarsa
-- ham buyurtma tarixi o'zgarmaydi.
create table if not exists public.order_items (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references public.orders (id) on delete cascade,
  product_id uuid references public.products (id) on delete set null,
  name_snapshot text not null,
  price_snapshot int not null check (price_snapshot >= 0),
  quantity int not null check (quantity between 1 and 50)
);
create index if not exists order_items_order_idx on public.order_items (order_id);

-- ============================================================
-- Buyurtma yaratish
-- Narx, yetkazish haqi va jami summa faqat serverda hisoblanadi; ilova
-- faqat mahsulot id va miqdorini yuboradi.
-- Ilovadagi kDeliveryFee va kMaxItemQuantity shu qiymatlar bilan bir xil.
-- ============================================================
drop function if exists public.create_order(
  uuid, jsonb, text, double precision, double precision, text, text, text, text);

create function public.create_order(
  p_restaurant_id uuid,
  p_items jsonb,
  p_address_text text,
  p_lat double precision,
  p_lng double precision,
  p_phone text,
  p_note text,
  p_payment_method text,
  p_idempotency_key text
)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  c_delivery_fee constant int := 10000;
  c_max_quantity constant int := 50;
  v_uid uuid := auth.uid();
  v_order_id uuid;
  v_item jsonb;
  v_qty int;
  v_product public.products;
  v_subtotal int := 0;
  v_lines jsonb := '[]'::jsonb;
begin
  if v_uid is null then
    raise exception 'Buyurtma berish uchun tizimga kiring';
  end if;

  -- Takroriy so'rov: avval yaratilgan buyurtma qaytariladi.
  if p_idempotency_key is not null then
    select id into v_order_id from public.orders
    where customer_id = v_uid and idempotency_key = p_idempotency_key;
    if found then
      return v_order_id;
    end if;
  end if;

  if coalesce(p_payment_method, 'cash') <> 'cash' then
    raise exception 'Hozircha faqat naqd to''lov mavjud';
  end if;
  if length(trim(coalesce(p_address_text, ''))) < 5 then
    raise exception 'Manzilni to''liq kiriting';
  end if;
  if length(regexp_replace(coalesce(p_phone, ''), '\D', '', 'g')) < 9 then
    raise exception 'Telefon raqami noto''g''ri';
  end if;
  if (p_lat is null) <> (p_lng is null)
     or (p_lat is not null and (p_lat not between -90 and 90 or p_lng not between -180 and 180)) then
    raise exception 'Joylashuv noto''g''ri';
  end if;
  if p_items is null or jsonb_typeof(p_items) <> 'array' or jsonb_array_length(p_items) = 0 then
    raise exception 'Savat bo''sh';
  end if;
  if jsonb_array_length(p_items) > 100 then
    raise exception 'Buyurtmada mahsulot juda ko''p';
  end if;

  for v_item in select * from jsonb_array_elements(p_items) loop
    v_qty := (v_item ->> 'quantity')::int;
    if v_qty is null or v_qty < 1 or v_qty > c_max_quantity then
      raise exception 'Miqdor 1 dan % gacha bo''lishi kerak', c_max_quantity;
    end if;

    select * into v_product from public.products
    where id = (v_item ->> 'product_id')::uuid and restaurant_id = p_restaurant_id;
    if not found then
      raise exception 'Mahsulot bu do''konda topilmadi';
    end if;
    if not v_product.is_available then
      raise exception '"%" hozir sotuvda yo''q', v_product.name;
    end if;

    v_subtotal := v_subtotal + v_product.price * v_qty;
    v_lines := v_lines || jsonb_build_object(
      'product_id', v_product.id, 'name', v_product.name,
      'price', v_product.price, 'quantity', v_qty);
  end loop;

  -- Do'kon tasdiqlangan va ochiqligi, mijoz bloklanmaganligi
  -- orders jadvalidagi triggerlarda tekshiriladi.
  insert into public.orders (
    customer_id, restaurant_id, status, address_text, lat, lng, phone, note,
    subtotal, delivery_fee, total, payment_method, idempotency_key)
  values (
    v_uid, p_restaurant_id, 'pending', trim(p_address_text), p_lat, p_lng,
    trim(p_phone), nullif(trim(coalesce(p_note, '')), ''),
    v_subtotal, c_delivery_fee, v_subtotal + c_delivery_fee, 'cash', p_idempotency_key)
  returning id into v_order_id;

  -- Ombor qoldig'i order_items triggerida kamayadi.
  insert into public.order_items (order_id, product_id, name_snapshot, price_snapshot, quantity)
  select v_order_id, (l ->> 'product_id')::uuid, l ->> 'name',
         (l ->> 'price')::int, (l ->> 'quantity')::int
  from jsonb_array_elements(v_lines) l;

  return v_order_id;
end;
$$;

revoke all on function public.create_order(
  uuid, jsonb, text, double precision, double precision, text, text, text, text) from public, anon;
grant execute on function public.create_order(
  uuid, jsonb, text, double precision, double precision, text, text, text, text) to authenticated;

-- ============================================================
-- Push xabarnomalar uchun qurilma tokenlari
-- ============================================================
create table if not exists public.device_tokens (
  token text primary key,
  user_id uuid not null references auth.users (id) on delete cascade,
  platform text,
  updated_at timestamptz not null default now()
);
create index if not exists device_tokens_user_idx on public.device_tokens (user_id);
alter table public.device_tokens enable row level security;
-- Jadvalga to'g'ridan-to'g'ri kirish yo'q: faqat quyidagi funksiyalar orqali.

create or replace function public.register_device_token(p_token text, p_platform text default null)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  if auth.uid() is null then
    raise exception 'Tizimga kirilmagan';
  end if;
  if length(coalesce(p_token, '')) not between 10 and 4096 then
    raise exception 'Token noto''g''ri';
  end if;
  -- Qurilma boshqa hisobga o'tsa, token yangi egasiga o'tadi.
  insert into public.device_tokens (token, user_id, platform)
  values (p_token, auth.uid(), left(p_platform, 20))
  on conflict (token) do update
    set user_id = excluded.user_id, platform = excluded.platform, updated_at = now();
end;
$$;

create or replace function public.unregister_device_token(p_token text)
returns void
language sql
security definer
set search_path = public
as $$
  delete from public.device_tokens where token = p_token and user_id = auth.uid();
$$;

revoke all on function public.register_device_token(text, text) from public, anon;
revoke all on function public.unregister_device_token(text) from public, anon;
grant execute on function public.register_device_token(text, text) to authenticated;
grant execute on function public.unregister_device_token(text) to authenticated;

-- ============================================================
-- Mahsulot rasmlari: hamma ko'radi, faqat do'kon egasi yoki admin yuklaydi.
-- Yo'l: <restaurant_id>/<fayl>. Egalik tekshiruvi keyingi migratsiyadagi
-- owns_restaurant() bilan qilinadi, shuning uchun siyosatlar o'sha yerda.
-- ============================================================
insert into storage.buckets (id, name, public)
values ('product-images', 'product-images', true)
on conflict (id) do update set public = true;

-- ============================================================
-- Jonli yangilanish (ilovadagi .stream() uchun)
-- ============================================================
do $$
declare
  t text;
begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime') then
    foreach t in array array['orders'] loop
      if not exists (
        select 1 from pg_publication_tables
        where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = t
      ) then
        execute format('alter publication supabase_realtime add table public.%I', t);
      end if;
    end loop;
  end if;
end;
$$;
