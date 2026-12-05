// SQL migratsiyalarini lokal (xotiradagi) Postgres'da sinaydi.
// Haqiqiy Supabase bazasiga ulanmaydi.
//   cd tool/sql_test && npm install && npm test
import { PGlite } from '@electric-sql/pglite';
import { readFileSync, readdirSync } from 'node:fs';
import assert from 'node:assert/strict';

const sql = (name) =>
  readFileSync(new URL(`../../supabase/${name}`, import.meta.url), 'utf8');
const migrations = readdirSync(new URL('../../supabase/migrations/', import.meta.url))
  .filter((f) => f.endsWith('.sql'))
  .sort()
  .map((f) => `migrations/${f}`);
const [, ROLES, SUPER_APP] = migrations;

let db = new PGlite();
await db.exec(readFileSync(new URL('./stubs.sql', import.meta.url), 'utf8'));

const ids = {
  admin: '10000000-0000-4000-8000-000000000001',
  customer: '10000000-0000-4000-8000-000000000002',
  owner: '10000000-0000-4000-8000-000000000003',
  courier: '10000000-0000-4000-8000-000000000004',
  master: '10000000-0000-4000-8000-000000000005',
  other: '10000000-0000-4000-8000-000000000006',
};
const emails = {
  admin: 'admin@foodgo.uz',
  customer: 'customer@example.com',
  owner: 'owner.foodgo@example.com',
  courier: 'courier.foodgo@example.com',
  master: 'master@example.com',
  other: 'other@example.com',
};
for (const k of Object.keys(ids)) {
  await db.query('insert into auth.users (id, email) values ($1, $2)', [ids[k], emails[k]]);
}

const SHOP = 'b1000000-0000-4000-8000-000000000001';
const AIRPODS = 'a1000000-0000-4000-8000-000000000001';
const ALI = 'e1000000-0000-4000-8000-000000000001';

let passed = 0;
async function test(name, fn) {
  try {
    await fn();
    passed++;
    console.log(`  ok  ${name}`);
  } catch (e) {
    console.error(`FAIL  ${name}\n      ${e.message}`);
    process.exitCode = 1;
  } finally {
    await db.exec('reset role');
    await login(null);
  }
}

async function login(who) {
  const sub = who ? ids[who] : '';
  const claims = who ? JSON.stringify({ sub, email: emails[who] }) : '';
  await db.query("select set_config('request.jwt.claim.sub', $1, false)", [sub]);
  await db.query("select set_config('request.jwt.claims', $1, false)", [claims]);
}
async function as(who) {
  await db.exec('reset role');
  await login(who);
  await db.exec(`set role ${who ? 'authenticated' : 'anon'}`);
}
const rows = async (q, p) => (await db.query(q, p)).rows;
const one = async (q, p) => (await rows(q, p))[0];
const fails = (q, p, pattern) => assert.rejects(db.query(q, p), pattern);
/** RLS tufayli 0 qator o'zgarishi kerak. */
const untouched = async (q, p) => assert.equal((await db.query(q, p)).affectedRows, 0);

await test("bo'sh bazada migratsiyalar va demo ma'lumot, qayta ishga tushirish", async () => {
  for (let i = 0; i < 2; i++) {
    for (const m of migrations) await db.exec(sql(m));
    await db.exec(sql('seed.sql'));
  }
  const n = await one(`select
    (select count(*)::int from public.restaurants where verification_status = 'approved') stores,
    (select count(*)::int from public.products) products,
    (select count(*)::int from public.masters) masters`);
  assert.deepEqual(n, { stores: 8, products: 38, masters: 3 });
});

// Test uchun rollar (migratsiyalar email bo'yicha rol bermaydi).
await db.exec(`
  update public.profiles set role = 'admin' where id = '${ids.admin}';
  update public.profiles set role = 'courier' where id = '${ids.courier}';
  update public.profiles set role = 'shop' where id = '${ids.owner}';
  update public.profiles set role = 'master' where id = '${ids.master}';
  update public.profiles set full_name = 'Azizbek', phone = '+998901234567' where id = '${ids.courier}';
  update public.restaurants set owner_id = '${ids.owner}', owner_email = '${emails.owner}' where id = '${SHOP}';
  update public.masters set user_id = '${ids.master}' where id = '${ALI}';
`);

await test('eski restoranlar tasdiqlangan, yangisi kutilmoqda', async () => {
  const r = await one("select count(*)::int n from public.restaurants where verification_status <> 'approved'");
  assert.equal(r.n, 0);
  const n = await one("insert into public.restaurants (name) values ('Yangi') returning verification_status v");
  assert.equal(n.v, 'pending');
});

await test('mehmon faqat tasdiqlangan do\'kon, usta va servislarni ko\'radi', async () => {
  await db.exec("update public.masters set verification_status = 'pending' where full_name = 'Bekzod Usta'");
  await as(null);
  assert.equal((await rows("select 1 from public.restaurants where name = 'Yangi'")).length, 0);
  assert.equal((await rows('select 1 from public.masters')).length, 2);
  assert.equal((await rows('select 1 from public.services')).length, 6);
  assert.equal((await rows('select 1 from public.transactions')).length, 0);
});

await test('begona foydalanuvchi do\'konni o\'zgartira olmaydi', async () => {
  for (const script of [SUPER_APP, ROLES, SUPER_APP]) {
    await db.exec('reset role');
    await db.exec(sql(script));
    await as(null);
    await fails("update public.restaurants set name = 'buzildi'", [], /permission denied/);
    await as('customer');
    await untouched("update public.restaurants set name = 'buzildi'");
  }
});

await test('hamkor o\'zini tasdiqlay olmaydi va komissiyani o\'zgartira olmaydi', async () => {
  await db.exec(`update public.restaurants set verification_status = 'pending', is_active = false where id = '${SHOP}'`);
  await as('owner');
  await db.query(
    "update public.restaurants set verification_status = 'approved', commission_percent = 0, rating = 5, kind = 'restaurant', is_active = true where id = $1",
    [SHOP],
  );
  const r = await one('select * from public.restaurants where id = $1', [SHOP]);
  assert.equal(r.verification_status, 'pending');
  assert.equal(r.commission_percent, null);
  assert.equal(r.kind, 'shop');
  assert.equal(r.is_active, true);
  await as('admin');
  await db.query("update public.restaurants set verification_status = 'approved' where id = $1", [SHOP]);
  assert.equal((await one('select verification_status v from public.restaurants where id = $1', [SHOP])).v, 'approved');
});

/** Ilova yuboradigan create_order chaqiruvi. */
const ORDER = `select public.create_order($1, $2::jsonb, $3, $4, $5, $6, $7, 'cash', $8) id`;
function orderArgs({ store = SHOP, product = AIRPODS, qty = 1, key = crypto.randomUUID(),
  address = "Farg'ona, Navoiy 5", phone = '+998901112233', lat = 40.38, lng = 71.78 } = {}) {
  return [store, JSON.stringify([{ product_id: product, quantity: qty }]), address, lat, lng, phone, null, key];
}
async function placeOrder(qty, who = 'customer') {
  await as(who);
  return (await one(ORDER, orderArgs({ qty }))).id;
}
const stock = async () => {
  await db.exec('reset role');
  return (await one('select stock from public.products where id = $1', [AIRPODS])).stock;
};

await test('buyurtma ombordan ayiradi, bekor qilinsa qaytaradi', async () => {
  const before = await stock();
  const id = await placeOrder(2);
  assert.equal(await stock(), before - 2);
  await as('customer');
  await db.query("select public.set_order_status($1, 'cancelled')", [id]);
  assert.equal(await stock(), before);
});

await test('omborda yetmasa buyurtma yaratilmaydi', async () => {
  await as('customer');
  const left = await stock();
  await as('customer');
  await fails(ORDER, orderArgs({ qty: left + 1 }), /Omborda yetarli emas/);
  await db.exec('reset role');
});

let delivered;
await test('magazin → kuryer → yetkazildi: komissiya, moliya va xabar', async () => {
  delivered = await placeOrder(1);
  await as('owner');
  for (const s of ['accepted', 'preparing', 'ready_for_pickup']) {
    await db.query('select public.set_order_status($1, $2)', [delivered, s]);
  }
  await as('courier');
  await db.query('select public.claim_order($1)', [delivered]);
  await db.query(
    'insert into public.courier_locations (courier_id, lat, lng) values ($1, 40.38, 71.78) on conflict (courier_id) do update set lat = excluded.lat',
    [ids.courier],
  );
  await as('customer');
  const live = await one('select * from public.get_order_courier($1)', [delivered]);
  assert.equal(live.full_name, 'Azizbek');
  assert.equal(live.lat, 40.38);
  await as('other');
  await fails('select * from public.get_order_courier($1)', [delivered], /Ruxsat/);
  await as('courier');
  for (const s of ['picked_up', 'on_the_way']) {
    await db.query('select public.set_order_status($1, $2)', [delivered, s]);
  }
  await fails("select public.set_order_status($1, 'delivered')", [delivered], /PIN/);
  await as('customer');
  const { code } = await one('select code from public.order_delivery_codes where order_id = $1', [delivered]);
  await as('courier');
  await db.query('select public.confirm_delivery($1, $2)', [delivered, code]);
  await as('customer');
  const after = await one('select * from public.get_order_courier($1)', [delivered]);
  assert.equal(after.lat, null, 'yetkazilgach joylashuv yashiriladi');
  assert.ok((await rows("select 1 from public.notifications where title = 'Buyurtmangiz yetkazildi'")).length);
  await as('owner');
  const t = await one('select * from public.transactions where order_id = $1', [delivered]);
  assert.equal(t.amount, Math.round(1990000 * 0.07));
});

await test("PIN kod: faqat mijoz ko'radi, xato kod sanaladi, 5 martadan keyin bloklanadi", async () => {
  const id = await placeOrder(1);
  await as('owner');
  for (const s of ['accepted', 'preparing', 'ready_for_pickup']) {
    await db.query('select public.set_order_status($1, $2)', [id, s]);
  }
  await as('courier');
  await db.query('select public.claim_order($1)', [id]);
  assert.equal((await rows('select * from public.order_delivery_codes where order_id = $1', [id])).length, 0,
    "kuryer kodni ko'rmaydi");
  await fails("insert into public.order_delivery_codes (order_id, code) values ($1, '0000') on conflict (order_id) do update set code = '0000'", [id], /permission|row-level/);
  await as('other');
  assert.equal((await rows('select * from public.order_delivery_codes where order_id = $1', [id])).length, 0);
  await as('customer');
  const { code } = await one('select code from public.order_delivery_codes where order_id = $1', [id]);
  assert.match(code, /^[0-9]{4}$/);
  const wrong = code === '0000' ? '1111' : '0000';
  await as('courier');
  await fails("select public.confirm_delivery($1, $2)", [id, code], /olib keting/);
  await db.query("select public.set_order_status($1, 'picked_up')", [id]);
  const r1 = await one('select public.confirm_delivery($1, $2) r', [id, wrong]);
  assert.deepEqual(r1.r, { ok: false, left: 4 });
  for (let i = 0; i < 4; i++) await db.query('select public.confirm_delivery($1, $2)', [id, wrong]);
  await fails('select public.confirm_delivery($1, $2)', [id, code], /Juda ko'p/);
  await as('other');
  await fails('select public.confirm_delivery($1, $2)', [id, code], /Ruxsat/);
  await as('admin');
  await db.query("select public.set_order_status($1, 'delivered')", [id]);
  assert.equal((await one('select status from public.orders where id = $1', [id])).status, 'delivered');
});

await test('mijoz buyurtmani bir marta baholaydi, reyting yangilanadi', async () => {
  await as('customer');
  await db.query('select public.submit_review(3, $2, p_order_id => $1)', [delivered, 'Yaxshi']);
  await fails('select public.submit_review(5, null, p_order_id => $1)', [delivered], /allaqachon/);
  const r = await one('select rating::float r, rating_count c from public.restaurants where id = $1', [SHOP]);
  assert.deepEqual(r, { r: 3, c: 1 });
  await as('other');
  await fails('select public.submit_review(5, null, p_order_id => $1)', [delivered], /Faqat yetkazilgan/);
});

let request;
await test('xizmat buyurtmasi: yaratish va ruxsatlar', async () => {
  await as('customer');
  request = (await one(
    "select public.create_service_request($1, 'Santexnik', 'Farg''ona, Navoiy 5', '+998901112233') id",
    [ALI],
  )).id;
  await fails(
    "insert into public.service_requests (customer_id, master_id, phone, address_text, service_type, status, price) values ($1, $2, '1', 'x', 'x', 'completed', 1)",
    [ids.customer, ALI],
    /row-level security/,
  );
  await untouched("update public.service_requests set status = 'completed' where id = $1", [request]);
  await fails("select public.set_service_status($1, 'accepted')", [request], /o'tkazib bo'lmaydi/);
  await as('other');
  assert.equal((await rows('select 1 from public.service_requests')).length, 0);
  await fails("select public.set_service_status($1, 'cancelled')", [request], /Ruxsat/);
  await as(null);
  await fails("select public.set_service_status($1, 'cancelled')", [request], /permission denied/);
});

await test('usta ishni yakunlaydi: narx majburiy, komissiya hisoblanadi', async () => {
  await as('master');
  await db.query("select public.set_service_status($1, 'accepted')", [request]);
  await db.query("select public.set_service_status($1, 'in_progress')", [request]);
  await fails("select public.set_service_status($1, 'completed')", [request], /narxini/);
  await db.query("select public.set_service_status($1, 'completed', 200000)", [request]);
  const r = await one('select * from public.service_requests where id = $1', [request]);
  assert.equal(r.commission_amount, 24000);
  assert.equal((await rows('select 1 from public.transactions where service_request_id = $1', [request])).length, 1);
  await fails("select public.set_service_status($1, 'cancelled')", [request], /Yakunlangan/);
  await as('customer');
  await db.query('select public.submit_review(5, null, p_service_request_id => $1)', [request]);
  const m = await one('select rating::float r, rating_count c from public.masters where id = $1', [ALI]);
  assert.deepEqual(m, { r: 5, c: 1 });
  await as('master');
  await db.query('update public.masters set rating = 1, price_from = 90000 where id = $1', [ALI]);
  const m2 = await one('select rating::float r, price_from p from public.masters where id = $1', [ALI]);
  assert.deepEqual(m2, { r: 5, p: 90000 });
});

await test('mijoz o\'z rolini yoki blokini o\'zgartira olmaydi', async () => {
  await as('customer');
  await untouched("update public.profiles set role = 'admin', is_blocked = false where id = $1", [ids.customer]);
});

await test('bloklangan mijoz buyurtma bera olmaydi', async () => {
  await as('admin');
  await db.query('update public.profiles set is_blocked = true where id = $1', [ids.other]);
  await as('other');
  await fails(ORDER, orderArgs(), /bloklangan/);
  await fails(
    "select public.create_service_request($1, 'x', 'Farg''ona, Navoiy 5', '+998901112233')",
    [ALI],
    /bloklangan/,
  );
});

await test('nizo: mijoz summa yoza olmaydi, admin qaytarishni tasdiqlaydi', async () => {
  await as('customer');
  await fails(
    "insert into public.complaints (order_id, subject, body, refund_amount) values ($1, 'a', 'b', 1000)",
    [delivered],
    /row-level security/,
  );
  await db.query("insert into public.complaints (order_id, subject, body) values ($1, 'Kechikdi', 'Juda kech keldi')", [delivered]);
  await as('other');
  await fails("insert into public.complaints (order_id, subject, body) values ($1, 'a', 'b')", [delivered], /row-level security/);
  await as('admin');
  await db.query("update public.complaints set status = 'resolved', resolution = 'Qaytarildi', refund_amount = 15000");
  const t = await one("select * from public.transactions where kind = 'refund'");
  assert.equal(t.amount, 15000);
});

await test('xabarnomalar auditoriya bo\'yicha ko\'rinadi', async () => {
  await as('admin');
  await db.exec("insert into public.notifications (title, body, audience) values ('Ustalarga', 'x', 'master'), ('Hammaga', 'x', 'all')");
  await as('customer');
  const titles = (await rows('select title from public.notifications where user_id is null')).map((r) => r.title);
  assert.deepEqual(titles, ['Hammaga']);
  await as('master');
  assert.equal((await rows('select 1 from public.notifications where user_id is null')).length, 2);
});

await test('analitika va firibgarlik faqat admin uchun', async () => {
  await as('customer');
  await fails('select public.admin_analytics()', [], /admin/);
  await fails('select * from public.fraud_signals()', [], /admin/);
  for (let i = 0; i < 5; i++) {
    const id = await placeOrder(1);
    await db.query("select public.set_order_status($1, 'cancelled')", [id]);
  }
  await as('admin');
  const signals = (await rows('select signal from public.fraud_signals()')).map((r) => r.signal);
  assert.ok(signals.includes('many_cancellations'), String(signals));
  assert.ok(signals.includes('order_burst'), String(signals));
  const a = (await one('select public.admin_analytics(7) a')).a;
  assert.equal(a.daily.length, 7);
  // Ikkinchisi: PIN testida admin yopgan buyurtma.
  assert.equal(a.delivered, 2);
  assert.equal(a.commission, 2 * Math.round(1990000 * 0.07) + 24000);
  assert.equal(a.top_stores[0].name, 'TechnoMart');
});

await test('hujjat: faqat o\'z papkasiga yuklanadi', async () => {
  await as('master');
  await db.query("insert into storage.objects (bucket_id, name) values ('partner-docs', $1)", [`${ids.master}/pasport.jpg`]);
  await fails("insert into storage.objects (bucket_id, name) values ('partner-docs', $1)", [`${ids.other}/x.jpg`], /row-level security/);
  await db.query("insert into public.partner_documents (doc_type, file_path) values ('pasport', $1)", [`${ids.master}/pasport.jpg`]);
  await fails("insert into public.partner_documents (doc_type, file_path, status) values ('p', 'x', 'approved')", [], /row-level security/);
  await as('other');
  assert.equal((await rows('select 1 from storage.objects')).length, 0);
  assert.equal((await rows('select 1 from public.partner_documents')).length, 0);
});

await test("create_order: narx va summa serverda hisoblanadi", async () => {
  await as('customer');
  const id = (await one(ORDER, orderArgs({ qty: 2 }))).id;
  await db.exec('reset role');
  const o = await one('select subtotal, delivery_fee, total, status, customer_id from public.orders where id = $1', [id]);
  assert.deepEqual(o, {
    subtotal: 2 * 1990000, delivery_fee: 10000, total: 2 * 1990000 + 10000,
    status: 'pending', customer_id: ids.customer,
  });
  const line = await one('select name_snapshot, price_snapshot, quantity from public.order_items where order_id = $1', [id]);
  assert.deepEqual(line, { name_snapshot: 'AirPods Pro', price_snapshot: 1990000, quantity: 2 });
  await as('customer');
  await db.query("select public.set_order_status($1, 'cancelled')", [id]);
});

await test("create_order: bitta kalit bilan ikki marta bosilsa bitta buyurtma", async () => {
  await as('customer');
  const key = crypto.randomUUID();
  const a = (await one(ORDER, orderArgs({ key }))).id;
  const b = (await one(ORDER, orderArgs({ key }))).id;
  assert.equal(a, b);
  await db.query("select public.set_order_status($1, 'cancelled')", [a]);
});

await test("create_order: noto'g'ri so'rovlar rad etiladi", async () => {
  await as(null);
  await fails(ORDER, orderArgs(), /permission denied/);
  await as('customer');
  const OSH = 'a0000000-0000-4000-8000-000000000001';
  await fails(ORDER, orderArgs({ product: OSH }), /topilmadi/);
  await fails(ORDER, orderArgs({ qty: 0 }), /Miqdor/);
  await fails(ORDER, orderArgs({ qty: 51 }), /Miqdor/);
  await fails(ORDER, orderArgs({ phone: '123' }), /Telefon/);
  await fails(ORDER, orderArgs({ address: 'x' }), /Manzil/);
  await fails(ORDER, orderArgs({ lat: 120 }), /Joylashuv/);
  await fails(
    `select public.create_order($1, '[]'::jsonb, 'Farg''ona, Navoiy 5', null, null, '+998901112233', null, 'cash', null)`,
    [SHOP], /Savat/);
  await fails(
    `select public.create_order($1, $2::jsonb, 'Farg''ona, Navoiy 5', null, null, '+998901112233', null, 'card', null)`,
    [SHOP, JSON.stringify([{ product_id: AIRPODS, quantity: 1 }])], /naqd/);
  // Buyurtmani to'g'ridan-to'g'ri yozib bo'lmaydi: faqat create_order orqali.
  await fails(
    `insert into public.orders (customer_id, restaurant_id, address_text, phone, subtotal, delivery_fee, total)
     values ($1, $2, 'x', 'x', 1, 0, 1)`, [ids.customer, SHOP], /row-level security/);
  await db.exec('reset role');
  await db.query('update public.products set is_available = false where id = $1', [AIRPODS]);
  await as('customer');
  await fails(ORDER, orderArgs(), /sotuvda yo'q/);
  await db.exec('reset role');
  await db.query('update public.products set is_available = true where id = $1', [AIRPODS]);
});

await test("ilovalar orasidagi xabarlar: do'kon, kuryer va mijoz", async () => {
  const id = await placeOrder(1);
  await as('owner');
  const forStore = await rows("select data->>'order_id' o, data->>'target' t from public.notifications where title = 'Yangi buyurtma'");
  assert.ok(forStore.some((r) => r.o === id && r.t === 'store'), JSON.stringify(forStore));
  for (const s of ['accepted', 'preparing', 'ready_for_pickup']) {
    await db.query('select public.set_order_status($1, $2)', [id, s]);
  }
  await as('courier');
  const task = await rows("select data->>'order_id' o from public.notifications where title = 'Yangi topshiriq'");
  assert.ok(task.some((r) => r.o === id));
  await as('customer');
  const mine = await rows("select data->>'order_id' o from public.notifications where title = 'Buyurtmangiz tayyor'");
  assert.ok(mine.some((r) => r.o === id));
  assert.equal(
    (await rows("select 1 from public.notifications where title in ('Yangi buyurtma', 'Yangi topshiriq')")).length,
    0,
    "mijoz do'kon va kuryer xabarlarini ko'rmasligi kerak",
  );
  await as('admin');
  await db.query("select public.set_order_status($1, 'cancelled')", [id]);
});

await test('qurilma tokenlari faqat funksiyalar orqali va faqat egasiga', async () => {
  const token = 'fcm-token-'.padEnd(40, 'x');
  await as('customer');
  await db.query("select public.register_device_token($1, 'android')", [token]);
  assert.equal((await rows('select 1 from public.device_tokens')).length, 0, "jadvalni o'qib bo'lmaydi");
  await as('other');
  await db.query('select public.unregister_device_token($1)', [token]);
  await db.exec('reset role');
  assert.equal((await one('select user_id from public.device_tokens where token = $1', [token])).user_id, ids.customer);
  await as('customer');
  await db.query('select public.unregister_device_token($1)', [token]);
  await db.exec('reset role');
  assert.equal((await rows('select 1 from public.device_tokens where token = $1', [token])).length, 0);
  await as(null);
  await fails("select public.register_device_token($1, 'android')", [token], /permission denied/);
});

await test("mahsulot rasmini faqat do'kon egasi yuklaydi", async () => {
  await as('owner');
  await db.query("insert into storage.objects (bucket_id, name) values ('product-images', $1)", [`${SHOP}/a.jpg`]);
  await as('other');
  await fails("insert into storage.objects (bucket_id, name) values ('product-images', $1)", [`${SHOP}/b.jpg`], /row-level security/);
  await as(null);
  assert.ok((await rows("select 1 from storage.objects where bucket_id = 'product-images'")).length >= 1);
});

await test("push sozlanmagan bo'lsa xabar baribir yoziladi", async () => {
  await as('admin');
  await db.query("insert into public.notifications (title, body, audience) values ('Sinov', 'x', 'all')");
  assert.equal((await rows("select 1 from public.notifications where title = 'Sinov'")).length, 1);
});

// ---------- Xavfsizlik auditi (06-migratsiya) ----------
const SECURITY = migrations.find((m) => m.includes('_security_hardening'));
async function addUser(key, id, email) {
  await db.exec('reset role');
  ids[key] = id;
  emails[key] = email;
  await db.query('insert into auth.users (id, email) values ($1, $2)', [id, email]);
}
/** Do'kon tayyorlagan, kuryerga hali berilmagan buyurtma. */
async function readyOrder() {
  const id = await placeOrder(1);
  await as('owner');
  for (const s of ['accepted', 'preparing', 'ready_for_pickup']) {
    await db.query('select public.set_order_status($1, $2)', [id, s]);
  }
  return id;
}

await test("o'chirilgan hamkor shu email bilan qayta ro'yxatdan o'tsa do'kon unga o'tmaydi", async () => {
  const STORE = 'b2000000-0000-4000-8000-000000000001';
  await addUser('expartner', '10000000-0000-4000-8000-000000000007', 'ex.partner@example.com');
  await db.query("update public.profiles set role = 'restaurant' where id = $1", [ids.expartner]);
  await db.query(
    `insert into public.restaurants (id, name, owner_id, owner_email, is_active, verification_status)
     values ($1, 'Eski do''kon', $2, $3, false, 'approved')`,
    [STORE, ids.expartner, emails.expartner]);
  await as('expartner');
  assert.equal((await one('select public.owns_restaurant($1) o', [STORE])).o, true);

  // Eski admin-create-user kabi: hisob o'chiriladi, owner_email qolib ketadi.
  await db.exec('reset role');
  await db.query('delete from auth.users where id = $1', [ids.expartner]);
  await addUser('expartner', '10000000-0000-4000-8000-000000000008', 'Ex.Partner@example.com');
  assert.equal((await one('select role from public.profiles where id = $1', [ids.expartner])).role, 'customer');
  // Migratsiyalar qayta ishga tushsa ham (owner_id backfill) do'kon berilmaydi.
  await db.exec(sql(ROLES));
  await db.exec(sql(SUPER_APP));
  await db.exec(sql(SECURITY));
  assert.equal((await one('select owner_id from public.restaurants where id = $1', [STORE])).owner_id, null);

  await as('expartner');
  assert.equal((await one('select public.owns_restaurant($1) o', [STORE])).o, false);
  assert.equal((await rows('select 1 from public.restaurants where id = $1', [STORE])).length, 0);
  await untouched("update public.restaurants set is_active = true where id = $1", [STORE]);
  await fails("insert into public.products (restaurant_id, name, price) values ($1, 'x', 1000)", [STORE], /row-level security/);
});

await test("owner_id backfill faqat hamkor roliga va bitta mos emailga", async () => {
  const A = 'b2000000-0000-4000-8000-000000000002';
  const B = 'b2000000-0000-4000-8000-000000000003';
  await addUser('partner2', '10000000-0000-4000-8000-000000000009', 'partner2@example.com');
  await db.query("update public.profiles set role = 'shop' where id = $1", [ids.partner2]);
  await db.query(
    `insert into public.restaurants (id, name, owner_email) values
     ($1, 'Hamkor', 'PARTNER2@example.com'), ($2, 'Mijozniki', $3)`,
    [A, B, emails.customer]);
  await db.exec(sql(SECURITY));
  const r = await rows('select id, owner_id from public.restaurants where id in ($1, $2) order by id', [A, B]);
  assert.deepEqual(r.map((x) => x.owner_id), [ids.partner2, null]);
});

await test("yangi ro'yxatdan o'tgan admin@... email ham faqat mijoz", async () => {
  await addUser('fakeadmin', '10000000-0000-4000-8000-00000000000a', 'Admin@FoodGo.uz');
  assert.equal((await one('select role from public.profiles where id = $1', [ids.fakeadmin])).role, 'customer');
  await as('fakeadmin');
  assert.equal((await one('select public.is_admin() a')).a, false);
  await fails('select public.admin_analytics()', [], /admin/);
});

await test("do'kon buyurtmani orqaga qaytara olmaydi va kuryer olgach bekor qila olmaydi", async () => {
  const fresh = await placeOrder(1);
  await as('owner');
  await fails("select public.set_order_status($1, 'ready_for_pickup')", [fresh], /o'tkaza olmaydi/);
  await fails("select public.set_order_status($1, 'cancelled')", [fresh], /o'tkaza olmaydi/);
  await db.query("select public.set_order_status($1, 'rejected')", [fresh]);

  const id = await readyOrder();
  await as('courier');
  await db.query('select public.claim_order($1)', [id]);
  await as('owner');
  await fails("select public.set_order_status($1, 'cancelled')", [id], /o'tkaza olmaydi/);
  await as('courier');
  await db.query("select public.set_order_status($1, 'picked_up')", [id]);
  await fails("select public.set_order_status($1, 'courier_assigned')", [id], /o'tkaza olmaydi/);
  await as('owner');
  await fails("select public.set_order_status($1, 'ready_for_pickup')", [id], /o'tkaza olmaydi/);
  await fails("select public.set_order_status($1, 'cancelled')", [id], /o'tkaza olmaydi/);
  await db.exec('reset role');
  assert.equal((await one('select status from public.orders where id = $1', [id])).status, 'picked_up');
  await as('admin');
  await db.query("select public.set_order_status($1, 'cancelled')", [id]);
});

await test('admin ikki marta "yetkazildi" qilsa ham bitta komissiya', async () => {
  const id = await readyOrder();
  await as('admin');
  await db.query("select public.set_order_status($1, 'delivered')", [id]);
  await fails("select public.set_order_status($1, 'delivered')", [id], /Yakunlangan/);
  await fails("select public.set_order_status($1, 'cancelled')", [id], /Yakunlangan/);
  // RPC ni chetlab o'tgan (SQL Editor) qayta yopish ham ikkinchi komissiya yozmaydi.
  await db.exec('reset role');
  await db.query("update public.orders set status = 'on_the_way' where id = $1", [id]);
  await db.query("update public.orders set status = 'delivered' where id = $1", [id]);
  const n = await one("select count(*)::int n from public.transactions where kind = 'commission' and order_id = $1", [id]);
  assert.equal(n.n, 1);
});

await test('anon buyurtma RPC larini chaqira olmaydi', async () => {
  const fns = [
    'public.set_order_status(uuid, text)',
    'public.claim_order(uuid)',
    'public.confirm_delivery(uuid, text)',
    'public.available_orders()',
  ];
  for (const f of fns) {
    const r = await one(
      "select has_function_privilege('anon', $1, 'execute') anon, has_function_privilege('authenticated', $1, 'execute') auth",
      [f]);
    assert.deepEqual(r, { anon: false, auth: true }, f);
  }
  await as(null);
  await fails("select public.set_order_status($1, 'cancelled')", [delivered], /permission denied/);
  await fails('select public.claim_order($1)', [delivered], /permission denied/);
  await fails("select public.confirm_delivery($1, '0000')", [delivered], /permission denied/);
});

await test('bloklangan kuryer buyurtma ola olmaydi, bloklangan egasi do\'konni boshqara olmaydi', async () => {
  const id = await readyOrder();
  await as('admin');
  await db.query('update public.profiles set is_blocked = true where id in ($1, $2)', [ids.courier, ids.owner]);
  try {
    await as('courier');
    await fails('select public.claim_order($1)', [id], /Faqat kuryer/);
    await fails('select * from public.available_orders()', [], /Faqat kuryer/);
    await fails('insert into public.courier_locations (courier_id, lat, lng) values ($1, 1, 1) on conflict (courier_id) do update set lat = 1',
      [ids.courier], /row-level security/);
    await as('owner');
    assert.equal((await one('select public.owns_restaurant($1) o', [SHOP])).o, false);
    await untouched("update public.restaurants set description = 'x' where id = $1", [SHOP]);
  } finally {
    await as('admin');
    await db.query('update public.profiles set is_blocked = false where id in ($1, $2)', [ids.courier, ids.owner]);
  }
  await as('admin');
  await db.query("select public.set_order_status($1, 'cancelled')", [id]);
});

await test("kuryer bo'sh buyurtmalarni shaxsiy ma'lumotsiz ko'radi", async () => {
  const id = await readyOrder();
  await as('courier');
  const list = await rows('select * from public.available_orders()');
  const row = list.find((r) => r.id === id);
  assert.ok(row, 'buyurtma ro\'yxatda');
  assert.equal(row.restaurant_name, 'TechnoMart');
  assert.equal(row.total, 1990000 + 10000);
  for (const k of ['phone', 'address_text', 'lat', 'lng', 'customer_id', 'note']) {
    assert.ok(!(k in row), k);
  }
  await as('customer');
  await fails('select * from public.available_orders()', [], /Faqat kuryer/);
  await as('admin');
  await db.query("select public.set_order_status($1, 'cancelled')", [id]);
});

await test("kuryer bo'sh buyurtma PII sini to'g'ridan-to'g'ri o'qiy olmaydi, claim_order dan keyin o'qiydi", async () => {
  const id = await readyOrder();
  await as('courier');
  assert.equal((await rows('select phone, address_text, lat, lng from public.orders where id = $1', [id])).length, 0);
  assert.equal((await rows(
    "select id from public.orders where status = 'ready_for_pickup' and courier_id is null")).length, 0);
  const row = (await rows('select * from public.available_orders()')).find((r) => r.id === id);
  assert.ok(row, 'available_orders() da bor');
  for (const k of ['phone', 'address_text', 'lat', 'lng']) assert.ok(!(k in row), k);
  await db.query('select public.claim_order($1)', [id]);
  const mine = await one('select phone, address_text, courier_id, status from public.orders where id = $1', [id]);
  assert.ok(mine, "claim_order dan keyin ko'rinadi");
  assert.equal(mine.courier_id, ids.courier);
  assert.equal(mine.status, 'courier_assigned');
  assert.ok(mine.phone && mine.address_text, 'telefon va manzil');
  await as('admin');
  await db.query("select public.set_order_status($1, 'cancelled')", [id]);
});

await test("mehmon egasi, komissiya va mijoz id sini o'qiy olmaydi", async () => {
  await as(null);
  for (const q of [
    'select owner_email from public.restaurants',
    'select owner_id from public.restaurants',
    'select commission_percent from public.restaurants',
    'select * from public.restaurants',
    'select user_id from public.masters',
    'select commission_percent from public.masters',
    'select customer_id from public.reviews',
  ]) {
    await fails(q, [], /permission denied/);
  }
  const ok = await rows(`select id, name, rating, description, image_url, address, open_time, close_time,
    lat, lng, is_active, kind, delivery_time, rating_count, verification_status from public.restaurants`);
  assert.ok(ok.length >= 8);
  assert.ok((await rows('select id, full_name, category_id, rating from public.masters')).length >= 1);
  assert.ok((await rows('select rating, comment, customer_name, created_at from public.reviews')).length >= 1);
  // Kirgan foydalanuvchi uchun hozircha o'zgarmagan (ilova owner_email bo'yicha filtrlaydi).
  await as('customer');
  assert.ok((await rows('select * from public.restaurants')).length >= 8);
});

await test("kuryer joylashuvi: vaqtni server qo'yadi, koordinata chegarada", async () => {
  await as('courier');
  await db.query(
    "insert into public.courier_locations (courier_id, lat, lng, updated_at) values ($1, 40.1, 71.1, '2000-01-01') on conflict (courier_id) do update set lat = excluded.lat, lng = excluded.lng, updated_at = excluded.updated_at",
    [ids.courier]);
  const r = await one('select updated_at > now() - interval \'1 minute\' fresh from public.courier_locations where courier_id = $1', [ids.courier]);
  assert.equal(r.fresh, true);
  await fails('update public.courier_locations set lat = 120 where courier_id = $1', [ids.courier], /check constraint/);
  await fails('update public.courier_locations set lng = -200 where courier_id = $1', [ids.courier], /check constraint/);
});

// ---------- 06: qo'shimcha salbiy holatlar (QA) ----------
// Osh Markazi seed'da demo egaga tegishli; Burger House hech kimniki emas.
const BURGER = 'b0000000-0000-4000-8000-000000000002';
const RUSTAM = 'e1000000-0000-4000-8000-000000000002';

await test("hamkor boshqa do'konni va uning mahsulotlarini o'zgartira olmaydi", async () => {
  await as('owner');
  for (const q of [
    "update public.restaurants set name = 'buzildi', commission_percent = 0 where id = $1",
    'update public.products set price = 1 where restaurant_id = $1',
    'delete from public.products where restaurant_id = $1',
  ]) {
    assert.equal((await db.query(q, [BURGER])).affectedRows, 0, q);
  }
  await fails("insert into public.products (restaurant_id, name, price) values ($1, 'x', 1000)", [BURGER], /row-level security/);
  await fails("insert into public.restaurants (name, owner_id) values ('Mening yangi do''konim', $1)", [ids.owner], /row-level security/);
  await db.exec('reset role');
  const r = await one('select name, commission_percent from public.restaurants where id = $1', [BURGER]);
  assert.equal(r.name, 'Burger House');
  assert.equal(r.commission_percent, null);
});

await test("kirgan begona foydalanuvchi do'kon komissiyasi va tasdig'ini o'zgartira olmaydi", async () => {
  for (const who of ['customer', 'courier', 'master']) {
    await as(who);
    await untouched(
      "update public.restaurants set commission_percent = 0, verification_status = 'approved', owner_id = $2 where id = $1",
      [SHOP, ids[who]]);
  }
  await db.exec('reset role');
  assert.equal((await one('select owner_id from public.restaurants where id = $1', [SHOP])).owner_id, ids.owner);
});

await test("hamkor o'z do'konining egasi va emailini boshqaga o'tkaza olmaydi", async () => {
  await as('owner');
  await db.query(
    "update public.restaurants set owner_id = $2, owner_email = 'hijack@example.com', description = 'Yangi tavsif' where id = $1",
    [SHOP, ids.other]);
  await db.exec('reset role');
  const r = await one('select owner_id, owner_email, description from public.restaurants where id = $1', [SHOP]);
  assert.equal(r.owner_id, ids.owner);
  assert.equal(r.owner_email, emails.owner);
  assert.equal(r.description, 'Yangi tavsif', "ruxsat etilgan ustun o'zgaradi");
});

await test("usta o'z komissiyasi, tasdig'i, reytingi va user_id sini o'zgartira olmaydi", async () => {
  await as('admin');
  await db.query("update public.masters set commission_percent = 15, verification_status = 'pending' where id = $1", [ALI]);
  try {
    await as('master');
    await db.query(
      `update public.masters set commission_percent = 0, verification_status = 'approved',
         rating = 1, rating_count = 999, user_id = $2, about = 'Yangilandi' where id = $1`,
      [ALI, ids.other]);
    await db.exec('reset role');
    const m = await one(
      'select commission_percent::float c, verification_status v, rating_count n, user_id u, about from public.masters where id = $1',
      [ALI]);
    assert.deepEqual(m, { c: 15, v: 'pending', n: 1, u: ids.master, about: 'Yangilandi' });
    await as('master');
    await untouched("update public.masters set about = 'buzildi', commission_percent = 0 where id = $1", [RUSTAM]);
  } finally {
    await as('admin');
    await db.query("update public.masters set commission_percent = null, verification_status = 'approved' where id = $1", [ALI]);
  }
});

await test("begona hamkor, mijoz va boshqa foydalanuvchi buyurtma holatini o'zgartira olmaydi", async () => {
  const id = await placeOrder(1);
  await as('partner2');
  await fails("select public.set_order_status($1, 'accepted')", [id], /Ruxsat/);
  // Oldingi testda bloklangan: bu yerda oddiy begona foydalanuvchi kerak.
  await db.exec('reset role');
  await db.query('update public.profiles set is_blocked = false where id = $1', [ids.other]);
  await as('other');
  await fails("select public.set_order_status($1, 'cancelled')", [id], /Ruxsat/);
  await as('courier');
  await fails("select public.set_order_status($1, 'picked_up')", [id], /Ruxsat/);
  await as('customer');
  await fails("select public.set_order_status($1, 'accepted')", [id], /Mijoz faqat bekor/);
  await db.exec('reset role');
  assert.equal((await one('select status from public.orders where id = $1', [id])).status, 'pending');
  await as('customer');
  await db.query("select public.set_order_status($1, 'cancelled')", [id]);
});

await test("ikkinchi kuryer olingan buyurtmani ola olmaydi, ko'rmaydi va holatini o'zgartira olmaydi", async () => {
  await addUser('courier2', '10000000-0000-4000-8000-00000000000b', 'courier2@example.com');
  await db.query("update public.profiles set role = 'courier' where id = $1", [ids.courier2]);
  const id = await readyOrder();
  await as('courier');
  await db.query('select public.claim_order($1)', [id]);
  await as('courier2');
  await fails('select public.claim_order($1)', [id], /hali tayyor emas|allaqachon/);
  assert.equal((await rows('select 1 from public.orders where id = $1', [id])).length, 0);
  assert.ok(!(await rows('select id from public.available_orders()')).some((r) => r.id === id));
  await fails("select public.set_order_status($1, 'picked_up')", [id], /Ruxsat/);
  await as('admin');
  await db.query("select public.set_order_status($1, 'cancelled')", [id]);
});

await test("mehmon buyurtma, profil va moliyaviy jadvallardan hech narsa o'qimaydi va yozmaydi", async () => {
  await as(null);
  for (const t of ['orders', 'order_items', 'profiles', 'transactions', 'device_tokens',
    'order_delivery_codes', 'courier_locations', 'service_requests', 'complaints',
    'partner_documents', 'subscriptions']) {
    let n = 0;
    try {
      n = (await rows(`select 1 from public.${t}`)).length;
    } catch (e) {
      assert.match(e.message, /permission denied/, t);
    }
    assert.equal(n, 0, t);
  }
  await fails("insert into public.restaurants (name) values ('anon')", [], /permission denied|row-level/);
  await fails("update public.masters set about = 'anon'", [], /permission denied/);
  await fails("insert into public.reviews (rating) values (5)", [], /permission denied|row-level/);
});

await test("ilovadagi selectColumns ro'yxatlari 06 ruxsatlari bilan ishlaydi", async () => {
  const dart = (f) => readFileSync(new URL(`../../packages/osongo_core/lib/models/${f}`, import.meta.url), 'utf8');
  /** `static const selectColumns = '...' '...';` → ustunlar (embed'larsiz). */
  const columnsOf = (src) => [...src.matchAll(/static const selectColumns =\s*((?:'[^']*'\s*)+);/g)]
    .map((m) => [...m[1].matchAll(/'([^']*)'/g)].map((x) => x[1]).join(''))
    .map((list) => list.replace(/\w+(![\w]+)?\([^)]*\)/g, '').split(',').map((c) => c.trim()).filter(Boolean));
  const [restaurantCols] = columnsOf(dart('restaurant.dart'));
  const [masterCols, reviewCols] = columnsOf(dart('marketplace.dart'));
  const [orderCols] = columnsOf(dart('food_order.dart'));
  assert.ok(restaurantCols.includes('verification_status') && masterCols.includes('full_name'));
  assert.ok(reviewCols.includes('customer_name') && orderCols.includes('commission_amount'));

  await as(null);
  assert.ok((await rows(`select ${restaurantCols.join(', ')} from public.restaurants`)).length >= 8);
  assert.ok((await rows(`select ${masterCols.join(', ')} from public.masters`)).length >= 1);
  assert.ok((await rows(`select ${reviewCols.join(', ')} from public.reviews`)).length >= 1);
  await as('customer');
  assert.ok((await rows(`select ${orderCols.join(', ')} from public.orders`)).length >= 1);
  await as('courier');
  assert.ok((await rows(`select ${orderCols.join(', ')} from public.orders`)).length >= 1);
});

// ---------- Production holati: eski 01–05 + faqat yangi 06 ----------
// Production'da 01–05 ning tuzatilmagan versiyalari (dbf8164) ishlagan;
// `supabase db push` faqat 06 ni ishga tushiradi. 06 o'zi yetarli ekanini
// shu yerda tekshiramiz. Eski fayllar: tool/sql_test/legacy/ (shaxsiy
// email placeholder bilan almashtirilgan).
const legacy = (f) => readFileSync(new URL(`./legacy/${f}`, import.meta.url), 'utf8');
const LEGACY = readdirSync(new URL('./legacy/', import.meta.url))
  .filter((f) => /^\d+_.*\.sql$/.test(f)).sort();
await db.close();
db = new PGlite();
await db.exec(readFileSync(new URL('./stubs.sql', import.meta.url), 'utf8'));
for (const k of ['admin', 'customer', 'owner', 'courier', 'master', 'other']) {
  await db.query('insert into auth.users (id, email) values ($1, $2)', [ids[k], emails[k]]);
}
const EMAIL_STORE = 'b3000000-0000-4000-8000-000000000001';
const notices = [];
let legacyOrder;

await test('legacy: eski 01–05 va seed, keyin faqat yangi 06', async () => {
  assert.deepEqual(LEGACY, [
    '20261201000001_base_schema.sql', '20261201000002_roles_and_orders.sql',
    '20261201000003_super_app.sql', '20261201000004_notifications_push_storage.sql',
    '20261201000005_delivery_pin.sql',
  ]);
  for (const f of LEGACY) await db.exec(legacy(f));
  await db.exec(legacy('seed.sql'));
  // Production'ga o'xshash ma'lumot: rollar, owner_id li do'kon, faqat
  // owner_email li do'kon (egasi mijoz) va takroriy komissiya.
  await db.exec(`
    update public.profiles set role = 'admin' where id = '${ids.admin}';
    update public.profiles set role = 'courier' where id = '${ids.courier}';
    update public.profiles set role = 'shop' where id = '${ids.owner}';
    update public.profiles set role = 'master' where id = '${ids.master}';
    update public.profiles set role = 'customer' where id in ('${ids.customer}', '${ids.other}');
    update public.restaurants set owner_id = '${ids.owner}', owner_email = '${emails.owner}' where id = '${SHOP}';
    update public.masters set user_id = '${ids.master}' where id = '${ALI}';
    insert into public.restaurants (id, name, owner_email, is_active, verification_status)
      values ('${EMAIL_STORE}', 'Email do''kon', 'Other@Example.com', false, 'approved');
  `);
  // Eski holatda zaif joylar haqiqatan bor (test ma'noli bo'lsin).
  await as('other');
  assert.equal((await one('select public.owns_restaurant($1) o', [EMAIL_STORE])).o, true, 'eski: email bo\'yicha egalik');
  await db.exec('reset role');
  await db.query("insert into auth.users (id, email) values ('20000000-0000-4000-8000-000000000001', 'admin@foodgo.uz')");
  assert.equal((await one("select role from public.profiles where id = '20000000-0000-4000-8000-000000000001'")).role, 'admin',
    "eski: admin@ email avtomatik admin");
  await db.exec("delete from public.profiles where id = '20000000-0000-4000-8000-000000000001'; delete from auth.users where id = '20000000-0000-4000-8000-000000000001'");
  legacyOrder = await placeOrder(1);
  await db.exec('reset role');
  await db.query(
    `insert into public.transactions (kind, amount, user_id, order_id, note) values
     ('commission', 100, $2, $1, 'a'), ('commission', 100, $2, $1, 'b')`, [legacyOrder, ids.owner]);

  await db.exec(sql(SECURITY), { onNotice: (n) => notices.push(n.message) });
  await db.exec(sql(SECURITY), { onNotice: (n) => notices.push(n.message) });
  assert.ok(notices.some((m) => m.includes('owner_id siz') && m.includes(EMAIL_STORE)), notices.join(' | '));
});

await test('legacy+06: admin@... bilan ro\'yxatdan o\'tgan faqat mijoz', async () => {
  await addUser('fakeadmin2', '20000000-0000-4000-8000-000000000002', 'Admin@FoodGo.uz');
  assert.equal((await one('select role from public.profiles where id = $1', [ids.fakeadmin2])).role, 'customer');
  await as('fakeadmin2');
  assert.equal((await one('select public.is_admin() a')).a, false);
});

await test('legacy+06: faqat email bo\'yicha egalik berilmaydi', async () => {
  await db.exec('reset role');
  assert.equal((await one('select owner_id from public.restaurants where id = $1', [EMAIL_STORE])).owner_id, null);
  await as('other');
  assert.equal((await one('select public.owns_restaurant($1) o', [EMAIL_STORE])).o, false);
  assert.equal((await rows('select 1 from public.restaurants where id = $1', [EMAIL_STORE])).length, 0);
  await untouched("update public.restaurants set is_active = true where id = $1", [EMAIL_STORE]);
  await fails("insert into public.products (restaurant_id, name, price) values ($1, 'x', 1000)", [EMAIL_STORE], /row-level security/);
});

await test("legacy+06: do'kon holat xaritasi va bitta komissiya", async () => {
  await db.exec('reset role');
  const dup = await one(
    "select count(*)::int n from public.transactions where kind = 'commission' and order_id = $1 and status <> 'cancelled'",
    [legacyOrder]);
  assert.equal(dup.n, 1, 'takroriy komissiya bekor qilindi');

  const fresh = await placeOrder(1);
  await as('owner');
  await fails("select public.set_order_status($1, 'ready_for_pickup')", [fresh], /o'tkaza olmaydi/);
  await fails("select public.set_order_status($1, 'cancelled')", [fresh], /o'tkaza olmaydi/);
  await db.query("select public.set_order_status($1, 'rejected')", [fresh]);

  const id = await readyOrder();
  await as('admin');
  await db.query("select public.set_order_status($1, 'delivered')", [id]);
  await fails("select public.set_order_status($1, 'delivered')", [id], /Yakunlangan/);
  await db.exec('reset role');
  await db.query("update public.orders set status = 'on_the_way' where id = $1", [id]);
  await db.query("update public.orders set status = 'delivered' where id = $1", [id]);
  const n = await one("select count(*)::int n from public.transactions where kind = 'commission' and order_id = $1", [id]);
  assert.equal(n.n, 1);
});

await test('legacy+06: bloklangan kuryer ololmaydi, kuryer bo\'sh buyurtma PII sini o\'qimaydi', async () => {
  const id = await readyOrder();
  await as('courier');
  assert.equal((await rows('select phone, address_text from public.orders where id = $1', [id])).length, 0);
  const row = (await rows('select * from public.available_orders()')).find((r) => r.id === id);
  assert.ok(row && !('phone' in row) && !('address_text' in row));
  await as('admin');
  await db.query('update public.profiles set is_blocked = true where id = $1', [ids.courier]);
  try {
    await as('courier');
    await fails('select public.claim_order($1)', [id], /Faqat kuryer/);
  } finally {
    await as('admin');
    await db.query('update public.profiles set is_blocked = false where id = $1', [ids.courier]);
  }
  await as('courier');
  await db.query('select public.claim_order($1)', [id]);
  assert.ok((await one('select phone from public.orders where id = $1', [id])).phone);
  await as('admin');
  await db.query("select public.set_order_status($1, 'cancelled')", [id]);
});

await test('legacy+06: bloklangan usta profilini o\'zgartira olmaydi', async () => {
  await as('admin');
  await db.query('update public.profiles set is_blocked = true where id = $1', [ids.master]);
  try {
    await as('master');
    await untouched("update public.masters set about = 'x' where id = $1", [ALI]);
  } finally {
    await as('admin');
    await db.query('update public.profiles set is_blocked = false where id = $1', [ids.master]);
  }
});

await test('legacy+06: anon ustun ruxsatlari va RPC lar', async () => {
  for (const f of ['public.set_order_status(uuid, text)', 'public.claim_order(uuid)',
    'public.confirm_delivery(uuid, text)', 'public.available_orders()']) {
    const r = await one(
      "select has_function_privilege('anon', $1, 'execute') anon, has_function_privilege('authenticated', $1, 'execute') auth",
      [f]);
    assert.deepEqual(r, { anon: false, auth: true }, f);
  }
  await as(null);
  for (const q of ['select owner_email from public.restaurants', 'select owner_id from public.restaurants',
    'select commission_percent from public.restaurants', 'select user_id from public.masters',
    'select customer_id from public.reviews']) {
    await fails(q, [], /permission denied/);
  }
  assert.ok((await rows('select id, name from public.restaurants')).length >= 8);
});

console.log(`\n${passed} ta SQL testi o'tdi${process.exitCode ? ', xatolar bor' : ''}.`);
await db.close();
