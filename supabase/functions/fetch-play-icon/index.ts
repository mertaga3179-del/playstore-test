// BetaKilit — Google Play Store Gerçek Uygulama İkonu Çekici (Supabase Edge Function)
//
// SSRF Koruması:
// - Yalnızca katı Android paket adı regex'ine uyan `id` veya
//   `https://play.google.com/store/apps/details?id=<pkg>` girdisini kabul eder.
// - İstemciden gelen keyfi URL'lere istek atmaz; yalnızca sabit Play Store
//   adresini çağırır.
// - Sayfadan çıkarılan `og:image` bağlantısının kesinlikle `https://` ve
//   `play-lh.googleusercontent.com` host'una ait olduğunu doğrular.

const PACKAGE_NAME_REGEX = /^[a-zA-Z][a-zA-Z0-9_]*(\.[a-zA-Z0-9_]+)+$/;
const ALLOWED_ICON_HOST = "play-lh.googleusercontent.com";

const CORS_HEADERS = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "GET, POST, OPTIONS",
  "Content-Type": "application/json; charset=utf-8",
};

function jsonResponse(body: Record<string, unknown>, status: number): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: CORS_HEADERS,
  });
}

function extractValidatedPackageName(input: {
  id?: string | null;
  url?: string | null;
}): string | null {
  let candidate = input.id?.trim() ?? "";

  if (!candidate && input.url) {
    try {
      const parsed = new URL(input.url.trim());
      if (
        parsed.protocol !== "https:" ||
        parsed.hostname !== "play.google.com" ||
        parsed.pathname !== "/store/apps/details"
      ) {
        return null;
      }
      candidate = parsed.searchParams.get("id")?.trim() ?? "";
    } catch {
      return null;
    }
  }

  if (
    !candidate ||
    candidate.length > 150 ||
    candidate.toLowerCase().startsWith("com.example.") ||
    !PACKAGE_NAME_REGEX.test(candidate)
  ) {
    return null;
  }
  return candidate;
}

function extractVerifiedPlayIconUrl(html: string): string | null {
  const match = html.match(
    /<meta[^>]+property=["']og:image["'][^>]+content=["']([^"']+)["']|<meta[^>]+content=["']([^"']+)["'][^>]+property=["']og:image["']/i,
  );
  const rawUrl = (match?.[1] ?? match?.[2] ?? "").trim();
  if (!rawUrl) return null;

  try {
    const parsed = new URL(rawUrl);
    if (
      parsed.protocol !== "https:" ||
      parsed.hostname !== ALLOWED_ICON_HOST
    ) {
      return null;
    }
    return parsed.toString();
  } catch {
    return null;
  }
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: CORS_HEADERS });
  }

  if (req.method !== "GET" && req.method !== "POST") {
    return jsonResponse({ iconUrl: null, error: "method_not_allowed" }, 405);
  }

  let idParam: string | null = null;
  let urlParam: string | null = null;

  if (req.method === "GET") {
    const reqUrl = new URL(req.url);
    idParam = reqUrl.searchParams.get("id");
    urlParam = reqUrl.searchParams.get("url");
  } else {
    try {
      const payload = (await req.json()) as {
        id?: string;
        packageName?: string;
        url?: string;
      };
      idParam = payload.id ?? payload.packageName ?? null;
      urlParam = payload.url ?? null;
    } catch {
      return jsonResponse({ iconUrl: null, error: "invalid_json" }, 400);
    }
  }

  const packageName = extractValidatedPackageName({
    id: idParam,
    url: urlParam,
  });
  if (!packageName) {
    return jsonResponse({ iconUrl: null, error: "invalid_package_or_url" }, 400);
  }

  // Sabit Play Store şablonu: keyfi host veya path yönlendirmesi engellenir.
  const targetUrl =
    `https://play.google.com/store/apps/details?id=${encodeURIComponent(packageName)}&hl=en`;

  try {
    const controller = new AbortController();
    const timeoutId = setTimeout(() => controller.abort(), 8000);
    const upstream = await fetch(targetUrl, {
      method: "GET",
      redirect: "follow",
      signal: controller.signal,
      headers: {
        "User-Agent":
          "Mozilla/5.0 (Linux; Android 14) AppleWebKit/537.36 Chrome/126.0 Mobile Safari/537.36",
        "Accept-Language": "en-US,en;q=0.9",
      },
    });
    clearTimeout(timeoutId);

    if (!upstream.ok) {
      return jsonResponse({ iconUrl: null, error: "app_not_found" }, 404);
    }

    const html = await upstream.text();
    const iconUrl = extractVerifiedPlayIconUrl(html);
    if (!iconUrl) {
      return jsonResponse({ iconUrl: null, error: "icon_not_found" }, 404);
    }

    return jsonResponse({ iconUrl }, 200);
  } catch {
    return jsonResponse({ iconUrl: null, error: "upstream_unavailable" }, 502);
  }
});
