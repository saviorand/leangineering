CREATE TABLE signups (
  id INTEGER PRIMARY KEY,
  created_at TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%SZ', 'now')),
  email TEXT NOT NULL,
  language TEXT,
  problem TEXT,
  payer TEXT,
  price TEXT,
  advanced INTEGER NOT NULL DEFAULT 0,
  ref TEXT
);
