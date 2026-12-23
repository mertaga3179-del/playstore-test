// Supabase Edge Function — Kalıcı Hesap Silme (Play Store Veri Güvenliği Uyumu)
// Çalışma ortamı: Deno (Supabase Edge Functions)
//
// Akış:
// 1. Authorization: Bearer <JWT> doğrulaması (`supabaseUser.auth.getUser()`)
// 2. Kullanıcı yetkisiyle `delete_my_account()` RPC'sini çalıştırıp uygulama verilerini temizler
// 3. `SUPABASE_SERVICE_ROLE_KEY` ile `supabaseAdmin.auth.admin.deleteUser(user.id)` çalıştırır
//
// DİKKAT: Hiçbir gizli anahtar koda yazılmaz; yalnızca ortam değişkenlerinden okunur.

import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

function jsonResponse(body: Record<string, unknown>, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

Deno.serve(async (req: Request): Promise<Response> => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }
  if (req.method !== "POST") {
    return jsonResponse({ ok: false, error: "method_not_allowed" }, 405);
  }

  const supabaseUrl = Deno.env.get("SUPABASE_URL");
  const supabaseAnonKey = Deno.env.get("SUPABASE_ANON_KEY");
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");

  if (!supabaseUrl || !supabaseAnonKey || !serviceRoleKey) {
    return jsonResponse(
      {
        ok: false,
        error: "missing_server_configuration",
        hint: "Configure SUPABASE_URL, SUPABASE_ANON_KEY, and SUPABASE_SERVICE_ROLE_KEY",
      },
      500,
    );
  }

  const authHeader = req.headers.get("Authorization") ?? "";
  if (!authHeader.toLowerCase().startsWith("bearer ")) {
    return jsonResponse({ ok: false, error: "missing_bearer_token" }, 401);
  }

  // 1) Kullanıcı JWT doğrulaması
  const supabaseUser = createClient(supabaseUrl, supabaseAnonKey, {
    global: { headers: { Authorization: authHeader } },
    auth: { persistSession: false, autoRefreshToken: false },
  });

  const { data: userData, error: userErr } = await supabaseUser.auth.getUser();
  if (userErr || !userData?.user) {
    return jsonResponse({ ok: false, error: "unauthorized" }, 401);
  }

  const userId = userData.user.id;

  // 2) Uygulama tablolarını ve aktif slotları çağıran kullanıcının yetkisiyle temizle
  const { data: rpcData, error: rpcErr } = await supabaseUser.rpc("delete_my_account");
  if (rpcErr) {
    return jsonResponse(
      { ok: false, error: "delete_my_account_rpc_failed", detail: rpcErr.message },
      500,
    );
  }

  // 3) auth.users kaydını service_role ile kalıcı olarak sil
  const supabaseAdmin = createClient(supabaseUrl, serviceRoleKey, {
    auth: { persistSession: false, autoRefreshToken: false },
  });

  const { error: deleteErr } = await supabaseAdmin.auth.admin.deleteUser(userId);
  if (deleteErr) {
    return jsonResponse(
      { ok: false, error: "auth_admin_delete_failed", detail: deleteErr.message },
      500,
    );
  }

  return jsonResponse({
    ok: true,
    deletedUserId: userId,
    rpcResult: rpcData ?? null,
    deletedAtUtc: new Date().toISOString(),
  });
});
