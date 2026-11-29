// Yangi xabarni (notifications jadvali) foydalanuvchi telefonlariga
// Firebase Cloud Messaging (HTTP v1) orqali yuboradi.
//
// Chaqiruvchi: notifications_push trigger (pg_net). Faqat service_role
// kaliti bilan kelgan so'rov qabul qilinadi.
//
// Sozlash:
//   supabase secrets set FIREBASE_SERVICE_ACCOUNT="$(cat service-account.json)"
//   supabase functions deploy send-push
// Firebase Console → Project settings → Service accounts → Generate new
// private key. JSON faylni repoga qo'ymang.
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

type ServiceAccount = {
  project_id: string;
  client_email: string;
  private_key: string;
};

type Notification = {
  id: string;
  title: string;
  body: string;
  user_id: string | null;
  audience: string | null;
  data: Record<string, unknown> | null;
};

const json = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), {
    status,
    headers: { "Content-Type": "application/json" },
  });

const base64url = (bytes: Uint8Array | string) => {
  const raw = typeof bytes === "string" ? new TextEncoder().encode(bytes) : bytes;
  let s = "";
  for (const b of raw) s += String.fromCharCode(b);
  return btoa(s).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
};

/** Service account bilan Google OAuth access token oladi (1 soat amal qiladi). */
let cached: { token: string; expires: number } | null = null;
async function accessToken(sa: ServiceAccount): Promise<string> {
  const now = Math.floor(Date.now() / 1000);
  if (cached && cached.expires - 60 > now) return cached.token;

  const header = base64url(JSON.stringify({ alg: "RS256", typ: "JWT" }));
  const claims = base64url(JSON.stringify({
    iss: sa.client_email,
    scope: "https://www.googleapis.com/auth/firebase.messaging",
    aud: "https://oauth2.googleapis.com/token",
    iat: now,
    exp: now + 3600,
  }));
  const pem = sa.private_key
    .replace(/-----(BEGIN|END) PRIVATE KEY-----/g, "")
    .replace(/\s+/g, "");
  const der = Uint8Array.from(atob(pem), (c) => c.charCodeAt(0));
  const key = await crypto.subtle.importKey(
    "pkcs8",
    der,
    { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
    false,
    ["sign"],
  );
  const unsigned = `${header}.${claims}`;
  const signature = new Uint8Array(
    await crypto.subtle.sign("RSASSA-PKCS1-v1_5", key, new TextEncoder().encode(unsigned)),
  );

  const res = await fetch("https://oauth2.googleapis.com/token", {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({
      grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
      assertion: `${unsigned}.${base64url(signature)}`,
    }),
  });
  if (!res.ok) throw new Error(`Google token olinmadi: ${res.status} ${await res.text()}`);
  const body = await res.json();
  cached = { token: body.access_token, expires: now + (body.expires_in ?? 3600) };
  return cached.token;
}

/** FCM data maydonlari faqat satr bo'lishi kerak. */
const stringify = (data: Record<string, unknown> | null) =>
  Object.fromEntries(
    Object.entries(data ?? {})
      .filter(([, v]) => v !== null && v !== undefined)
      .map(([k, v]) => [k, typeof v === "string" ? v : JSON.stringify(v)]),
  );

Deno.serve(async (req) => {
  const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
  if (req.headers.get("Authorization") !== `Bearer ${serviceKey}`) {
    return json({ error: "Ruxsat yo'q" }, 401);
  }

  const raw = Deno.env.get("FIREBASE_SERVICE_ACCOUNT");
  if (!raw) return json({ skipped: "FIREBASE_SERVICE_ACCOUNT sozlanmagan" });
  const sa = JSON.parse(raw) as ServiceAccount;

  let n: Notification;
  try {
    n = (await req.json()).record as Notification;
    if (!n?.title) throw new Error();
  } catch {
    return json({ error: "record kutilgan edi" }, 400);
  }

  const db = createClient(Deno.env.get("SUPABASE_URL")!, serviceKey);

  // Qabul qiluvchilar: aniq foydalanuvchi yoki rol bo'yicha hamma.
  let userIds: string[] = [];
  if (n.user_id) {
    userIds = [n.user_id];
  } else if (n.audience) {
    let q = db.from("profiles").select("id").eq("is_blocked", false);
    if (n.audience !== "all") q = q.eq("role", n.audience);
    const { data, error } = await q.limit(10000);
    if (error) return json({ error: error.message }, 500);
    userIds = (data ?? []).map((r) => r.id as string);
  }
  if (userIds.length === 0) return json({ sent: 0 });

  const tokens: string[] = [];
  for (let i = 0; i < userIds.length; i += 500) {
    const { data, error } = await db
      .from("device_tokens")
      .select("token")
      .in("user_id", userIds.slice(i, i + 500));
    if (error) return json({ error: error.message }, 500);
    tokens.push(...(data ?? []).map((r) => r.token as string));
  }
  if (tokens.length === 0) return json({ sent: 0 });

  const bearer = await accessToken(sa);
  const url = `https://fcm.googleapis.com/v1/projects/${sa.project_id}/messages:send`;
  const data = stringify({ ...(n.data ?? {}), notification_id: n.id });
  const dead: string[] = [];
  let sent = 0;

  // FCM v1 bitta so'rovda bitta qurilma; 20 tadan parallel yuboramiz.
  for (let i = 0; i < tokens.length; i += 20) {
    await Promise.all(tokens.slice(i, i + 20).map(async (token) => {
      const res = await fetch(url, {
        method: "POST",
        headers: { Authorization: `Bearer ${bearer}`, "Content-Type": "application/json" },
        body: JSON.stringify({
          message: {
            token,
            notification: { title: n.title, body: n.body },
            data,
            android: { priority: "high", notification: { channel_id: "orders" } },
          },
        }),
      });
      if (res.ok) {
        sent++;
        return;
      }
      const text = await res.text();
      // Ilova o'chirilgan yoki token eskirgan: bazadan olib tashlaymiz.
      if (res.status === 404 || text.includes("UNREGISTERED") || text.includes("INVALID_ARGUMENT")) {
        dead.push(token);
      } else {
        console.error(`FCM xatosi ${res.status}: ${text}`);
      }
    }));
  }

  if (dead.length > 0) await db.from("device_tokens").delete().in("token", dead);
  return json({ sent, removed: dead.length });
});
