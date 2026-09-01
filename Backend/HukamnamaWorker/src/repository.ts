import { fingerprints, sha256Hex, strictComparable } from "./fingerprint";
import type { SGPCMukhwak } from "./sgpc";

interface FingerprintRow {
  shabad_id: string;
  ang_start: number;
  ang_end: number;
  start_line_id: string;
  end_line_id: string;
  strict_fingerprint: string;
  relaxed_fingerprint: string;
  dataset_version: string;
}

export interface VerifiedHukamnamaRow {
  date: string;
  ang: number;
  shabad_id: string;
  start_line_id: string;
  end_line_id: string;
  source: "sgpc";
  source_url: string;
  source_post_id: number;
  source_published_at: string;
  source_digest: string;
  dataset_version: string;
  match_method: "strict" | "relaxed";
  verified_at: string;
  punjabi_explanation: string | null;
  english_translation: string | null;
}

export class MatchError extends Error {}

export async function matchMukhwak(
  db: D1Database,
  mukhwak: SGPCMukhwak,
  datasetVersion: string,
): Promise<VerifiedHukamnamaRow> {
  const query = await db.prepare(
    `SELECT shabad_id, ang_start, ang_end, start_line_id, end_line_id,
            strict_fingerprint, relaxed_fingerprint, dataset_version
       FROM shabad_fingerprints
      WHERE ang_start <= ?1 AND ang_end >= ?1 AND dataset_version = ?2`
  ).bind(mukhwak.ang, datasetVersion).all<FingerprintRow>();
  if (!query.success) throw new MatchError("The Shabad fingerprint query failed.");
  if (query.results.length === 0) throw new MatchError("No Shabad index candidates exist for this Ang.");

  const incoming = await fingerprints(mukhwak.gurmukhi);
  const strictMatches = query.results.filter(row => row.strict_fingerprint === incoming.strict);
  const relaxedMatches = query.results.filter(row => row.relaxed_fingerprint === incoming.relaxed);
  const selected = strictMatches.length === 1
    ? { row: strictMatches[0], method: "strict" as const }
    : strictMatches.length === 0 && relaxedMatches.length === 1
      ? { row: relaxedMatches[0], method: "relaxed" as const }
      : undefined;
  if (!selected?.row) {
    throw new MatchError(`Official Gurbani did not uniquely match the ${datasetVersion} corpus index.`);
  }

  return {
    date: mukhwak.date,
    ang: mukhwak.ang,
    shabad_id: selected.row.shabad_id,
    start_line_id: selected.row.start_line_id,
    end_line_id: selected.row.end_line_id,
    source: "sgpc",
    source_url: mukhwak.sourceURL,
    source_post_id: mukhwak.sourcePostID,
    source_published_at: mukhwak.sourcePublishedAt,
    source_digest: await sha256Hex(strictComparable(mukhwak.gurmukhi)),
    dataset_version: datasetVersion,
    match_method: selected.method,
    verified_at: new Date().toISOString(),
    punjabi_explanation: mukhwak.punjabiExplanation ?? null,
    english_translation: mukhwak.englishTranslation ?? null,
  };
}

export async function listAvailableDates(db: D1Database, start: string, end: string): Promise<string[]> {
  const query = await db.prepare(
    `SELECT date FROM hukamnamas WHERE date BETWEEN ?1 AND ?2 ORDER BY date`
  ).bind(start, end).all<{ date: string }>();
  if (!query.success) throw new Error("D1 rejected the available-dates query.");
  return query.results.map(row => row.date);
}

export async function findHukamnama(db: D1Database, date: string): Promise<VerifiedHukamnamaRow | null> {
  return db.prepare(
    `SELECT date, ang, shabad_id, start_line_id, end_line_id, source, source_url,
            source_post_id, source_published_at, source_digest, dataset_version,
            match_method, verified_at, punjabi_explanation, english_translation
       FROM hukamnamas WHERE date = ?1`
  ).bind(date).first<VerifiedHukamnamaRow>();
}

/**
 * The most recently verified Hukamnama, regardless of date. Lets a client
 * that has nothing verified for "today" yet (e.g. a fresh install opened
 * before the day's Amrit Vela ingestion runs) show the last published one
 * instead of an empty state.
 */
export async function findLatestHukamnama(db: D1Database): Promise<VerifiedHukamnamaRow | null> {
  return db.prepare(
    `SELECT date, ang, shabad_id, start_line_id, end_line_id, source, source_url,
            source_post_id, source_published_at, source_digest, dataset_version,
            match_method, verified_at, punjabi_explanation, english_translation
       FROM hukamnamas ORDER BY date DESC LIMIT 1`
  ).first<VerifiedHukamnamaRow>();
}

export async function saveHukamnama(db: D1Database, row: VerifiedHukamnamaRow): Promise<void> {
  const result = await db.prepare(
    `INSERT INTO hukamnamas
      (date, ang, shabad_id, start_line_id, end_line_id, source, source_url,
       source_post_id, source_published_at, source_digest, dataset_version,
       match_method, verified_at, punjabi_explanation, english_translation)
     VALUES (?1, ?2, ?3, ?4, ?5, ?6, ?7, ?8, ?9, ?10, ?11, ?12, ?13, ?14, ?15)
     ON CONFLICT(date) DO UPDATE SET
       ang = excluded.ang,
       shabad_id = excluded.shabad_id,
       start_line_id = excluded.start_line_id,
       end_line_id = excluded.end_line_id,
       source_url = excluded.source_url,
       source_post_id = excluded.source_post_id,
       source_published_at = excluded.source_published_at,
       source_digest = excluded.source_digest,
       dataset_version = excluded.dataset_version,
       match_method = excluded.match_method,
       verified_at = excluded.verified_at,
       punjabi_explanation = excluded.punjabi_explanation,
       english_translation = excluded.english_translation`
  ).bind(
    row.date, row.ang, row.shabad_id, row.start_line_id, row.end_line_id,
    row.source, row.source_url, row.source_post_id, row.source_published_at,
    row.source_digest, row.dataset_version, row.match_method, row.verified_at,
    row.punjabi_explanation, row.english_translation,
  ).run();
  if (!result.success) throw new Error("D1 rejected the verified Hukamnama record.");
}

export async function recordAttempt(
  db: D1Database,
  targetDate: string,
  status: "verified" | "not-published" | "rejected" | "error" | "already-verified",
  reason: string,
  sourceURL?: string,
): Promise<void> {
  const result = await db.prepare(
    `INSERT INTO ingestion_attempts
      (id, target_date, attempted_at, status, reason, source_url)
     VALUES (?1, ?2, ?3, ?4, ?5, ?6)`
  ).bind(crypto.randomUUID(), targetDate, new Date().toISOString(), status, reason, sourceURL ?? null).run();
  if (!result.success) throw new Error("D1 rejected the ingestion audit record.");
}
