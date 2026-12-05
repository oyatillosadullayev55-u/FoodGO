---
name: code-review
description: OsonGo code review checklist - correctness, Flutter/Riverpod pitfalls, Supabase RLS and RPC security, secrets, performance, project rules, severity levels and report format. Use when reviewing a diff, branch or files before commit or PR.
---

# Code review (OsonGo)

## 1. Ko'lam

```bash
git status
git diff --stat main...HEAD     # branch bo'yicha
git diff                        # commit qilinmaganlar
```

O'zgargan har faylni to'liq va atrofidagi kontekst bilan o'qing
(chaqiruvchilar, provider, repository, SQL).

## 2. Chek-list

### To'g'rilik
- [ ] Null va bo'sh ro'yxat holatlari; `!` operatori asossiz emas
- [ ] `await` dan keyin `context.mounted` / `ref.mounted`
- [ ] `autoDispose` to'g'ri; `invalidate` mutatsiyadan keyin
- [ ] Xato yutilmagan (`catch` bo'sh emas), foydalanuvchiga ko'rsatiladi
- [ ] Route va parametrlar to'g'ri, deep link buzilmagan
- [ ] Pul `int`, yaxlitlash xatosi yo'q

### Xavfsizlik
- [ ] Yangi jadvalda RLS; siyosatlar minimal; `with check` bor
- [ ] `security definer` + `set search_path = public` + huquq tekshiruvi
- [ ] RPC `anon`/`public` dan `revoke`
- [ ] Narx, rol, holat mijozdan olinmaydi
- [ ] IDOR: id almashtirib begona ma'lumotga yetib bo'lmaydi
- [ ] Sirlar (`service_role`, kalitlar, `env.json`) kodda/gitda yo'q
- [ ] Log va xato matnida shaxsiy ma'lumot yo'q
- [ ] (FastAPI bo'lsa) JWT tekshiruvi, Pydantic validatsiya, CORS

### Performance
- [ ] `build` da so'rov yoki og'ir hisob yo'q
- [ ] Ro'yxat `builder`; `const` ishlatilgan
- [ ] `select('*')` o'rniga kerakli ustunlar; N+1 so'rov yo'q
- [ ] Filtr ustunida indeks (SQL)
- [ ] Controller/stream `dispose` qilinadi
- [ ] Rasm keshlanadi

### Loyiha qoidalari (`CLAUDE.md`, `osongo-*`)
- [ ] Sahifa Supabase'ga to'g'ridan-to'g'ri murojaat qilmaydi
- [ ] Ilovalararo import yo'q; route o'z `routes_*.dart` da
- [ ] Ranglar `AppColors`/tokenlardan
- [ ] Matn o'zbekcha; apostrofli matn qo'sh tirnoqda
- [ ] Vazifaga aloqasiz o'zgarish yo'q
- [ ] Yangi paket ruxsat bilan qo'shilgan
- [ ] Testlar bor va o'tadi

## 3. Darajalar

| Daraja | Ma'nosi |
|---|---|
| **KRITIK** | xavfsizlik teshigi, ma'lumot yo'qolishi, crash — merge qilinmaydi |
| **MUHIM** | aniq bug yoki jiddiy performance muammosi |
| **KICHIK** | kichik xato yoki loyiha qoidasidan chetlanish |
| **MAVJUD** | o'zgarishdan oldin ham bor edi — alohida ko'rsatiladi |

Har topilma uchun: `fayl:qator`, ssenariy (kirish → noto'g'ri natija),
tuzatish yo'li, kim tuzatadi. Isbotlab bo'lmaydigan taxminni KRITIK
deb ko'rsatmang. Didga oid uslub izohlari — topilma emas.

## 4. Avtomatik tekshiruv

```bash
dart analyze packages apps
cd packages/osongo_core && flutter test
cd tool/sql_test && npm test     # supabase/ o'zgargan bo'lsa
```

## 5. Hisobot

```
## Xulosa: TASDIQLANDI / O'ZGARTIRISH KERAK / BLOKLANGAN
## Topilmalar
1. [KRITIK] packages/osongo_core/lib/...:42 — ...
   Ssenariy: ...
   Tuzatish: ...
   Kim: backend-expert
## Tekshiruv natijalari
## Keyingi agent uchun
```

Reviewer kodni o'zi o'zgartirmaydi.
