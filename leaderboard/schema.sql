CREATE TABLE IF NOT EXISTS levels (
  id         INTEGER PRIMARY KEY AUTOINCREMENT,
  name       TEXT    NOT NULL,
  creator    TEXT    NOT NULL,
  code       TEXT    NOT NULL,
  token      TEXT,
  ip         TEXT,
  created_at INTEGER NOT NULL
);

CREATE TABLE IF NOT EXISTS runs (
  id         INTEGER PRIMARY KEY AUTOINCREMENT,
  level,
  name       TEXT    NOT NULL,
  time_ms    INTEGER NOT NULL,
  deaths     INTEGER NOT NULL DEFAULT 0,
  replay     TEXT    NOT NULL,
  client     TEXT,
  token      TEXT,
  sample_ms  INTEGER NOT NULL DEFAULT 100,
  ip         TEXT,
  created_at INTEGER NOT NULL
);

CREATE TABLE IF NOT EXISTS players (
  name       TEXT PRIMARY KEY,
  token      TEXT    NOT NULL,
  created_at INTEGER NOT NULL
);

CREATE TABLE IF NOT EXISTS throttle (
  who TEXT PRIMARY KEY,
  at  INTEGER NOT NULL
);

DROP TABLE IF EXISTS levels_new;
DROP TABLE IF EXISTS runs_new;

CREATE TABLE levels_new (
  id         INTEGER PRIMARY KEY AUTOINCREMENT,
  name       TEXT    NOT NULL,
  creator    TEXT    NOT NULL,
  code       TEXT    NOT NULL,
  token      TEXT    NOT NULL,
  ip         TEXT,
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL DEFAULT 0
);

CREATE TABLE runs_new (
  id         INTEGER PRIMARY KEY AUTOINCREMENT,
  level      INTEGER NOT NULL,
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

INSERT INTO levels_new (id, name, creator, code, token, ip, created_at, updated_at)
SELECT id, name, creator, code, COALESCE(token, ''), ip, created_at, created_at
FROM levels;

INSERT INTO runs_new (id, level, code, name, time_ms, deaths, replay, client, token, sample_ms, ip, created_at)
SELECT r.id,
       COALESCE((SELECT l.id   FROM levels_new l WHERE l.id = r.level),
                (SELECT l.id   FROM levels_new l WHERE l.code = r.level),
                r.level),
       COALESCE((SELECT l.code FROM levels_new l WHERE l.id = r.level),
                (SELECT l.code FROM levels_new l WHERE l.code = r.level),
                ''),
       r.name,
       r.time_ms,
       COALESCE(r.deaths, 0),
       r.replay,
       r.client,
       COALESCE(r.token, ''),
       COALESCE(r.sample_ms, 100),
       r.ip,
       COALESCE(r.created_at, 0)
FROM runs r;

DELETE FROM runs_new
WHERE id NOT IN (
  SELECT id FROM runs_new r
  WHERE r.id = (
    SELECT x.id FROM runs_new x
    WHERE x.level = r.level AND x.name = r.name
    ORDER BY x.time_ms ASC, x.id ASC
    LIMIT 1
  )
);

DROP TABLE runs;
DROP TABLE levels;
ALTER TABLE levels_new RENAME TO levels;
ALTER TABLE runs_new RENAME TO runs;

CREATE UNIQUE INDEX IF NOT EXISTS idx_runs_level_name ON runs (level, name);
CREATE INDEX IF NOT EXISTS idx_runs_level_time ON runs (level, time_ms);
CREATE INDEX IF NOT EXISTS idx_levels_token    ON levels (token, id);
CREATE INDEX IF NOT EXISTS idx_levels_created  ON levels (created_at);
CREATE INDEX IF NOT EXISTS idx_levels_name     ON levels (name);
