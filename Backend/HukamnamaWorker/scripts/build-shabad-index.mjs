#!/usr/bin/env node

import { execFileSync } from "node:child_process";
import { createHash } from "node:crypto";
import { mkdirSync, writeFileSync } from "node:fs";
import { dirname, resolve } from "node:path";
import { fileURLToPath } from "node:url";

const directory = dirname(fileURLToPath(import.meta.url));
const workerRoot = resolve(directory, "..");
const repositoryRoot = resolve(workerRoot, "../..");
const databasePath = resolve(repositoryRoot, "NitVaak/Data/Sources/gurbani.sqlite");
const outputPath = resolve(workerRoot, "seed/shabad-index.sql");
const datasetVersion = "4.8.7";

const query = `
SELECT sh.id AS shabad_id,
       li.id AS line_id,
       li.source_page AS ang,
       li.gurmukhi AS source_text,
       li.order_id AS line_order
  FROM shabads sh
  JOIN sources so ON so.id = sh.source_id
  JOIN lines li ON li.shabad_id = sh.id
 WHERE so.name_english = 'Sri Guru Granth Sahib Ji'
 ORDER BY sh.order_id, li.order_id;
`;

const raw = execFileSync("sqlite3", ["-json", databasePath, query], {
  encoding: "utf8",
  maxBuffer: 64 * 1024 * 1024,
});
const rows = JSON.parse(raw);
if (!Array.isArray(rows) || rows.length === 0) throw new Error("No SGGS lines were exported.");

const shabads = new Map();
for (const row of rows) {
  if (typeof row.shabad_id !== "string" || typeof row.line_id !== "string" ||
      typeof row.ang !== "number" || typeof row.source_text !== "string") {
    throw new Error("Unexpected Shabad OS row shape.");
  }
  const existing = shabads.get(row.shabad_id) ?? {
    id: row.shabad_id,
    startAng: row.ang,
    endAng: row.ang,
    startLineID: row.line_id,
    endLineID: row.line_id,
    lines: [],
    units: [],
  };
  existing.startAng = Math.min(existing.startAng, row.ang);
  existing.endAng = Math.max(existing.endAng, row.ang);
  existing.endLineID = row.line_id;
  existing.lines.push(toUnicode(row.source_text));
  existing.units.push({ id: row.line_id, ang: row.ang });
  shabads.set(row.shabad_id, existing);
}

const statements = [
  "-- Generated from the pinned read-only Shabad OS 4.8.7 database.",
  "-- Contains identifiers and one-way fingerprints only; no Gurbani body text.",
  "DELETE FROM shabad_fingerprints WHERE dataset_version = '4.8.7';",
];
let values = [];
for (const shabad of shabads.values()) {
  const body = shabad.lines.join("\n");
  values.push(`(${[
    sql(shabad.id),
    shabad.startAng,
    shabad.endAng,
    sql(shabad.startLineID),
    sql(shabad.endLineID),
    sql(digest(strictComparable(body))),
    sql(digest(relaxedComparable(body))),
    sql(datasetVersion),
  ].join(", ")})`);
  if (values.length === 100) flushValues();
}
flushValues();

mkdirSync(dirname(outputPath), { recursive: true });
writeFileSync(outputPath, statements.join("\n") + "\n", "utf8");
const clauseStatements = [
  "-- Generated from the pinned read-only Shabad OS 4.8.7 database.",
  "-- Contains identifiers and one-way fingerprints only; no Gurbani body text.",
  "DELETE FROM shabad_clauses WHERE dataset_version = '4.8.7';",
];
[...shabads.values()].forEach((shabad, position) => {
  clauseStatements.push(
    "INSERT INTO shabad_clauses (shabad_id, position, ang_start, ang_end, clauses, dataset_version) VALUES (" +
    [sql(shabad.id), position, shabad.startAng, shabad.endAng, sql(JSON.stringify(clausesOf(shabad))), sql(datasetVersion)].join(", ") +
    ");"
  );
});
writeFileSync(resolve(workerRoot, "seed/clause-index.sql"), clauseStatements.join("\n") + "\n", "utf8");
console.log(`Generated ${shabads.size} Shabad fingerprints at ${outputPath}`);

/// The text between ॥ marks, as [hash, length, ang, line it opens, line it closes].
/// A clause can run over several lines, so line ids are "" where it doesn't meet an edge.
/// Must compare the same way as src/clauses.ts.
function clausesOf(shabad) {
  const clauses = [];
  let text = "";
  let opensLine = "";
  let ang = 0;
  shabad.lines.forEach((line, index) => {
    const { id, ang: lineAng } = shabad.units[index];
    const parts = strictComparable(line).split(/॥|।।|\|\||(?=ੴ)/u);
    let isFirst = true;
    const isLastLine = index === shabad.lines.length - 1;
    parts.forEach((part, partIndex) => {
      const relaxed = relaxedComparable(part);
      if (relaxed) {
        if (!text) {
          opensLine = isFirst ? id : "";
          ang = lineAng;
        }
        text += relaxed;
        isFirst = false;
      }
      const isEnd = partIndex < parts.length - 1 || isLastLine;
      if (isEnd && text) {
        const closes = parts.slice(partIndex + 1).every(rest => !relaxedComparable(rest));
        clauses.push([digest(text).slice(0, 16), Array.from(text).length, ang, opensLine, closes ? id : ""]);
        text = "";
      }
    });
  });
  return clauses;
}

function flushValues() {
  if (values.length === 0) return;
  statements.push(
    "INSERT INTO shabad_fingerprints " +
    "(shabad_id, ang_start, ang_end, start_line_id, end_line_id, strict_fingerprint, relaxed_fingerprint, dataset_version) VALUES\n" +
    values.join(",\n") +
    "\nON CONFLICT(shabad_id) DO UPDATE SET\n" +
    "  ang_start=excluded.ang_start, ang_end=excluded.ang_end,\n" +
    "  start_line_id=excluded.start_line_id, end_line_id=excluded.end_line_id,\n" +
    "  strict_fingerprint=excluded.strict_fingerprint, relaxed_fingerprint=excluded.relaxed_fingerprint,\n" +
    "  dataset_version=excluded.dataset_version;"
  );
  values = [];
}

function digest(value) {
  return createHash("sha256").update(value, "utf8").digest("hex");
}

function strictComparable(text) {
  return text.normalize("NFC").replace(/\s/gu, "");
}

function relaxedComparable(text) {
  return strictComparable(text).replace(/[\u0964\u0965.,;:'"“”‘’…—–\-()[\]{}]/gu, "");
}

function sql(value) {
  return `'${String(value).replaceAll("'", "''")}'`;
}

function toUnicode(text) {
  const replacements = [
    [/i(.)/gu, "$1i"],
    [/®/gu, "R"],
    [/([iMµyY])([R®H§ÍÏçœ˜†])/gu, "$2$1"],
    [/([MµyY])([uU])/gu, "$2$1"],
    [/`([wWIoOyYR®H§´ÍÏçœ˜†uU])/gu, "$1`"],
    [/i([´Î])/gu, "$1i"],
    [/uo/gu, "ou"],
  ];
  const mappings = Object.entries({
    "ei":"ਇ","au":"ਉ","aU":"ਊ","eI":"ਈ","ey":"ਏ","Aw":"ਆ","AY":"ਐ","AO":"ਔ","AW":"ਆਂ","<>":"ੴ","ÅÆ":"ੴ","ƒ":"ਨੂੰ","†":"੍ਟ","˜":"੍ਨ","Î":"੍ਯ","î":"੍ਯ","ç":"੍ਚ","œ":"੍ਤ","M":"ੰ","H":"੍ਹ","§":"੍ਹੂ","i":"ਿ","I":"ੀ","u":"ੁ","U":"ੂ","y":"ੇ","Y":"ੈ","N":"ਂ","o":"ੋ","O":"ੌ","R":"੍ਰ","W":"ਾਂ","w":"ਾ","®":"੍ਰ","´":"ੵ","Ï":"ੵ","µ":"ੰ","μ":"ੰ","@":"ੑ","`":"ੱ","~":"ੱ","Í":"੍ਵ","Ú":"ਃ","ü":"ੁ","|":"ਙ","¨":"ੂ","Ø":"","ˆ":"ਂ","¤":"ੱ","a":"ੳ","A":"ਅ","b":"ਬ","B":"ਭ","c":"ਚ","C":"ਛ","d":"ਦ","D":"ਧ","e":"ੲ","E":"ਓ","f":"ਡ","F":"ਢ","g":"ਗ","G":"ਘ","h":"ਹ","j":"ਜ","J":"ਝ","k":"ਕ","K":"ਖ","l":"ਲ","L":"ਲ਼","m":"ਮ","n":"ਨ","p":"ਪ","P":"ਫ","q":"ਤ","Q":"ਥ","r":"ਰ","s":"ਸ","S":"ਸ਼","t":"ਟ","T":"ਠ","v":"ਵ","V":"ੜ","x":"ਣ","X":"ਯ","z":"ਜ਼","Z":"ਗ਼","1":"੧","2":"੨","3":"੩","4":"੪","5":"੫","6":"੬","^":"ਖ਼","7":"੭","&":"ਫ਼","8":"੮","9":"੯","0":"੦","[":"।","]":"॥","Ò":"॥","\\":"ਞ","ï":"ਯ","Ç":"☬","¡":"ੴ","æ":"਼","‚":"❁"
  });
  let result = text;
  for (const [pattern, replacement] of replacements) result = result.replace(pattern, replacement);
  for (const [source, replacement] of mappings) result = result.replaceAll(source, replacement);
  return result;
}
