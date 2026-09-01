#!/usr/bin/env node
import { execFileSync } from "node:child_process";
import { createHash } from "node:crypto";
import { readFileSync, writeFileSync } from "node:fs";
import { resolve } from "node:path";

const root = resolve(import.meta.dirname, "..");
const database = resolve(root, "NitVaak/Data/Sources/gurbani.sqlite");
const metadata = JSON.parse(readFileSync(resolve(root, "NitVaak/Data/Sources/DatasetMetadata.json"), "utf8"));
const destination = resolve(root, "NitVaak/Resources/short_gurbani.json");
const requestedCount = Number(process.argv[2] ?? 2500);
if (!Number.isInteger(requestedCount) || requestedCount < 1) throw new Error("Usage: generate-short-gurbani.mjs [positive entry count]");

const sql = `SELECT l.id, l.source_page AS ang, l.gurmukhi, l.order_id,
w.name_english AS author, se.name_english AS raag,
english.translation, punjabi.translation AS punjabi_translation
FROM lines l JOIN shabads sh ON sh.id=l.shabad_id JOIN sources s ON s.id=sh.source_id
JOIN writers w ON w.id=sh.writer_id JOIN sections se ON se.id=sh.section_id
JOIN line_types lt ON lt.id=l.type_id
LEFT JOIN translations english ON english.line_id=l.id AND english.translation_source_id=1
LEFT JOIN translations punjabi ON punjabi.line_id=l.id AND punjabi.translation_source_id=6
WHERE s.name_english='Sri Guru Granth Sahib Ji' AND lt.name_english='Pankti'
AND punjabi.translation IS NOT NULL
AND trim(punjabi.translation) <> ''
ORDER BY l.order_id;`;
const raw = execFileSync("sqlite3", ["-json", database, sql], { encoding: "utf8", maxBuffer: 64 * 1024 * 1024 });
const seen = new Set();
const candidates = JSON.parse(raw).flatMap((row) => {
  const gurmukhi = toUnicode(row.gurmukhi).normalize("NFC").trim();
  const characterCount = [...gurmukhi].length;
  if (!gurmukhi.endsWith("॥") || characterCount < 8 || characterCount > 72 || seen.has(gurmukhi)) return [];
  seen.add(gurmukhi);
  const length = characterCount <= 38 ? "veryShort" : characterCount <= 56 ? "short" : "medium";
  return [{ ...row, gurmukhi, length }];
});
if (candidates.length < requestedCount) throw new Error(`Only ${candidates.length} verified candidates matched; requested ${requestedCount}.`);

// Even sampling gives broad Ang and author coverage rather than filling the file
// with lines from only the beginning of Sri Guru Granth Sahib Ji.
const selected = Array.from({ length: requestedCount }, (_, index) => candidates[Math.floor(index * candidates.length / requestedCount)]);
const output = selected.map((row) => ({
  id: `sggs-${String(row.ang).padStart(4, "0")}-${row.id.toLowerCase()}`,
  gurmukhi: [row.gurmukhi], transliteration: null, translation: row.translation || null,
  punjabiTranslation: row.punjabi_translation || null,
  ang: row.ang, raag: row.raag, author: row.author, source: "Sri Guru Granth Sahib Ji",
  sourceLineIDs: [row.id],
  sourceReference: `Shabad OS Database ${metadata.version} · line ${row.id} · Punjabi: Prof. Sahib Singh · English: Dr. Sant Singh Khalsa`,
  lineCount: 1, tags: ["verified", "daily"], length: row.length,
  widgetSuitability: { lockScreen: row.length === "veryShort", small: row.length !== "medium", medium: true, large: true }
}));
writeFileSync(destination, `${JSON.stringify(output, null, 2)}\n`);
const digest = createHash("sha256").update(readFileSync(destination)).digest("hex");
console.log(`Generated ${output.length} verified entries from ${candidates.length} candidates.`);
console.log(`Coverage: Ang ${output[0].ang}–${output.at(-1).ang}; SHA-256 ${digest}`);

function toUnicode(source) {
  const regex = [[/i(.)/g,"$1i"],[/®/g,"R"],[/([iMµyY])([R®H§ÍÏçœ˜†])/g,"$2$1"],[/([MµyY])([uU])/g,"$2$1"],[/`([wWIoOyYR®H§´ÍÏçœ˜†uU])/g,"$1`"],[/i([´Î])/g,"$1i"],[/uo/g,"ou"]];
  let result=source; for (const [pattern,replacement] of regex) result=result.replace(pattern,replacement);
  const mappings=[["ei","ਇ"],["au","ਉ"],["aU","ਊ"],["eI","ਈ"],["ey","ਏ"],["Aw","ਆ"],["AY","ਐ"],["AO","ਔ"],["AW","ਆਂ"],["<>","ੴ"],["ÅÆ","ੴ"],["ƒ","ਨੂੰ"],["†","੍ਟ"],["˜","੍ਨ"],["Î","੍ਯ"],["î","੍ਯ"],["ç","੍ਚ"],["œ","੍ਤ"],["M","ੰ"],["H","੍ਹ"],["§","੍ਹੂ"],["i","ਿ"],["I","ੀ"],["u","ੁ"],["U","ੂ"],["y","ੇ"],["Y","ੈ"],["N","ਂ"],["o","ੋ"],["O","ੌ"],["R","੍ਰ"],["W","ਾਂ"],["w","ਾ"],["´","ੵ"],["Ï","ੵ"],["µ","ੰ"],["μ","ੰ"],["@","ੑ"],["`","ੱ"],["~","ੱ"],["Í","੍ਵ"],["Ú","ਃ"],["ü","ੁ"],["|","ਙ"],["¨","ੂ"],["Ø",""],["ˆ","ਂ"],["¤","ੱ"],["a","ੳ"],["A","ਅ"],["b","ਬ"],["B","ਭ"],["c","ਚ"],["C","ਛ"],["d","ਦ"],["D","ਧ"],["e","ੲ"],["E","ਓ"],["f","ਡ"],["F","ਢ"],["g","ਗ"],["G","ਘ"],["h","ਹ"],["j","ਜ"],["J","ਝ"],["k","ਕ"],["K","ਖ"],["l","ਲ"],["L","ਲ਼"],["m","ਮ"],["n","ਨ"],["p","ਪ"],["P","ਫ"],["q","ਤ"],["Q","ਥ"],["r","ਰ"],["s","ਸ"],["S","ਸ਼"],["t","ਟ"],["T","ਠ"],["v","ਵ"],["V","ੜ"],["x","ਣ"],["X","ਯ"],["z","ਜ਼"],["Z","ਗ਼"],["1","੧"],["2","੨"],["3","੩"],["4","੪"],["5","੫"],["6","੬"],["^","ਖ਼"],["7","੭"],["&","ਫ਼"],["8","੮"],["9","੯"],["0","੦"],["[","।"],["]","॥"],["\\","ਞ"],["ï","ਯ"],["Ç","☬"],["¡","ੴ"],["æ","਼"],["‚","❁"]];
  for (const [from,to] of mappings) result=result.split(from).join(to); return result;
}
