// Invite a friend (docs/V1_4_3_PLAN.md §3.4). Called by the app with the publishable key.
// POST {"action":"code","rc_id"} -> {code, joined, weeks, capped}
// POST {"action":"claim","code","rc_id","device","platform","installed_at"} -> {ok, granted} | {ok:false, reason}
// Rewards are RevenueCat promotional grants of the "kelime_widget_pro" entitlement, one week each,
// stacked on top of the person's current promotional expiry. Secret: REVENUECAT_SECRET_KEY.
import { createClient } from "npm:@supabase/supabase-js@2";

const ALPHABET = "ABCDEFGHJKMNPQRSTUVWXYZ23456789";
const CODE_RE = /^[A-HJKMNP-Z2-9]{6}$/;
const ENTITLEMENT = "kelime_widget_pro";
const WEEK_MS = 7 * 24 * 3600 * 1000;
const CLAIM_WINDOW_MS = 7 * 24 * 3600 * 1000;
const MAX_REWARDS = 10;

const db = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);
const rcKey = Deno.env.get("REVENUECAT_SECRET_KEY") ?? "";

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, apikey, content-type, x-client-info",
};
const json = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), { status, headers: { ...cors, "Content-Type": "application/json" } });

function newCode(): string {
  const bytes = crypto.getRandomValues(new Uint8Array(6));
  return Array.from(bytes, (b) => ALPHABET[b % ALPHABET.length]).join("");
}

function validId(s: unknown, max = 200): s is string {
  return typeof s === "string" && s.length > 0 && s.length <= max;
}

/** Adds one week of promotional Pro on top of the current promotional expiry. */
/** Last RevenueCat result, returned as `grant_info` for diagnosis (no secrets). */
let lastGrant = "";

async function grantWeek(rcId: string): Promise<boolean> {
  if (!rcKey) { lastGrant = "no_key"; return false; }
  const base = `https://api.revenuecat.com/v1/subscribers/${encodeURIComponent(rcId)}`;
  const headers = { Authorization: `Bearer ${rcKey}`, "Content-Type": "application/json" };
  try {
    let start = Date.now();
    const sub = await fetch(base, { headers });
    if (sub.ok) {
      const ent = (await sub.json())?.subscriber?.entitlements?.[ENTITLEMENT];
      const exp = ent?.expires_date ? Date.parse(ent.expires_date) : 0;
      if (String(ent?.product_identifier ?? "").startsWith("rc_promo") && exp > start) start = exp;
    } else {
      lastGrant = `get_${sub.status}`;
    }
    // RevenueCat takes either `duration` or start/end times, not both.
    const res = await fetch(`${base}/entitlements/${ENTITLEMENT}/promotional`, {
      method: "POST",
      headers,
      body: JSON.stringify({ start_time_ms: Date.now(), end_time_ms: start + WEEK_MS }),
    });
    if (!res.ok) {
      const detail = await res.text().catch(() => "");
      lastGrant = `post_${res.status}:${detail.slice(0, 160)}`;
      return false;
    }
    lastGrant = "ok";
    return true;
  } catch (e) {
    lastGrant = `exception:${String(e).slice(0, 120)}`;
    return false;
  }
}

/** Retries rewards that are still pending for this person (as inviter or as friend). */
async function settlePending(rcId: string, code: string | null) {
  if (code) {
    const { data } = await db.from("referral_claims").select("id").eq("code", code).eq("inviter_status", "pending");
    for (const row of data ?? []) {
      if (await grantWeek(rcId)) await db.from("referral_claims").update({ inviter_status: "granted" }).eq("id", row.id);
    }
  }
  const { data: own } = await db.from("referral_claims").select("id").eq("friend_rc_id", rcId).eq("friend_status", "pending");
  for (const row of own ?? []) {
    if (await grantWeek(rcId)) await db.from("referral_claims").update({ friend_status: "granted" }).eq("id", row.id);
  }
}

async function codeFor(rcId: string): Promise<string> {
  const { data } = await db.from("referral_codes").select("code").eq("rc_id", rcId).maybeSingle();
  if (data) return data.code;
  for (let i = 0; i < 8; i++) {
    const code = newCode();
    const { error } = await db.from("referral_codes").insert({ code, rc_id: rcId });
    if (!error) return code;
    if (error.code === "23505") {
      const again = await db.from("referral_codes").select("code").eq("rc_id", rcId).maybeSingle();
      if (again.data) return again.data.code;
    }
  }
  throw new Error("no code");
}

async function handleCode(rcId: string) {
  const code = await codeFor(rcId);
  await settlePending(rcId, code);
  const { data } = await db.from("referral_claims").select("inviter_status").eq("code", code);
  const joined = data?.length ?? 0;
  const weeks = (data ?? []).filter((r) => r.inviter_status === "granted").length;
  return json({ code, joined, weeks, capped: weeks >= MAX_REWARDS });
}

async function handleClaim(body: Record<string, unknown>) {
  const code = String(body.code ?? "").toUpperCase().replace(/\s+/g, "");
  const rcId = body.rc_id, device = body.device, platform = body.platform;
  if (!validId(rcId) || typeof device !== "string" || !/^[0-9a-f]{64}$/.test(device) ||
      (platform !== "ios" && platform !== "android")) return json({ error: "bad request" }, 400);
  if (!CODE_RE.test(code)) return json({ ok: false, reason: "not_found" });
  const installed = Date.parse(String(body.installed_at ?? ""));
  if (!Number.isFinite(installed) || Date.now() - installed > CLAIM_WINDOW_MS) return json({ ok: false, reason: "expired" });

  const { data: owner } = await db.from("referral_codes").select("rc_id").eq("code", code).maybeSingle();
  if (!owner) return json({ ok: false, reason: "not_found" });
  if (owner.rc_id === rcId) return json({ ok: false, reason: "self" });

  const { data: granted } = await db.from("referral_claims").select("id").eq("code", code).eq("inviter_status", "granted");
  const capped = (granted?.length ?? 0) >= MAX_REWARDS;
  const { data: claim, error } = await db.from("referral_claims").insert({
    code, friend_rc_id: rcId, friend_device: device, platform,
    inviter_status: capped ? "capped" : "pending",
  }).select("id").single();
  if (error) return json({ ok: false, reason: error.code === "23505" ? "used" : "error" });

  const granted_ = await grantWeek(rcId);
  if (granted_) await db.from("referral_claims").update({ friend_status: "granted" }).eq("id", claim.id);
  if (!capped && await grantWeek(owner.rc_id)) {
    await db.from("referral_claims").update({ inviter_status: "granted" }).eq("id", claim.id);
  }
  return json({ ok: true, granted: granted_, grant_info: lastGrant });
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  if (req.method !== "POST") return json({ error: "method" }, 405);
  let body: Record<string, unknown>;
  try { body = await req.json(); } catch { return json({ error: "bad json" }, 400); }
  try {
    if (body.action === "code" && validId(body.rc_id)) return await handleCode(body.rc_id);
    if (body.action === "claim") return await handleClaim(body);
    return json({ error: "bad request" }, 400);
  } catch (e) {
    console.error(e);
    return json({ ok: false, reason: "error" }, 500);
  }
});
