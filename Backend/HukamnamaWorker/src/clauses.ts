import { relaxedComparable, sha256Hex, strictComparable } from "./fingerprint";

/**
 * Line-by-line matching for Hukamnamas that aren't exactly one whole database
 * entry. Gurbani is compared as the clauses between ॥ marks, by fingerprint, and
 * a match must be one unbroken run of the corpus with every clause in order.
 */
export interface IncomingClause {
  hash: string;
  length: number;
  text: string;
}

/** `[hash, length, ang, id of the line it opens, id of the line it closes]`, "" when it doesn't. */
export type CorpusClause = [hash: string, length: number, ang: number, opensLine: string, closesLine: string];

export interface CorpusShabad {
  shabadID: string;
  clauses: CorpusClause[];
}

export interface ClauseMatch {
  shabadID: string;
  startLineID: string;
  endLineID: string;
  method: "lines" | "lines-spelling";
}

const longestHeading = 100;

export async function incomingClauses(gurmukhi: string): Promise<IncomingClause[]> {
  const texts = strictComparable(gurmukhi)
    // ੴ always starts a clause: headings above it often have no closing ॥.
    .split(/॥|।।|\|\||(?=ੴ)/u)
    .map(relaxedComparable)
    .filter(Boolean);
  return Promise.all(texts.map(async text => ({
    text,
    length: Array.from(text).length,
    hash: (await sha256Hex(text)).slice(0, 16),
  })));
}

/**
 * Finds the only run of consecutive corpus clauses equal to the incoming ones.
 * Returns undefined when nothing matches or more than one place does.
 *
 * `allowSpelling` adds a second pass for a single clause SGPC spelled differently:
 * its neighbours must all match exactly and its length may differ by one letter.
 */
export function matchClauses(
  incoming: IncomingClause[],
  shabads: CorpusShabad[],
  ang: number,
  allowSpelling: boolean,
): ClauseMatch | undefined {
  const corpus = shabads.flatMap(shabad =>
    shabad.clauses.map(clause => ({ clause, shabadID: shabad.shabadID })));

  for (const spelling of allowSpelling ? [false, true] : [false]) {
    for (const skipped of headingLengths(incoming)) {
      const wanted = incoming.slice(skipped);
      const runs: ClauseMatch[] = [];
      for (let start = 0; start + wanted.length <= corpus.length; start += 1) {
        const run = corpus.slice(start, start + wanted.length);
        const first = run[0]!;
        const last = run[run.length - 1]!;
        if (!first.clause[3] || !last.clause[4]) continue;
        if (!run.some(item => item.clause[2] === ang)) continue;
        const differing = wanted.filter((clause, index) => clause.hash !== run[index]!.clause[0]);
        if (differing.length > 0 && !(spelling && isSpellingVariant(wanted, run.map(item => item.clause)))) continue;
        runs.push({
          shabadID: first.shabadID,
          startLineID: first.clause[3],
          endLineID: last.clause[4],
          method: spelling ? "lines-spelling" : "lines",
        });
      }
      if (runs.length === 1) return runs[0];
      if (runs.length > 1) return undefined;
    }
  }
  return undefined;
}

/**
 * How many leading clauses may be left out: none, or a section heading ending in
 * ੴ ਸਤਿਗੁਰ ਪ੍ਰਸਾਦਿ, which SGPC repeats above passages that don't open the section.
 */
function headingLengths(incoming: IncomingClause[]): number[] {
  const lengths = [0];
  let text = "";
  for (const [index, clause] of incoming.slice(0, -1).entries()) {
    text += clause.text;
    if (Array.from(text).length > longestHeading) break;
    if (text.endsWith("ਗੁਰਪ੍ਰਸਾਦਿ")) lengths.push(index + 1);
  }
  return lengths;
}

function isSpellingVariant(wanted: IncomingClause[], run: CorpusClause[]): boolean {
  if (wanted.length < 4) return false;
  let differences = 0;
  for (const [index, clause] of wanted.entries()) {
    if (clause.hash === run[index]![0]) continue;
    differences += 1;
    if (differences > 1 || clause.length < 10 || Math.abs(clause.length - run[index]![1]) > 1) return false;
  }
  return true;
}
