import { findHukamnama, MatchError, matchMukhwak, recordAttempt, saveHukamnama } from "./repository";
import { dateInAmritsar, parseMukhwak, parsePosts, readBoundedJSON, SGPCSourceError } from "./sgpc";

const maximumSGPCResponseBytes = 1_500_000;

export interface IngestionResult {
  status: "verified" | "not-published" | "rejected" | "already-verified";
  date: string;
  reason: string;
}

export async function ingestToday(env: Env, scheduledTime: Date): Promise<IngestionResult> {
  const targetDate = dateInAmritsar(scheduledTime);
  const existing = await findHukamnama(env.DB, targetDate);
  if (existing?.punjabi_explanation && existing.english_translation) {
    const result = { status: "already-verified", date: targetDate, reason: "A verified record already exists." } as const;
    await recordAttempt(env.DB, targetDate, result.status, result.reason);
    return result;
  }

  let sourceURL: string | undefined;
  try {
    const response = await fetch(env.SGPC_POSTS_ENDPOINT, {
      headers: {
        Accept: "application/json",
        "User-Agent": "NitVaak-Hukamnama/1.0 (+https://nitvaak.app)",
      },
      cf: { cacheTtl: 0, cacheEverything: false },
    });
    const posts = parsePosts(await readBoundedJSON(response, maximumSGPCResponseBytes));
    const parsed = posts.map(parseMukhwak);
    const official = parsed.find(item => item.date === targetDate);
    if (!official) {
      const result = { status: "not-published", date: targetDate, reason: "SGPC has not published the target date." } as const;
      await recordAttempt(env.DB, targetDate, result.status, result.reason);
      return result;
    }
    sourceURL = official.sourceURL;
    const verified = await matchMukhwak(env.DB, official, env.DATASET_VERSION);
    await saveHukamnama(env.DB, verified);
    const result = { status: "verified", date: targetDate, reason: `Matched Shabad ${verified.shabad_id}.` } as const;
    await recordAttempt(env.DB, targetDate, result.status, result.reason, sourceURL);
    return result;
  } catch (error) {
    const reason = error instanceof Error ? error.message : "Unknown ingestion error.";
    const status = error instanceof SGPCSourceError || error instanceof MatchError ? "rejected" : "error";
    await recordAttempt(env.DB, targetDate, status, reason, sourceURL);
    if (status === "error") throw error;
    return { status, date: targetDate, reason };
  }
}
