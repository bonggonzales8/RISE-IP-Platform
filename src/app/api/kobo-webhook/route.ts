import { NextRequest, NextResponse } from "next/server";
import { createAdminClient } from "@/lib/supabase/admin";

/**
 * Receives Kobo REST Service submissions from any of the three linked forms
 * (profiling, Situation Analysis, Environmental Assessment) and upserts the
 * matching `domains` row by Domain ID, per Build Brief §3.2.
 *
 * Kobo question names are assumed to match these keys exactly (flat, not
 * grouped) — rename your Kobo questions to match, or tell Claude the real
 * names so this map can be adjusted. Only keys present in the payload are
 * written, so partial submissions from different forms merge safely.
 */
const FIELD_MAP: Record<string, string> = {
  domain_id: "domain_id",
  ipo_name: "ipo_name",
  organization_type: "organization_type",
  ancestral_domain_name: "ancestral_domain_name",
  region: "region",
  province: "province",
  ethnolinguistic_group: "ethnolinguistic_group",
  multi_community_flag: "multi_community_flag",
  moa_signed: "moa_signed",
  completion_status: "completion_status",
  facilitating_office: "facilitating_office",
};

const BOOLEAN_FIELDS = new Set(["multi_community_flag", "moa_signed"]);

function coerceBoolean(value: unknown): boolean | undefined {
  if (typeof value === "boolean") return value;
  if (typeof value === "string") {
    const v = value.trim().toLowerCase();
    if (["true", "1", "yes"].includes(v)) return true;
    if (["false", "0", "no"].includes(v)) return false;
  }
  return undefined;
}

export async function POST(req: NextRequest) {
  const expectedSecret = process.env.KOBO_WEBHOOK_SECRET;
  if (!expectedSecret) {
    return NextResponse.json({ error: "KOBO_WEBHOOK_SECRET is not configured" }, { status: 500 });
  }

  const providedSecret = req.headers.get("x-webhook-secret");
  if (providedSecret !== expectedSecret) {
    return NextResponse.json({ error: "Unauthorized" }, { status: 401 });
  }

  const payload = await req.json().catch(() => null);
  if (!payload || typeof payload !== "object") {
    return NextResponse.json({ error: "Invalid JSON payload" }, { status: 400 });
  }

  const row: Record<string, unknown> = {};
  for (const [column, koboKey] of Object.entries(FIELD_MAP)) {
    if (!(koboKey in payload)) continue;
    const raw = (payload as Record<string, unknown>)[koboKey];
    row[column] = BOOLEAN_FIELDS.has(column) ? coerceBoolean(raw) : raw;
  }

  if (!row.domain_id || typeof row.domain_id !== "string") {
    return NextResponse.json(
      { error: `Payload is missing "${FIELD_MAP.domain_id}" (Domain ID)` },
      { status: 400 },
    );
  }

  const admin = createAdminClient();
  const { error } = await admin.from("domains").upsert(row, { onConflict: "domain_id" });

  if (error) {
    return NextResponse.json({ error: error.message }, { status: 500 });
  }

  return NextResponse.json({ ok: true, domain_id: row.domain_id });
}
