// BetaKilit — Supabase Edge Function: send-push
//
// Görevler:
// - Yalnızca `role = 'admin'` Bearer JWT veya `x-internal-cron-secret` başlığıyla çağrılabilir.
// - Hedefleme:
//   * `single_user`: belirli `user_id`
//   * `all`: tüm kullanıcılar
//   * `active_group`: kurulum/aktif kapalı beta grubundaki üyeler
//   * `app_version_lt`: belirtilen `version` değerinden düşük sürümlü token sahipleri
// - Her eşleşen kullanıcı için önce `public.notifications` tablosuna uygulama içi kayıt yazar.
// - Kullanıcının `notification_preferences` kanal tercihi açıksa, `FIREBASE_SERVICE_ACCOUNT_JSON`
//   üzerinden RS256 OAuth2 token üretip FCM HTTP v1 API ile sistem bildirimi gönderir.
// - FCM `UNREGISTERED` dönen geçersiz token'ları `public.push_tokens` tablosundan otomatik siler.
//
// Gerekli Supabase Secrets:
//   - SUPABASE_URL
//   - SUPABASE_SERVICE_ROLE_KEY
//   - FIREBASE_SERVICE_ACCOUNT_JSON (Google Cloud Service Account JSON; Firebase Messaging yetkili)
//   - INTERNAL_CRON_SECRET (isteğe bağlı, zamanlanmış hatırlatıcılar için)

import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

type TargetType = "single_user" | "all" | "active_group" | "app_version_lt";
type ChannelType = "group" | "update" | "campaign";

interface SendPushRequest {
  target: TargetType;
  user_id?: string;
  version?: string;
  channel: ChannelType;
  title: string;
  body: string;
  route?: string;
  data?: Record<string, string>;
}

interface ServiceAccount {
  client_email: string;
  private_key: string;
  project_id: string;
  token_uri?: string;
}

const CHANNEL_IDS: Record<ChannelType, string> = {
  group: "betakilit_group",
  update: "betakilit_update",
  campaign: "betakilit_campaign",
};

const PREF_COLUMNS: Record<ChannelType, string> = {
  group: "group_reminders",
  update: "app_updates",
  campaign: "campaigns",
};

const CORS_HEADERS = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type, x-internal-cron-secret",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

function jsonResponse(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...CORS_HEADERS, "Content-Type": "application/json" },
  });
}

function compareSemVer(a: string, b: string): number {
  const pa = a.split("+")[0].split("-")[0].split(".").map((x) => parseInt(x, 10) || 0);
  const pb = b.split("+")[0].split("-")[0].split(".").map((x) => parseInt(x, 10) || 0);
  const len = Math.max(pa.length, pb.length, 3);
  for (let i = 0; i < len; i++) {
    const va = pa[i] ?? 0;
    const vb = pb[i] ?? 0;
    if (va !== vb) return va < vb ? -1 : 1;
  }
  return 0;
}

function base64UrlEncode(input: Uint8Array | string): string {
  const bytes = typeof input === "string" ? new TextEncoder().encode(input) : input;
  let binary = "";
  for (let i = 0; i < bytes.length; i++) {
    binary += String.fromCharCode(bytes[i]);
  }
  return btoa(binary).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
}

function pemToArrayBuffer(pem: string): ArrayBuffer {
  const clean = pem
    .replace(/-----BEGIN PRIVATE KEY-----/g, "")
    .replace(/-----END PRIVATE KEY-----/g, "")
    .replace(/\s+/g, "");
  const binary = atob(clean);
  const bytes = new Uint8Array(binary.length);
  for (let i = 0; i < binary.length; i++) {
    bytes[i] = binary.charCodeAt(i);
  }
  return bytes.buffer;
}

async function getGoogleAccessToken(sa: ServiceAccount): Promise<string> {
  const now = Math.floor(Date.now() / 1000);
  const tokenUri = sa.token_uri || "https://oauth2.googleapis.com/token";

  const header = base64UrlEncode(JSON.stringify({ alg: "RS256", typ: "JWT" }));
  const claimSet = base64UrlEncode(
    JSON.stringify({
      iss: sa.client_email,
      scope: "https://www.googleapis.com/auth/firebase.messaging",
      aud: tokenUri,
      iat: now,
      exp: now + 3600,
    }),
  );

  const signingInput = `${header}.${claimSet}`;
  const key = await crypto.subtle.importKey(
    "pkcs8",
    pemToArrayBuffer(sa.private_key),
    { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
    false,
    ["sign"],
  );
  const sigBuf = await crypto.subtle.sign(
    "RSASSA-PKCS1-v1_5",
    key,
    new TextEncoder().encode(signingInput),
  );
  const assertion = `${signingInput}.${base64UrlEncode(new Uint8Array(sigBuf))}`;

  const tokenResp = await fetch(tokenUri, {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({
      grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
      assertion,
    }),
  });
  if (!tokenResp.ok) {
    throw new Error(`OAuth2 token request failed (${tokenResp.status})`);
  }
  const tokenJson = (await tokenResp.json()) as { access_token?: string };
  if (!tokenJson.access_token) {
    throw new Error("Missing access_token in Google OAuth2 response");
  }
  return tokenJson.access_token;
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: CORS_HEADERS });
  }
  if (req.method !== "POST") {
    return jsonResponse({ error: "Method not allowed" }, 405);
  }

  const supabaseUrl = Deno.env.get("SUPABASE_URL") ?? "";
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "";
  const cronSecret = Deno.env.get("INTERNAL_CRON_SECRET") ?? "";
  const firebaseSaRaw = Deno.env.get("FIREBASE_SERVICE_ACCOUNT_JSON") ?? "";

  if (!supabaseUrl || !serviceRoleKey) {
    return jsonResponse({ error: "Supabase environment is not configured" }, 500);
  }

  const adminClient = createClient(supabaseUrl, serviceRoleKey, {
    auth: { persistSession: false, autoRefreshToken: false },
  });

  // 1) Yetki kontrolü: INTERNAL_CRON_SECRET veya `role = 'admin'` Bearer JWT
  const headerCron = req.headers.get("x-internal-cron-secret") ?? "";
  let authorized = false;

  if (cronSecret && headerCron && headerCron === cronSecret) {
    authorized = true;
  } else {
    const authHeader = req.headers.get("authorization") ?? "";
    const jwt = authHeader.startsWith("Bearer ") ? authHeader.slice(7).trim() : "";
    if (jwt) {
      const { data: userData, error: userErr } = await adminClient.auth.getUser(jwt);
      if (!userErr && userData?.user?.id) {
        const { data: profile } = await adminClient
          .from("users")
          .select("role")
          .eq("id", userData.user.id)
          .maybeSingle();
        if (profile?.role === "admin") {
          authorized = true;
        }
      }
    }
  }

  if (!authorized) {
    return jsonResponse({ error: "Forbidden: admin role or cron secret required" }, 403);
  }

  // 2) İstek gövdesini doğrula
  let payload: SendPushRequest;
  try {
    payload = (await req.json()) as SendPushRequest;
  } catch {
    return jsonResponse({ error: "Invalid JSON payload" }, 400);
  }

  const channel: ChannelType = payload.channel;
  if (!["group", "update", "campaign"].includes(channel)) {
    return jsonResponse({ error: "Invalid channel (group | update | campaign)" }, 400);
  }
  const title = (payload.title ?? "").trim();
  const body = (payload.body ?? "").trim();
  if (!title || !body) {
    return jsonResponse({ error: "title and body are required" }, 400);
  }
  const route = (payload.route ?? "discover").trim() || "discover";
  const extraData: Record<string, string> = {};
  if (payload.data) {
    for (const [k, v] of Object.entries(payload.data)) {
      extraData[k] = String(v);
    }
  }

  // 3) Hedef kullanıcıları çöz
  const userIds = new Set<string>();
  const versionFilteredTokens: Array<{ user_id: string; fcm_token: string }> = [];

  if (payload.target === "single_user") {
    if (!payload.user_id) {
      return jsonResponse({ error: "user_id is required for single_user target" }, 400);
    }
    userIds.add(payload.user_id);
  } else if (payload.target === "all") {
    const { data: rows, error } = await adminClient.from("users").select("id");
    if (error) return jsonResponse({ error: error.message }, 500);
    for (const row of rows ?? []) userIds.add(row.id as string);
  } else if (payload.target === "active_group") {
    const { data: groups } = await adminClient
      .from("beta_groups")
      .select("id")
      .in("status", ["setup", "active"]);
    const groupIds = (groups ?? []).map((g) => g.id as string);
    if (groupIds.length > 0) {
      const { data: members } = await adminClient
        .from("group_members")
        .select("user_id")
        .in("group_id", groupIds)
        .eq("status", "active");
      for (const m of members ?? []) userIds.add(m.user_id as string);
    }
  } else if (payload.target === "app_version_lt") {
    if (!payload.version) {
      return jsonResponse({ error: "version is required for app_version_lt target" }, 400);
    }
    const { data: tokenRows, error } = await adminClient
      .from("push_tokens")
      .select("user_id, fcm_token, app_version");
    if (error) return jsonResponse({ error: error.message }, 500);
    for (const row of tokenRows ?? []) {
      if (compareSemVer(String(row.app_version ?? "0.0.0"), payload.version) < 0) {
        userIds.add(row.user_id as string);
        versionFilteredTokens.push({
          user_id: row.user_id as string,
          fcm_token: row.fcm_token as string,
        });
      }
    }
  } else {
    return jsonResponse({ error: "Invalid target" }, 400);
  }

  const matchedUsers = Array.from(userIds);
  if (matchedUsers.length === 0) {
    return jsonResponse({
      ok: true,
      matched_users: 0,
      in_app_inserted: 0,
      fcm_sent: 0,
      fcm_removed_tokens: 0,
    });
  }

  // 4) Uygulama içi bildirim kutusuna (`public.notifications`) toplu kayıt
  const notifRows = matchedUsers.map((uid) => ({
    user_id: uid,
    channel,
    title,
    body,
    route,
    data: extraData,
    is_read: false,
  }));

  const { error: insertErr } = await adminClient.from("notifications").insert(notifRows);
  if (insertErr) {
    return jsonResponse({ error: `notifications insert failed: ${insertErr.message}` }, 500);
  }

  // 5) Kanal tercihini kontrol et (varsayılan true)
  const prefCol = PREF_COLUMNS[channel];
  const { data: prefRows } = await adminClient
    .from("notification_preferences")
    .select(`user_id, ${prefCol}`)
    .in("user_id", matchedUsers);

  const disabledUsers = new Set<string>();
  for (const row of prefRows ?? []) {
    const val = (row as Record<string, unknown>)[prefCol];
    if (val === false) {
      disabledUsers.add(String(row.user_id));
    }
  }

  const pushEligibleUsers = matchedUsers.filter((uid) => !disabledUsers.has(uid));

  // 6) FCM gönderimi (FIREBASE_SERVICE_ACCOUNT_JSON tanımlıysa)
  if (!firebaseSaRaw || pushEligibleUsers.length === 0) {
    return jsonResponse({
      ok: true,
      matched_users: matchedUsers.length,
      in_app_inserted: notifRows.length,
      fcm_sent: 0,
      fcm_skipped_reason: !firebaseSaRaw ? "FIREBASE_SERVICE_ACCOUNT_JSON not configured" : "all_opted_out",
      fcm_removed_tokens: 0,
    });
  }

  let serviceAccount: ServiceAccount;
  try {
    serviceAccount = JSON.parse(firebaseSaRaw) as ServiceAccount;
  } catch {
    return jsonResponse({
      ok: true,
      matched_users: matchedUsers.length,
      in_app_inserted: notifRows.length,
      fcm_sent: 0,
      fcm_skipped_reason: "Invalid FIREBASE_SERVICE_ACCOUNT_JSON",
    });
  }

  const tokensToSend =
    payload.target === "app_version_lt"
      ? versionFilteredTokens.filter((t) => !disabledUsers.has(t.user_id))
      : (
          await adminClient
            .from("push_tokens")
            .select("user_id, fcm_token")
            .in("user_id", pushEligibleUsers)
        ).data ?? [];

  if (tokensToSend.length === 0) {
    return jsonResponse({
      ok: true,
      matched_users: matchedUsers.length,
      in_app_inserted: notifRows.length,
      fcm_sent: 0,
      fcm_removed_tokens: 0,
    });
  }

  const accessToken = await getGoogleAccessToken(serviceAccount);
  const fcmEndpoint = `https://fcm.googleapis.com/v1/projects/${serviceAccount.project_id}/messages:send`;
  const channelId = CHANNEL_IDS[channel];

  let sentCount = 0;
  const deadTokens: string[] = [];

  for (const row of tokensToSend) {
    const token = String(row.fcm_token);
    const resp = await fetch(fcmEndpoint, {
      method: "POST",
      headers: {
        Authorization: `Bearer ${accessToken}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify({
        message: {
          token,
          notification: { title, body },
          android: {
            priority: channel === "group" ? "HIGH" : "NORMAL",
            notification: {
              channel_id: channelId,
            },
          },
          data: {
            route,
            channel,
            ...extraData,
          },
        },
      }),
    });

    if (resp.ok) {
      sentCount++;
    } else {
      const errText = await resp.text();
      if (
        resp.status === 404 ||
        errText.includes("UNREGISTERED") ||
        errText.includes("registration-token-not-registered")
      ) {
        deadTokens.push(token);
      }
    }
  }

  if (deadTokens.length > 0) {
    await adminClient.from("push_tokens").delete().in("fcm_token", deadTokens);
  }

  return jsonResponse({
    ok: true,
    matched_users: matchedUsers.length,
    in_app_inserted: notifRows.length,
    fcm_sent: sentCount,
    fcm_removed_tokens: deadTokens.length,
  });
});
