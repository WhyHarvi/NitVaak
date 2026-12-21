-- Lets a Hukamnama match as a run of consecutive lines: a salok with its pauri, or
-- part of a database entry. `clauses` holds one-way fingerprints only, no Gurbani text.
CREATE TABLE IF NOT EXISTS shabad_clauses (
  shabad_id TEXT PRIMARY KEY NOT NULL,
  position INTEGER NOT NULL,
  ang_start INTEGER NOT NULL,
  ang_end INTEGER NOT NULL,
  clauses TEXT NOT NULL,
  dataset_version TEXT NOT NULL
);

-- NULL when the whole Shabad matched; otherwise which line-by-line rule did.
ALTER TABLE hukamnamas ADD COLUMN match_detail TEXT;
