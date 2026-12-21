import { findHukamnama, MatchError, matchMukhwak, recordAttempt, saveHukamnama } from "./repository";
import {
  dateInAmritsar, parseMukhwak, parsePosts, postDate, readBoundedJSON, SGPCSourceError, type WordPressPost,
} from "./sgpc";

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
  let others: WordPressPost[] = [];
  try {
    const response = await fetch(env.SGPC_POSTS_ENDPOINT, {
      headers: {
        Accept: "application/json",
        "User-Agent": "NitVaak-Hukamnama/1.0 (+https://nitvaak.app)",
      },
      cf: { cacheTtl: 0, cacheEverything: false },
    });
    const posts = parsePosts(await readBoundedJSON(response, maximumSGPCResponseBytes));
    // Only the target day's post may decide the target day: one unreadable post must
    // not block the others.
    const post = posts.find(item => postDate(item) === targetDate);
    others = posts.filter(item => item !== post);
    if (!post) {
      const result = { status: "not-published", date: targetDate, reason: "SGPC has not published the target date." } as const;
      await recordAttempt(env.DB, targetDate, result.status, result.reason);
      return result;
    }
    sourceURL = post.link;
    const verified = await matchMukhwak(env.DB, parseMukhwak(post), env.DATASET_VERSION, allowsSpelling(env));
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
  } finally {
    await catchUp(env, others, targetDate);
  }
}

/** Fills in recent earlier days that have no record, such as one SGPC posted late. */
async function catchUp(env: Env, posts: WordPressPost[], targetDate: string): Promise<void> {
  for (const post of posts) {
    const date = postDate(post);
    if (!date || date >= targetDate) continue;
    try {
      if (await findHukamnama(env.DB, date)) continue;
      await saveHukamnama(env.DB, await matchMukhwak(env.DB, parseMukhwak(post), env.DATASET_VERSION, allowsSpelling(env)));
      await recordAttempt(env.DB, date, "verified", "Matched while catching up.", post.link);
    } catch (error) {
      console.log(JSON.stringify({
        message: "hukamnama_catch_up_skipped",
        date,
        reason: error instanceof Error ? error.message : String(error),
      }));
    }
  }
}

function allowsSpelling(env: Env): boolean {
  return (env.ALLOW_SPELLING_VARIANTS as string) === "true";
}
