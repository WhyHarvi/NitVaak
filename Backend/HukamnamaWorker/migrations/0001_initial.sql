CREATE TABLE IF NOT EXISTS shabad_fingerprints (
  shabad_id TEXT PRIMARY KEY NOT NULL,
  ang_start INTEGER NOT NULL,
  ang_end INTEGER NOT NULL,
  start_line_id TEXT NOT NULL,
  end_line_id TEXT NOT NULL,
  strict_fingerprint TEXT NOT NULL,
  relaxed_fingerprint TEXT NOT NULL,
  dataset_version TEXT NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_shabad_fingerprints_ang
  ON shabad_fingerprints (ang_start, ang_end);

CREATE TABLE IF NOT EXISTS hukamnamas (
  date TEXT PRIMARY KEY NOT NULL,
  ang INTEGER NOT NULL,
  shabad_id TEXT NOT NULL,
  start_line_id TEXT NOT NULL,
  end_line_id TEXT NOT NULL,
  source TEXT NOT NULL CHECK (source = 'sgpc'),
  source_url TEXT NOT NULL,
  source_post_id INTEGER NOT NULL,
  source_published_at TEXT NOT NULL,
  source_digest TEXT NOT NULL,
  dataset_version TEXT NOT NULL,
  match_method TEXT NOT NULL CHECK (match_method IN ('strict', 'relaxed')),
  verified_at TEXT NOT NULL,
  FOREIGN KEY (shabad_id) REFERENCES shabad_fingerprints (shabad_id)
);

CREATE TABLE IF NOT EXISTS ingestion_attempts (
  id TEXT PRIMARY KEY NOT NULL,
  target_date TEXT NOT NULL,
  attempted_at TEXT NOT NULL,
  status TEXT NOT NULL CHECK (status IN ('verified', 'not-published', 'rejected', 'error', 'already-verified')),
  reason TEXT NOT NULL,
  source_url TEXT
);

CREATE INDEX IF NOT EXISTS idx_ingestion_attempts_date
  ON ingestion_attempts (target_date, attempted_at DESC);
