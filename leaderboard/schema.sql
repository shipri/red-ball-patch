DROP TABLE IF EXISTS runs;
DROP TABLE IF EXISTS levels;
DROP TABLE IF EXISTS throttle;

CREATE TABLE levels (
  id         INTEGER PRIMARY KEY AUTOINCREMENT,
  name       TEXT    NOT NULL,
  creator    TEXT    NOT NULL,
  code       TEXT    NOT NULL,
  token      TEXT    NOT NULL,
  ip         TEXT,
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL DEFAULT 0
);

CREATE INDEX idx_levels_token   ON levels (token, id);
CREATE INDEX idx_levels_created ON levels (created_at);
CREATE INDEX idx_levels_name    ON levels (name);

CREATE TABLE runs (
  id         INTEGER PRIMARY KEY AUTOINCREMENT,
  level      INTEGER NOT NULL REFERENCES levels (id) ON DELETE CASCADE,
  code       TEXT    NOT NULL,
  name       TEXT    NOT NULL,
  time_ms    INTEGER NOT NULL,
  deaths     INTEGER NOT NULL DEFAULT 0,
  replay     TEXT    NOT NULL,
  client     TEXT,
  token      TEXT    NOT NULL,
  sample_ms  INTEGER NOT NULL DEFAULT 100,
  ip         TEXT,
  created_at INTEGER NOT NULL
);

CREATE UNIQUE INDEX idx_runs_level_name ON runs (level, name);
CREATE INDEX        idx_runs_level_time ON runs (level, time_ms);

CREATE TABLE IF NOT EXISTS players (
  name       TEXT PRIMARY KEY,
  token      TEXT    NOT NULL,
  created_at INTEGER NOT NULL
);

CREATE TABLE IF NOT EXISTS throttle (
  who TEXT PRIMARY KEY,
  at  INTEGER NOT NULL
);
