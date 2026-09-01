import { ingestToday } from "./ingestion";
import { findHukamnama, type VerifiedHukamnamaRow } from "./repository";
import { dateInAmritsar } from "./sgpc";

export default {
  async fetch(request: Request, env: Env): Promise<Response> {
    try {
      if (request.method !== "GET") return json({ error: "method_not_allowed" }, 405, { Allow: "GET" });
      const url = new URL(request.url);
      if (url.pathname === "/health") {
        return json({ status: "ok", datasetVersion: env.DATASET_VERSION }, 200, { "Cache-Control": "no-store" });
      }

      const date = routeDate(url.pathname, new Date());
      if (!date) return json({ error: "not_found" }, 404);
      const row = await findHukamnama(env.DB, date);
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

function routeDate(pathname: string, now: Date): string | undefined {
  if (pathname === "/v1/hukamnama/today") return dateInAmritsar(now);
  const match = pathname.match(/^\/v1\/hukamnama\/(\d{4}-\d{2}-\d{2})$/u);
  return match?.[1];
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
    matchMethod: row.match_method,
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
