export interface SGPCMukhwak {
  date: string;
  ang: number;
  sourceURL: string;
  sourcePostID: number;
  sourcePublishedAt: string;
  gurmukhi: string;
  punjabiExplanation?: string;
  englishTranslation?: string;
}

export interface WordPressPost {
  id: number;
  date: string;
  link: string;
  slug: string;
  title: { rendered: string };
  content: { rendered: string; protected: boolean };
}

const monthNumbers: Readonly<Record<string, number>> = {
  jan: 1,
  january: 1,
  feb: 2,
  february: 2,
  mar: 3,
  march: 3,
  apr: 4,
  april: 4,
  may: 5,
  jun: 6,
  june: 6,
  jul: 7,
  july: 7,
  aug: 8,
  august: 8,
  sep: 9,
  sept: 9,
  september: 9,
  oct: 10,
  october: 10,
  nov: 11,
  november: 11,
  dec: 12,
  december: 12,
};

const gurmukhiDigits: Readonly<Record<string, string>> = {
  "੦": "0", "੧": "1", "੨": "2", "੩": "3", "੪": "4",
  "੫": "5", "੬": "6", "੭": "7", "੮": "8", "੯": "9",
};

export class SGPCSourceError extends Error {}

export function parsePosts(value: unknown): WordPressPost[] {
  if (!Array.isArray(value)) throw new SGPCSourceError("SGPC response is not a post array.");
  const posts: WordPressPost[] = [];
  for (const item of value) {
    if (!isRecord(item) ||
        typeof item.id !== "number" ||
        typeof item.date !== "string" ||
        typeof item.link !== "string" ||
        typeof item.slug !== "string" ||
        !isRecord(item.title) || typeof item.title.rendered !== "string" ||
        !isRecord(item.content) || typeof item.content.rendered !== "string" ||
        typeof item.content.protected !== "boolean") {
      throw new SGPCSourceError("SGPC returned a malformed post.");
    }
    posts.push({
      id: item.id,
      date: item.date,
      link: item.link,
      slug: item.slug,
      title: { rendered: item.title.rendered },
      content: { rendered: item.content.rendered, protected: item.content.protected },
    });
  }
  return posts;
}

export function parseMukhwak(post: WordPressPost): SGPCMukhwak {
  if (post.content.protected) throw new SGPCSourceError("SGPC post content is protected.");
  const date = parseTitleDate(post.title.rendered);
  const allParagraphs = paragraphTexts(post.content.rendered);
  if (allParagraphs.length === 0) throw new SGPCSourceError("SGPC post has no first paragraph.");
  // The date line with the Ang closes the Gurbani paragraph, but SGPC sometimes
  // puts it at the top of the next one, above the Punjabi explanation.
  const angPattern = /\(\s*ਅੰਗ\s*:\s*([੦-੯]+)\s*\)/u;
  const startsNextParagraph = !angPattern.test(allParagraphs[0]!) &&
    angPattern.test(allParagraphs[1]?.split("\n")[0] ?? "");
  const [dateLine = "", ...rest] = startsNextParagraph ? allParagraphs[1]!.split("\n") : [];
  const paragraph = startsNextParagraph ? `${allParagraphs[0]}\n${dateLine}` : allParagraphs[0]!;
  const paragraphs = startsNextParagraph
    ? [paragraph, rest.join("\n").trim(), ...allParagraphs.slice(2)].filter(Boolean)
    : allParagraphs;
  const angMatch = paragraph.match(angPattern);
  if (!angMatch?.[1]) throw new SGPCSourceError("The official paragraph has no Gurmukhi Ang marker.");
  const ang = Number(Array.from(angMatch[1], digit => gurmukhiDigits[digit] ?? "").join(""));
  if (!Number.isInteger(ang) || ang < 1 || ang > 1430) {
    throw new SGPCSourceError("The official paragraph contains an invalid Ang.");
  }

  const markerIndex = paragraph.search(/\n?[^\n]*\(\s*ਅੰਗ\s*:/u);
  if (markerIndex < 0) throw new SGPCSourceError("Could not separate Gurbani from SGPC metadata.");
  const gurmukhi = paragraph.slice(0, markerIndex).trim();
  if (Array.from(gurmukhi).length < 20 || !/[\u0A00-\u0A7F]/u.test(gurmukhi)) {
    throw new SGPCSourceError("The official paragraph contains no usable Gurmukhi body.");
  }

  return {
    date,
    ang,
    sourceURL: post.link,
    sourcePostID: post.id,
    sourcePublishedAt: post.date,
    gurmukhi,
    punjabiExplanation: extractPunjabiExplanation(paragraphs),
    englishTranslation: extractEnglishTranslation(paragraphs),
  };
}

/** The day a post is for, or undefined for a post that isn't a dated Mukhwak. */
export function postDate(post: WordPressPost): string | undefined {
  try {
    return parseTitleDate(post.title.rendered);
  } catch {
    return undefined;
  }
}

export function dateInAmritsar(date: Date): string {
  const parts = new Intl.DateTimeFormat("en-CA", {
    timeZone: "Asia/Kolkata",
    year: "numeric",
    month: "2-digit",
    day: "2-digit",
  }).formatToParts(date);
  const values = Object.fromEntries(parts.map(part => [part.type, part.value]));
  return `${values.year}-${values.month}-${values.day}`;
}

export async function readBoundedJSON(response: Response, maximumBytes: number): Promise<unknown> {
  if (!response.ok) throw new SGPCSourceError(`SGPC returned HTTP ${response.status}.`);
  const declaredLength = Number(response.headers.get("content-length"));
  if (Number.isFinite(declaredLength) && declaredLength > maximumBytes) {
    throw new SGPCSourceError("SGPC response exceeded the configured size limit.");
  }
  if (!response.body) throw new SGPCSourceError("SGPC returned an empty response.");

  const reader = response.body.getReader();
  const decoder = new TextDecoder();
  let text = "";
  let received = 0;
  while (true) {
    const chunk = await reader.read();
    if (chunk.done) break;
    received += chunk.value.byteLength;
    if (received > maximumBytes) {
      await reader.cancel("Response too large");
      throw new SGPCSourceError("SGPC response exceeded the configured size limit.");
    }
    text += decoder.decode(chunk.value, { stream: true });
  }
  text += decoder.decode();
  try {
    return JSON.parse(text);
  } catch {
    throw new SGPCSourceError("SGPC returned invalid JSON.");
  }
}

function parseTitleDate(title: string): string {
  const decoded = decodeHTMLEntities(title).trim();
  const match = decoded.match(/^(\d{1,2})-([A-Za-z]+)-(\d{4})$/u);
  if (!match?.[1] || !match[2] || !match[3]) {
    throw new SGPCSourceError("SGPC title is not a date.");
  }
  const month = monthNumbers[match[2].toLowerCase()];
  const day = Number(match[1]);
  const year = Number(match[3]);
  if (!month || day < 1 || day > 31 || year < 2020) {
    throw new SGPCSourceError("SGPC title contains an invalid date.");
  }
  return `${year.toString().padStart(4, "0")}-${month.toString().padStart(2, "0")}-${day.toString().padStart(2, "0")}`;
}

function paragraphTexts(html: string): string[] {
  return Array.from(html.matchAll(/<p\b[^>]*>([\s\S]*?)<\/p>/giu), match => decodeHTMLEntities(
    match[1]!
      .replace(/<br\s*\/?>/giu, "\n")
      .replace(/<[^>]+>/gu, "")
  ).replace(/\r\n?/gu, "\n").trim()).filter(Boolean);
}

function extractPunjabiExplanation(paragraphs: string[]): string | undefined {
  const start = paragraphs.findIndex(paragraph => /^ਪੰਜਾਬੀ\s+ਵਿਆਖਿਆ\s*:/u.test(paragraph));
  if (start < 0) return undefined;
  const englishStart = paragraphs.findIndex((paragraph, index) =>
    index > start && /^English\s+Translation\s*:/iu.test(paragraph)
  );
  const end = englishStart < 0 ? paragraphs.length : englishStart;
  const text = paragraphs
    .slice(start, end)
    .map((paragraph, index) => index === 0 ? paragraph.replace(/^ਪੰਜਾਬੀ\s+ਵਿਆਖਿਆ\s*:\s*/u, "") : paragraph)
    .filter(paragraph => !isDatedFooter(paragraph))
    .join("\n\n")
    .trim();
  return validPunjabiExplanation(text) ? text : undefined;
}

function extractEnglishTranslation(paragraphs: string[]): string | undefined {
  const start = paragraphs.findIndex(paragraph => /^English\s+Translation\s*:/iu.test(paragraph));
  if (start < 0) return undefined;
  const text = paragraphs
    .slice(start)
    .map((paragraph, index) => index === 0 ? paragraph.replace(/^English\s+Translation\s*:\s*/iu, "") : paragraph)
    .filter(paragraph => !isDatedFooter(paragraph))
    .join("\n\n")
    .trim();
  return text.length >= 20 && /[A-Za-z]/u.test(text) ? text : undefined;
}

function validPunjabiExplanation(text: string): boolean {
  return Array.from(text).length >= 20 && /[\u0A00-\u0A7F]/u.test(text);
}

function isDatedFooter(paragraph: string): boolean {
  return /\(\s*(?:Ang|ਅੰਗ)\s*:/iu.test(paragraph);
}

function decodeHTMLEntities(text: string): string {
  const named: Readonly<Record<string, string>> = {
    amp: "&", apos: "'", gt: ">", lt: "<", nbsp: "\u00A0", quot: "\"",
  };
  return text.replace(/&(#x[0-9a-f]+|#\d+|[a-z]+);/giu, (entity, body: string) => {
    if (body.startsWith("#x")) return String.fromCodePoint(Number.parseInt(body.slice(2), 16));
    if (body.startsWith("#")) return String.fromCodePoint(Number.parseInt(body.slice(1), 10));
    return named[body.toLowerCase()] ?? entity;
  });
}

function isRecord(value: unknown): value is Record<string, unknown> {
  return typeof value === "object" && value !== null;
}
