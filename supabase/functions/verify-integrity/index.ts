// Supabase Edge Function — Google Play Integrity doğrulama şablonu
// Çalışma ortamı: Deno (Supabase Edge Functions)
// DİKKAT: Gerçek anahtar/şifre bu dosyaya yazılmaz; yalnızca ortam değişkeninden okunur.

interface VerifyRequest {
  integrityToken: string;
  nonce: string;
  deviceHash: string;
}

interface PlayIntegrityPayload {
  requestDetails?: {
    requestPackageName?: string;
    nonce?: string;
    timestampMillis?: string;
  };
  deviceIntegrity?: {
    deviceRecognitionVerdict?: string[];
  };
  appIntegrity?: {
    appRecognitionVerdict?: string;
  };
}

function jsonResponse(body: Record<string, unknown>, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { "Content-Type": "application/json" },
  });
}

Deno.serve(async (req: Request): Promise<Response> => {
  if (req.method !== "POST") {
    return jsonResponse({ ok: false, error: "method_not_allowed" }, 405);
  }

  // Tüm gizli değerler yalnızca ortam değişkeninden okunur.
  const packageName = Deno.env.get("GOOGLE_PLAY_PACKAGE_NAME");
  const serviceAccountJson = Deno.env.get("GOOGLE_SERVICE_ACCOUNT_JSON");
  const supabaseUrl = Deno.env.get("SUPABASE_URL");
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");

  // TODO(Google Cloud / Play Console):
  // 1. Google Cloud Console'da Play Integrity API'yi etkinleştirin ve Play Console projenize bağlayın.
  // 2. Service Account JSON anahtarını `supabase secrets set GOOGLE_SERVICE_ACCOUNT_JSON=...` ile tanımlayın.
  // 3. Uygulama paket adını `supabase secrets set GOOGLE_PLAY_PACKAGE_NAME=com.betakilit.betakilit` ile tanımlayın.
  if (!packageName || !serviceAccountJson || !supabaseUrl || !serviceRoleKey) {
    return jsonResponse(
      {
        ok: false,
        error: "missing_server_configuration",
        hint: "Configure GOOGLE_PLAY_PACKAGE_NAME, GOOGLE_SERVICE_ACCOUNT_JSON, SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY",
      },
      500,
    );
  }

  let body: VerifyRequest;
  try {
    body = await req.json();
  } catch {
    return jsonResponse({ ok: false, error: "invalid_json" }, 400);
  }

  if (!body.integrityToken || !body.nonce || !body.deviceHash) {
    return jsonResponse({ ok: false, error: "missing_required_fields" }, 400);
  }

  // TODO(Google Cloud OAuth2):
  // Service Account JSON (RS256 JWT -> https://oauth2.googleapis.com/token) ile
  // `https://www.googleapis.com/auth/playintegrity` scope'lu access token üretin
  // ve aşağıda Google Play Integrity API'ye gönderin:
  // POST https://playintegrity.googleapis.com/v1/${packageName}:decodeIntegrityToken
  // Body: { integrity_token: body.integrityToken }
  const googleAccessToken = Deno.env.get("GOOGLE_INTEGRITY_ACCESS_TOKEN");
  if (!googleAccessToken) {
    return jsonResponse(
      {
        ok: false,
        error: "oauth_not_configured",
        todo: "Exchange GOOGLE_SERVICE_ACCOUNT_JSON for an OAuth2 access token before calling decodeIntegrityToken.",
      },
      501,
    );
  }

  const googleRes = await fetch(
    `https://playintegrity.googleapis.com/v1/${encodeURIComponent(packageName)}:decodeIntegrityToken`,
    {
      method: "POST",
      headers: {
        Authorization: `Bearer ${googleAccessToken}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify({ integrity_token: body.integrityToken }),
    },
  );

  if (!googleRes.ok) {
    return jsonResponse({ ok: false, error: "play_integrity_api_error" }, 502);
  }

  const decoded = (await googleRes.json()) as {
    tokenPayloadExternal?: PlayIntegrityPayload;
  };
  const payload = decoded.tokenPayloadExternal;
  const verdicts = payload?.deviceIntegrity?.deviceRecognitionVerdict ?? [];

  const packageMatches =
    payload?.requestDetails?.requestPackageName === packageName;
  const nonceMatches = payload?.requestDetails?.nonce === body.nonce;
  const meetsDeviceIntegrity = verdicts.includes("MEETS_DEVICE_INTEGRITY");

  if (!packageMatches || !nonceMatches || !meetsDeviceIntegrity) {
    return jsonResponse(
      {
        ok: false,
        meetsDeviceIntegrity,
        error: "integrity_check_failed",
      },
      403,
    );
  }

  // TODO(Supabase Device Lock):
  // `supabaseUrl` + `serviceRoleKey` kullanarak `public.users.device_hash` alanını kontrol edin:
  // Aynı `device_hash` başka bir aktif kullanıcıya bağlıysa 409 Conflict dönün (1 fiziksel cihaz = 1 aktif testçi).

  return jsonResponse({
    ok: true,
    meetsDeviceIntegrity: true,
    deviceHash: body.deviceHash,
    verifiedAtUtc: new Date().toISOString(),
  });
});
