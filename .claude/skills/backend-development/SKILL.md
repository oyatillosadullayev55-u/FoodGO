---
name: backend-development
description: OsonGo backend standards - Supabase PostgreSQL schema design, RLS, RPC functions, Auth/JWT, Edge Functions, API security checklist, and FastAPI conventions if a Python service is ever added. Use for any server-side, database, permission or API security work. Complements osongo-supabase (file layout and migration rules).
---

# Backend development (OsonGo)

Migratsiya fayllari, admin modullari va Edge Function ro'yxati
`osongo-supabase` skillida. Bu skill **dizayn va xavfsizlik** standartlari.

## 0. Stackni aniqlash (har safar)

```bash
ls supabase/migrations supabase/functions
git ls-files | grep -Ei 'requirements.*\.txt|pyproject\.toml|fastapi|alembic'
```

- Hozir: **Supabase** — PostgreSQL + RLS + RPC + Auth (JWT) + Storage +
  Realtime + Edge Functions (Deno/TypeScript). FastAPI **yo'q**.
- Yangi servis (FastAPI) yaratish — foydalanuvchi qarori. Avval
  variantlarni taqqoslang:

  | Kerak | Tanlov |
  |---|---|
  | CRUD, ruxsat, holat o'zgarishi | SQL + RLS + RPC |
  | Webhook, push, uchinchi tomon API, sir kerak | Edge Function |
  | Uzoq ishlovchi jarayon, Python kutubxonasi, ML | FastAPI (ruxsat bilan) |

## 1. Sxema dizayni

- `id uuid primary key default gen_random_uuid()`, `created_at timestamptz
  default now()`.
- Tashqi kalit + `on delete` siyosati aniq; filtrlanadigan ustunlarga indeks.
- Pul `integer`/`bigint` (so'm). Holat — `check (status in (...))`.
- Idempotent: `create table if not exists`, `add column if not exists`.

## 2. RLS

```sql
alter table public.x enable row level security;

drop policy if exists x_owner_select on public.x;
create policy x_owner_select on public.x
  for select using (owner_id = auth.uid() or public.is_admin());
```

- Har amal (`select/insert/update/delete`) uchun alohida, minimal siyosat.
- `update` da `with check` — egasi o'zgarmasin, himoyalangan ustunlar
  (tasdiq, komissiya, reyting) o'zgarmasin.
- `anon` uchun siyosat faqat ochiq katalog ma'lumoti uchun.

## 3. RPC (SQL funksiya)

```sql
create or replace function public.do_thing(p_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  if auth.uid() is null then
    raise exception 'Avval tizimga kiring';
  end if;
  -- huquqni tekshirish, so'ng amal
end;
$$;

revoke all on function public.do_thing(uuid) from public, anon;
grant execute on function public.do_thing(uuid) to authenticated;
```

- Narx, komissiya, holat o'tishlari faqat shu yerda.
- Xato xabari o'zbekcha (ilova `P0001` matnini ko'rsatadi).

## 4. Auth va JWT

- Supabase Auth JWT beradi; bazada `auth.uid()`, `auth.jwt()`.
- Rol `profiles` (yoki mavjud rol jadvali) dan olinadi; foydalanuvchi
  o'zgartira oladigan `user_metadata` ga ishonmang.
- Hamkor hisoblari faqat admin orqali (`admin-create-user`).

## 5. Edge Functions

- `supabase/functions/<nom>/index.ts`. Kirishda JWT va rolni tekshiring,
  `service_role` faqat server muhit o'zgaruvchisidan.
- Bu muhitda Deno yo'q — lokal sinalmaydi, shuni ayting.

## 6. FastAPI (faqat servis qo'shilgan bo'lsa)

```
backend/
  app/main.py
  app/core/config.py      # pydantic-settings, .env
  app/core/security.py    # JWT tekshirish
  app/api/routers/*.py
  app/schemas/*.py        # Pydantic v2
  app/services/*.py
  app/repositories/*.py   # SQLAlchemy 2 async
  alembic/
  tests/
```

- JWT: Supabase JWT'ni tekshiring (`exp`, `aud`, imzo); `Depends`.
- Har endpointda Pydantic validatsiya, `response_model`, to'g'ri status.
- CORS — aniq domenlar; rate limit; xato javobida stack trace yo'q.
- Testlar: `pytest`, `httpx.AsyncClient`, alohida test bazasi.

## 7. Xavfsizlik chek-listi

- [ ] Yangi jadvalda RLS yoqilgan va har amal uchun siyosat bor
- [ ] Begona foydalanuvchi o'qiy/o'zgartira olmaydi (IDOR)
- [ ] `security definer` da `search_path` va huquq tekshiruvi
- [ ] RPC `anon`/`public` dan `revoke` qilingan
- [ ] Mijozdan kelgan narx/rol/holatga ishonilmagan
- [ ] Dinamik SQL parametrlangan (`format('%I')`, `$1`)
- [ ] Sirlar kodda/gitda yo'q
- [ ] Shaxsiy ma'lumot log'ga yozilmaydi

## 8. Xavfli amallar — faqat ruxsat bilan

Haqiqiy bazaga SQL, `supabase db push/reset`, `functions deploy`,
`drop table/column`, ma'lumot o'chirish, mavjud migratsiyani qayta
yozish. Oldin zaxira nusxani eslating.

## 9. Tekshiruv

```bash
cd tool/sql_test && npm test
```

Yangi jadval/RPC uchun `run.mjs` ga: egasi ✔, begona ✘, anon ✘ testlari.
Natijani ayting; ishga tushmasa — "tekshirilmadi".
