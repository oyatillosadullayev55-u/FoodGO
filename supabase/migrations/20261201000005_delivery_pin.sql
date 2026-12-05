-- Buyurtmani PIN kod bilan topshirish.
--
-- Har buyurtmaga 4 xonali kod beriladi. Kodni faqat mijoz (va admin) ko'radi.
-- Kuryer "Yetkazildi" holatiga faqat mijoz aytgan kodni kiritib o'tkaza oladi:
-- confirm_delivery(). Kodsiz eski buyurtmalar avvalgidek yopiladi.
-- set_order_status() dagi tekshiruv 02-migratsiyada (funksiya o'sha yerda yaratilgan).

create table if not exists public.order_delivery_codes (
  order_id uuid primary key references public.orders (id) on delete cascade,
  code text not null check (code ~ '^[0-9]{4}$'),
  attempts int not null default 0,
  created_at timestamptz not null default now()
);

alter table public.order_delivery_codes enable row level security;

drop policy if exists delivery_codes_read on public.order_delivery_codes;
create policy delivery_codes_read on public.order_delivery_codes
  for select using (
    public.is_admin()
    or exists (
      select 1 from public.orders o
      where o.id = order_delivery_codes.order_id
        and o.customer_id = auth.uid()
    )
  );

-- Kod faqat trigger va funksiyalar orqali yoziladi.
revoke insert, update, delete on public.order_delivery_codes from anon, authenticated;
grant select on public.order_delivery_codes to authenticated;

create or replace function public.create_delivery_code()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.order_delivery_codes (order_id, code)
  values (new.id, lpad((floor(random() * 10000))::int::text, 4, '0'))
  on conflict (order_id) do nothing;
  return new;
end;
$$;

drop trigger if exists orders_delivery_code on public.orders;
create trigger orders_delivery_code
  after insert on public.orders
  for each row execute function public.create_delivery_code();

-- Mavjud faol buyurtmalarga ham kod.
insert into public.order_delivery_codes (order_id, code)
select o.id, lpad((floor(random() * 10000))::int::text, 4, '0')
from public.orders o
where o.status not in ('delivered', 'cancelled', 'rejected')
on conflict (order_id) do nothing;

-- Kuryer mijozdan olgan kodni kiritadi. 5 marta xato bo'lsa bloklanadi.
-- Natija: {"ok": true} yoki {"ok": false, "left": <qolgan urinish>}.
-- Xato kodda exception emas, natija qaytadi: aks holda urinish hisobi
-- tranzaksiya bilan birga bekor bo'lib ketadi.
drop function if exists public.confirm_delivery(uuid, text);
create function public.confirm_delivery(p_order_id uuid, p_code text)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  o public.orders;
  c public.order_delivery_codes;
begin
  select * into o from public.orders where id = p_order_id for update;
  if not found then
    raise exception 'Buyurtma topilmadi';
  end if;
  if o.courier_id is distinct from auth.uid() then
    raise exception 'Ruxsat yo''q: buyurtma sizga biriktirilmagan';
  end if;
  if o.status not in ('picked_up', 'on_the_way') then
    raise exception 'Avval buyurtmani olib keting';
  end if;

  select * into c from public.order_delivery_codes where order_id = p_order_id for update;
  if found then
    if c.attempts >= 5 then
      raise exception 'Juda ko''p xato urinish. Dispetcherga murojaat qiling';
    end if;
    if c.code <> coalesce(trim(p_code), '') then
      update public.order_delivery_codes
      set attempts = attempts + 1
      where order_id = p_order_id;
      return jsonb_build_object('ok', false, 'left', 4 - c.attempts);
    end if;
  end if;

  update public.orders set status = 'delivered' where id = p_order_id;
  return jsonb_build_object('ok', true);
end;
$$;

revoke all on function public.confirm_delivery(uuid, text) from public, anon;
grant execute on function public.confirm_delivery(uuid, text) to authenticated;
