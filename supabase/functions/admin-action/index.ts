// BetaKilit — Supabase Edge Function: admin-action
//
// Görevler:
// - Yalnızca `users.role = 'admin'` doğrulanmış Bearer JWT ile çalışır.
// - Desteklenen aksiyonlar:
//   1. `adjust_points`: hedef kullanıcıya manuel puan ekle/düş + `points_ledger` kaydı
//   2. `set_discover_bonus`: hedef kullanıcıya `discover_multiplier` (1.0..3.0),
//      `discover_bonus_daily_cap` (0..6) ve `discover_bonus_expires_at` tanımla;
//      `sendNotification: true` ise `send-push` fonksiyonunu tetikle
//   3. `moderate_report`: içerik şikâyetini çöz/reddet
//   4. `toggle_listing`: ilanı veya Keşfet uygulamasını yayından kaldır / aktif et
//   5. `update_app_config`: `app_config` sürüm bilgilerini güncelle
// - Her işlemi `public.admin_audit_logs` tablosuna kaydeder.
//
// Gerekli Supabase Secrets:
//   - SUPABASE_URL
//   - SUPABASE_SERVICE_ROLE_KEY
//   - INTERNAL_CRON_SECRET (set_discover_bonus -> send-push iç çağrısı için)

import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const CORS_HEADERS = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

function jsonResponse(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...CORS_HEADERS, "Content-Type": "application/json" },
  });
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

  if (!supabaseUrl || !serviceRoleKey) {
    return jsonResponse({ error: "Supabase environment is not configured" }, 500);
  }

  const adminClient = createClient(supabaseUrl, serviceRoleKey, {
    auth: { persistSession: false, autoRefreshToken: false },
  });

  // 1) Admin JWT doğrulama
  const authHeader = req.headers.get("authorization") ?? "";
  const jwt = authHeader.startsWith("Bearer ") ? authHeader.slice(7).trim() : "";
  if (!jwt) {
    return jsonResponse({ error: "Missing Bearer token" }, 401);
  }

  const { data: authData, error: authErr } = await adminClient.auth.getUser(jwt);
  if (authErr || !authData?.user?.id) {
    return jsonResponse({ error: "Invalid token" }, 401);
  }
  const adminId = authData.user.id;

  const { data: adminProfile } = await adminClient
    .from("users")
    .select("role")
    .eq("id", adminId)
    .maybeSingle();

  if (adminProfile?.role !== "admin") {
    return jsonResponse({ error: "Forbidden: admin role required" }, 403);
  }

  let body: Record<string, unknown>;
  try {
    body = (await req.json()) as Record<string, unknown>;
  } catch {
    return jsonResponse({ error: "Invalid JSON body" }, 400);
  }

  const action = String(body.action ?? "");

  // Yardımcı: her başarılı işlemde denetim kaydı yaz
  async function writeAudit(
    actionName: string,
    targetUserId: string | null,
    payload: Record<string, unknown>,
  ) {
    await adminClient.from("admin_audit_logs").insert({
      admin_id: adminId,
      action: actionName,
      target_user_id: targetUserId,
      payload,
    });
  }

  // 2) Aksiyon yönlendirmesi
  if (action === "adjust_points") {
    const targetUserId = String(body.user_id ?? "");
    const delta = Number(body.delta_points ?? 0);
    const reason = String(body.reason ?? "admin_adjustment").trim() || "admin_adjustment";

    if (!targetUserId || !Number.isInteger(delta) || delta === 0) {
      return jsonResponse({ error: "Valid user_id and non-zero integer delta_points required" }, 400);
    }

    const { data: targetUser, error: uErr } = await adminClient
      .from("users")
      .select("available_points")
      .eq("id", targetUserId)
      .maybeSingle();
    if (uErr || !targetUser) {
      return jsonResponse({ error: "Target user not found" }, 404);
    }

    const nextBalance = Math.max(0, Number(targetUser.available_points ?? 0) + delta);
    const appliedDelta = nextBalance - Number(targetUser.available_points ?? 0);

    const { error: updErr } = await adminClient
      .from("users")
      .update({ available_points: nextBalance })
      .eq("id", targetUserId);
    if (updErr) return jsonResponse({ error: updErr.message }, 500);

    await adminClient.from("points_ledger").insert({
      user_id: targetUserId,
      session_id: null,
      delta_available: appliedDelta,
      delta_locked: 0,
      reason: `admin:${reason}`,
    });

    await writeAudit("adjust_points", targetUserId, {
      requested_delta: delta,
      applied_delta: appliedDelta,
      new_balance: nextBalance,
      reason,
    });

    return jsonResponse({ ok: true, user_id: targetUserId, new_balance: nextBalance });
  }

  if (action === "set_discover_bonus") {
    const targetUserId = String(body.user_id ?? "");
    const multiplier = Number(body.discover_multiplier ?? 1.0);
    const dailyCap = Number(body.discover_bonus_daily_cap ?? 6);
    const expiresAt = body.discover_bonus_expires_at
      ? String(body.discover_bonus_expires_at)
      : null;
    const sendNotification = body.sendNotification === true;

    if (!targetUserId || Number.isNaN(multiplier) || multiplier < 1.0 || multiplier > 3.0) {
      return jsonResponse({ error: "discover_multiplier must be between 1.0 and 3.0" }, 400);
    }
    if (!Number.isInteger(dailyCap) || dailyCap < 0 || dailyCap > 6) {
      return jsonResponse({ error: "discover_bonus_daily_cap must be between 0 and 6" }, 400);
    }

    const { error: updErr } = await adminClient
      .from("users")
      .update({
        discover_multiplier: Number(multiplier.toFixed(2)),
        discover_bonus_daily_cap: dailyCap,
        discover_bonus_expires_at: expiresAt,
      })
      .eq("id", targetUserId);
    if (updErr) return jsonResponse({ error: updErr.message }, 500);

    let pushResult: unknown = null;
    if (sendNotification) {
      const title =
        String(body.notification_title ?? "").trim() ||
        `Sana özel ${multiplier.toFixed(1)}x Keşfet bonusu aktif!`;
      const msgBody =
        String(body.notification_body ?? "").trim() ||
        `Keşfet uygulamalarını deneyerek günlük ${dailyCap} uygulamaya kadar ${Math.round(
          15 * multiplier,
        )} Puan kazanabilirsin.`;

      const pushHeaders: Record<string, string> = {
        "Content-Type": "application/json",
      };
      if (cronSecret) {
        pushHeaders["x-internal-cron-secret"] = cronSecret;
      } else {
        pushHeaders["Authorization"] = `Bearer ${jwt}`;
      }

      const pushResp = await fetch(`${supabaseUrl}/functions/v1/send-push`, {
        method: "POST",
        headers: pushHeaders,
        body: JSON.stringify({
          target: "single_user",
          user_id: targetUserId,
          channel: "campaign",
          title,
          body: msgBody,
          route: "discover",
          data: {
            multiplier: String(multiplier),
            daily_cap: String(dailyCap),
          },
        }),
      });
      pushResult = await pushResp.json().catch(() => ({ status: pushResp.status }));
    }

    await writeAudit("set_discover_bonus", targetUserId, {
      discover_multiplier: multiplier,
      discover_bonus_daily_cap: dailyCap,
      discover_bonus_expires_at: expiresAt,
      send_notification: sendNotification,
    });

    return jsonResponse({
      ok: true,
      user_id: targetUserId,
      discover_multiplier: multiplier,
      discover_bonus_daily_cap: dailyCap,
      discover_bonus_expires_at: expiresAt,
      push_result: pushResult,
    });
  }

  if (action === "moderate_report") {
    const reportId = String(body.report_id ?? "");
    const status = String(body.status ?? "resolved");
    if (!reportId || !["resolved", "dismissed", "reviewed"].includes(status)) {
      return jsonResponse({ error: "Valid report_id and status required" }, 400);
    }

    const { error: updErr } = await adminClient
      .from("content_reports")
      .update({ status })
      .eq("id", reportId);
    if (updErr) return jsonResponse({ error: updErr.message }, 500);

    await writeAudit("moderate_report", null, { report_id: reportId, status });
    return jsonResponse({ ok: true, report_id: reportId, status });
  }

  if (action === "toggle_listing") {
    const table = body.table === "discover_apps" ? "discover_apps" : "listings";
    const id = String(body.id ?? "");
    const active = body.is_active === true;
    if (!id) {
      return jsonResponse({ error: "id is required" }, 400);
    }

    const patch = table === "discover_apps" ? { is_active: active } : { is_paused: !active };
    const { error: updErr } = await adminClient.from(table).update(patch).eq("id", id);
    if (updErr) return jsonResponse({ error: updErr.message }, 500);

    await writeAudit("toggle_listing", null, { table, id, is_active: active });
    return jsonResponse({ ok: true, table, id, is_active: active });
  }

  if (action === "update_app_config") {
    const latestVersion = String(body.latest_version ?? "").trim();
    const minSupported = String(body.min_supported_version ?? "").trim();
    const releaseNotes = String(body.release_notes ?? "").trim();
    const updateUrl = String(body.update_url ?? "").trim();

    if (!latestVersion || !minSupported) {
      return jsonResponse({ error: "latest_version and min_supported_version are required" }, 400);
    }

    const { error: updErr } = await adminClient.from("app_config").upsert({
      id: 1,
      latest_version: latestVersion,
      min_supported_version: minSupported,
      release_notes: releaseNotes,
      update_url: updateUrl,
      updated_at: new Date().toISOString(),
    });
    if (updErr) return jsonResponse({ error: updErr.message }, 500);

    await writeAudit("update_app_config", null, {
      latest_version: latestVersion,
      min_supported_version: minSupported,
      update_url: updateUrl,
    });

    return jsonResponse({
      ok: true,
      latest_version: latestVersion,
      min_supported_version: minSupported,
    });
  }

  return jsonResponse({ error: `Unsupported admin action: ${action}` }, 400);
});
