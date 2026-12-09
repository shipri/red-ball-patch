-- Red Ball leaderboard: levels, runs, throttles, players.
--
-- **This version starts the database again.**  Runs used to be filed under a
-- level's text code; they are filed under a level's ID now, so every board is
-- keyed differently and the old rows would never be seen again.  The first
-- block drops them; paste the whole file into the D1 console once.
--
-- It is the first statements below, and they are meant to run: paste this
-- file into the database console and the boards start clean.  (IF EXISTS
-- keeps them harmless on a database that never had either table.)  Levels go
-- too, because this cut numbers them 1, 2, 3 ... from a fresh table.

DROP TABLE IF EXISTS runs;
DROP TABLE IF EXISTS levels;

-- Levels as things with an ID: publishing a level keeps its code under a short
-- number anybody can type in -- 1 for the first, 2 for the next -- and a
-- level's board is filed under that number.
CREATE TABLE IF NOT EXISTS levels (
  id         INTEGER PRIMARY KEY AUTOINCREMENT,
  name       TEXT    NOT NULL,
  creator    TEXT    NOT NULL,
  code       TEXT    NOT NULL,
  token      TEXT,
  ip         TEXT,
  created_at INTEGER NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_levels_creator ON levels (creator, created_at);

-- One row per player per level (their best): `level` is a published level's ID
-- or, for a level that was never published, its code.
CREATE TABLE IF NOT EXISTS runs (
  id         INTEGER PRIMARY KEY AUTOINCREMENT,
  level      TEXT    NOT NULL,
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

CREATE INDEX IF NOT EXISTS idx_runs_level_time ON runs (level, time_ms);
CREATE INDEX IF NOT EXISTS idx_runs_level_name ON runs (level, name);

CREATE TABLE IF NOT EXISTS throttle (
  who TEXT PRIMARY KEY,
  at  INTEGER NOT NULL
);

-- Who owns which name.  A player's copy of the game makes a random token once;
-- the first token to send a name keeps it, and anyone else who sends the same
-- name is filed as name_2, name_3 ... so a row is always one player.
CREATE TABLE IF NOT EXISTS players (
  name       TEXT PRIMARY KEY,
  token      TEXT    NOT NULL,
  created_at INTEGER NOT NULL
);
