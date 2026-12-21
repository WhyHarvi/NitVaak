import { ingestToday } from "./ingestion";
import {
  findHukamnama, findLatestHukamnama, listAvailableDates, type RecordScope, type VerifiedHukamnamaRow,
} from "./repository";
import { dateInAmritsar } from "./sgpc";

export default {
  async fetch(request: Request, env: Env): Promise<Response> {
    try {
      if (request.method !== "GET") return json({ error: "method_not_allowed" }, 405, { Allow: "GET" });
      const url = new URL(request.url);
      if (url.pathname === "/health") {
        return json({ status: "ok", datasetVersion: env.DATASET_VERSION }, 200, { "Cache-Control": "no-store" });
      }

      // Version 1 serves app 1.0; version 2 may also send several or partial entries.
      const route = url.pathname.match(/^\/v([12])\/hukamnama\/([a-z0-9-]+)$/u);
      if (!route) return json({ error: "not_found" }, 404);
      const scope: RecordScope = route[1] === "1" ? "whole-shabad" : "any";
      const resource = route[2]!;

      if (resource === "available") {
        const month = url.searchParams.get("month") ?? "";
        const range = monthRange(month);
        if (!range) return json({ error: "invalid_month" }, 400);
        const dates = await listAvailableDates(env.DB, range.start, range.end, scope);
        return json({ month, dates }, 200, { "Cache-Control": "public, max-age=300" });
      }

      if (resource === "latest") {
        const row = await findLatestHukamnama(env.DB, scope);
        if (!row) {
          return json({ status: "unavailable", reason: "No verified Hukamnama has been published yet." }, 404, {
            "Cache-Control": "public, max-age=60",
          });
        }
        return json(publicRecord(row), 200, {
          "Cache-Control": "public, max-age=300, stale-while-revalidate=3600",
        });
      }

      const date = routeDate(resource, new Date());
      if (!date) return json({ error: "not_found" }, 404);
      const row = await findHukamnama(env.DB, date, scope);
      if (!row) {
        return json({ status: "unavailable", date, reason: "No verified Hukamnama is available." }, 404, {
          "Cache-Control": "public, max-age=60",
        });
      }
      return json(publicRecord(row), 200, {
        "Cache-Control": "public, max-age=300, stale-while-revalidate=3600",
      });
    } catch (error) {
      console.error(JSON.stringify({
        message: "request_failed",
        error: error instanceof Error ? error.message : String(error),
        path: new URL(request.url).pathname,
      }));
      return json({ error: "internal_error" }, 500, { "Cache-Control": "no-store" });
    }
  },

  async scheduled(controller: ScheduledController, env: Env): Promise<void> {
    try {
      const result = await ingestToday(env, new Date(controller.scheduledTime));
      console.log(JSON.stringify({ message: "hukamnama_ingestion", ...result }));
    } catch (error) {
      console.error(JSON.stringify({
        message: "hukamnama_ingestion_failed",
        error: error instanceof Error ? error.message : String(error),
        scheduledTime: controller.scheduledTime,
      }));
    }
  },
} satisfies ExportedHandler<Env>;

function routeDate(resource: string, now: Date): string | undefined {
  if (resource === "today") return dateInAmritsar(now);
  return /^\d{4}-\d{2}-\d{2}$/u.test(resource) ? resource : undefined;
}

export function monthRange(month: string): { start: string; end: string } | undefined {
  const match = month.match(/^(\d{4})-(\d{2})$/u);
  if (!match?.[1] || !match[2]) return undefined;
  const year = Number(match[1]);
  const monthNumber = Number(match[2]);
  if (monthNumber < 1 || monthNumber > 12) return undefined;
  const lastDay = new Date(Date.UTC(year, monthNumber, 0)).getUTCDate();
  return {
    start: `${match[1]}-${match[2]}-01`,
    end: `${match[1]}-${match[2]}-${String(lastDay).padStart(2, "0")}`,
  };
}

function publicRecord(row: VerifiedHukamnamaRow): Record<string, string | number | null> {
  return {
    id: `sgpc-${row.date}`,
    status: "verified",
    date: row.date,
    ang: row.ang,
    shabadId: row.shabad_id,
    startLineId: row.start_line_id,
    endLineId: row.end_line_id,
    source: row.source,
    sourceURL: row.source_url,
    sourcePublishedAt: row.source_published_at,
    sourceDigest: row.source_digest,
    datasetVersion: row.dataset_version,
    matchMethod: row.match_detail ?? row.match_method,
    verifiedAt: row.verified_at,
    punjabiExplanation: row.punjabi_explanation,
    englishTranslation: row.english_translation,
  };
}

function json(
  body: unknown,
  status: number,
  additionalHeaders: Record<string, string> = {},
): Response {
  return Response.json(body, {
    status,
    headers: {
      "Content-Type": "application/json; charset=utf-8",
      "X-Content-Type-Options": "nosniff",
      ...additionalHeaders,
    },
  });
}
