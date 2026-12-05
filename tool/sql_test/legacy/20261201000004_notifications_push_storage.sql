-- ============================================================
-- OsonGo: ilovalar orasidagi xabarlar, push va ombor siyosatlari
--
-- Har bir ilova kerakli xabarni oladi:
--   mijoz   — buyurtma holati o'zgarganda;
--   do'kon  — yangi buyurtma tushganda;
--   kuryer  — buyurtma kuryerga tayyor bo'lganda (barcha kuryerlarga);
--   usta    — yangi xizmat so'rovi (super_app migratsiyasida).
-- Xabar notifications jadvaliga yoziladi (ilova ichida ko'rinadi) va
-- sozlangan bo'lsa send-push Edge Function orqali telefonga yuboriladi.
-- ============================================================

-- ---------- Do'kon egasi va kuryerlarga ----------
create or replace function public.notify_order_parties()
returns trigger
language plpgsql security definer set search_path = public
as $$
declare
  v_store public.restaurants;
  v_owner uuid;
begin
  if tg_op = 'INSERT' and new.status = 'pending' then
    select * into v_store from public.restaurants where id = new.restaurant_id;
    v_owner := coalesce(
      v_store.owner_id,
      (select p.id from public.profiles p
       where v_store.owner_email is not null
         and lower(p.email) = lower(v_store.owner_email)
       limit 1));
    if v_owner is not null then
      insert into public.notifications (title, body, user_id, data)
      values ('Yangi buyurtma',
              'Buyurtma #' || left(new.id::text, 8) || ' · ' || new.total || ' so''m',
              v_owner,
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

drop trigger if exists orders_notify_parties on public.orders;
create trigger orders_notify_parties
  after insert or update of status on public.orders
  for each row execute function public.notify_order_parties();

-- ============================================================
-- Push: yangi xabar send-push Edge Function'ga yuboriladi.
--
-- Yoqish (bir marta, Supabase SQL Editor'da):
--   select vault.create_secret('https://<project-ref>.supabase.co', 'project_url');
--   select vault.create_secret('<service_role kaliti>', 'service_role_key');
-- va Edge Function'ni joylang: supabase functions deploy send-push
-- Sozlanmagan bo'lsa xabar faqat ilova ichida ko'rinadi, xato bermaydi.
-- ============================================================
do $$
begin
  create extension if not exists pg_net;
exception when others then
  raise notice 'pg_net yoqilmadi: push yuborilmaydi (%).', sqlerrm;
end;
$$;

create or replace function public.notifications_push()
returns trigger
language plpgsql security definer set search_path = public
as $$
declare
  v_url text;
  v_key text;
begin
  if to_regproc('net.http_post') is null then
    return null;
  end if;
  select decrypted_secret into v_url from vault.decrypted_secrets where name = 'project_url';
  select decrypted_secret into v_key from vault.decrypted_secrets where name = 'service_role_key';
  if v_url is null or v_key is null then
    return null;
  end if;
  perform net.http_post(
    url := rtrim(v_url, '/') || '/functions/v1/send-push',
    headers := jsonb_build_object(
      'Content-Type', 'application/json',
      'Authorization', 'Bearer ' || v_key),
    body := jsonb_build_object('record', to_jsonb(new)));
  return null;
exception when others then
  -- Push muammosi xabarning o'zini yozishga to'sqinlik qilmasin.
  raise warning 'Push yuborilmadi: %', sqlerrm;
  return null;
end;
$$;

drop trigger if exists notifications_push on public.notifications;
create trigger notifications_push
  after insert on public.notifications
  for each row execute function public.notifications_push();

-- ============================================================
-- Mahsulot rasmlari ombori (bucket asosiy migratsiyada yaratilgan).
-- Yo'l: <restaurant_id>/<fayl>; yuklash faqat do'kon egasi yoki admin.
-- ============================================================
drop policy if exists product_images_read on storage.objects;
create policy product_images_read on storage.objects for select
  using (bucket_id = 'product-images');

drop policy if exists product_images_write on storage.objects;
create policy product_images_write on storage.objects for insert to authenticated
  with check (
    bucket_id = 'product-images'
    and (
      public.is_admin()
      or public.owns_restaurant(nullif((storage.foldername(name))[1], '')::uuid)
    )
  );

drop policy if exists product_images_delete on storage.objects;
create policy product_images_delete on storage.objects for delete to authenticated
  using (
    bucket_id = 'product-images'
    and (
      public.is_admin()
      or public.owns_restaurant(nullif((storage.foldername(name))[1], '')::uuid)
    )
  );

-- ============================================================
-- Jonli yangilanish: xizmat so'rovlari va xabarlar
-- ============================================================
do $$
declare
  t text;
begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime') then
    foreach t in array array['service_requests', 'notifications'] loop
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
