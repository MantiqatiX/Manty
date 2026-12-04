import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const canonicalPublicOrigin = "https://mantiqatix.github.io";
const allowedOrigins = new Set([
  canonicalPublicOrigin,
  "https://islamnagy2022-eng.github.io",
  "http://localhost:3000",
  "http://localhost:5173",
  "http://localhost:8080",
  "http://127.0.0.1:3000",
  "http://127.0.0.1:5173",
  "http://127.0.0.1:8080",
]);
const corsHeadersFor = (origin: string | null) => ({
  "Access-Control-Allow-Origin": origin && allowedOrigins.has(origin) ? origin : canonicalPublicOrigin,
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Vary": "Origin",
});
const maxBodyBytes = 20000;

Deno.serve(async (req: Request) => {
  const origin = req.headers.get("Origin");
  const reply = (body: Record<string, unknown>, status = 200) => json(body, status, origin);

  // Reject untrusted browser origins before preflight or authenticated work.
  // Non-browser clients without an Origin header remain supported.
  if (origin && !allowedOrigins.has(origin)) return reply({ error: "origin_not_allowed" }, 403);
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeadersFor(origin) });
  if (req.method !== "POST") return reply({ error: "method_not_allowed" }, 405);

  const contentLength = Number(req.headers.get("Content-Length") || 0);
  if (Number.isFinite(contentLength) && contentLength > maxBodyBytes) return reply({ error: "payload_too_large" }, 413);

  const token = req.headers.get("Authorization")?.replace(/^Bearer\s+/i, "");
  if (!token) return reply({ error: "missing_authorization" }, 401);

  const url = Deno.env.get("SUPABASE_URL");
  const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  if (!url || !serviceKey) return reply({ error: "server_configuration_error" }, 500);

  const admin = createClient(url, serviceKey, { auth: { autoRefreshToken: false, persistSession: false } });
  const { data, error } = await admin.auth.getUser(token);
  const actor = data.user;
  if (error || !actor || actor.is_anonymous) return reply({ error: "unauthorized" }, 401);

  let body: Record<string, unknown>;
  try {
    const raw = await readLimitedText(req, maxBodyBytes);
    if (raw === null) return reply({ error: "payload_too_large" }, 413);
    body = JSON.parse(raw);
  } catch {
    return reply({ error: "invalid_json" }, 400);
  }
  if (!body || Array.isArray(body) || typeof body !== "object") return reply({ error: "invalid_body" }, 400);

  const requestedBusinessId = String(body.business_id || "").trim() || null;
  const title = String(body.title || "").trim();
  const description = String(body.description || "").trim();
  const serviceArea = String(body.service_area || "").trim();
  const budgetMin = Number(body.budget_min || 0);
  const budgetMax = Number(body.budget_max || 0);
  const requiredServices = Array.isArray(body.required_services)
    ? body.required_services.map(x => String(x || "").trim()).filter(Boolean)
    : [];

  if (!title || title.length > 200) return reply({ error: "invalid_title" }, 400);
  if (!description || description.length > 5000) return reply({ error: "invalid_description" }, 400);
  if (serviceArea.length > 200) return reply({ error: "invalid_service_area" }, 400);
  if (requiredServices.length > 10 || requiredServices.some(x => x.length > 80)) return reply({ error: "invalid_required_services" }, 400);
  if (!Number.isFinite(budgetMin) || !Number.isFinite(budgetMax) || budgetMin < 0 || budgetMax < budgetMin || budgetMax > 1000000000) {
    return reply({ error: "invalid_budget" }, 400);
  }

  const { data: memberships, error: membershipError } = await admin
    .from("user_memberships")
    .select("business_id")
    .eq("user_id", actor.id)
    .eq("status", "ACTIVE")
    .limit(50);
  if (membershipError) return reply({ error: "membership_lookup_failed" }, 500);

  const businessIds = [...new Set((memberships || []).map(x => x.business_id).filter(Boolean))];
  if (requestedBusinessId && !businessIds.includes(requestedBusinessId)) {
    return reply({ error: "business_not_authorized" }, 403);
  }
  if (businessIds.length > 1 && !requestedBusinessId) {
    return reply({ error: "business_selection_required" }, 400);
  }
  const businessId = requestedBusinessId || businessIds[0] || null;
  if (businessId) {
    const { data: business, error: businessError } = await admin
      .from("businesses")
      .select("id,status")
      .eq("id", businessId)
      .maybeSingle();
    if (businessError) return reply({ error: "business_lookup_failed" }, 500);
    if (!business || String(business.status || "").toUpperCase() !== "ACTIVE") {
      return reply({ error: "business_not_active" }, 403);
    }
  }
  const lead = {
    id: crypto.randomUUID(),
    requester_user_id: actor.id,
    requester_business_id: businessId,
    title,
    description,
    budget_min: budgetMin,
    budget_max: budgetMax,
    currency: "EGP",
    required_services: requiredServices,
    service_area: serviceArea,
    status: "OPEN",
    source: "PLATFORM",
  };

  const { data: created, error: insertError } = await admin
    .from("marketing_leads")
    .insert(lead)
    .select("id,title,status,source,created_at")
    .single();

  if (insertError) return reply({ error: "lead_creation_failed" }, 500);
  return reply({ ok: true, lead: created });
});

async function readLimitedText(req: Request, maxBytes: number): Promise<string | null> {
  if (!req.body) return "";
  const reader = req.body.getReader();
  const chunks: Uint8Array[] = [];
  let totalBytes = 0;

  try {
    while (true) {
      const { done, value } = await reader.read();
      if (done) break;
      if (!value) continue;
      totalBytes += value.byteLength;
      if (totalBytes > maxBytes) {
        try { await reader.cancel(); } catch { /* The request may already be closed. */ }
        return null;
      }
      chunks.push(value);
    }
  } finally {
    reader.releaseLock();
  }

  const bytes = new Uint8Array(totalBytes);
  let offset = 0;
  for (const chunk of chunks) {
    bytes.set(chunk, offset);
    offset += chunk.byteLength;
  }
  return new TextDecoder().decode(bytes);
}

function json(body: Record<string, unknown>, status = 200, origin: string | null = null) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeadersFor(origin), "Content-Type": "application/json" },
  });
}
