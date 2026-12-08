-- Red Ball leaderboard: one table of runs, one of throttles, one of players.
-- A database from an older worker only needs the two lines the worker adds for
-- itself (token, sample_ms) -- it does that on its first request.
-- Paste this into the D1 console for the database the worker is bound to.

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
-- The worker also makes this table itself on first use, so pasting this is
-- only needed if you want it up front.
CREATE TABLE IF NOT EXISTS players (
  name       TEXT PRIMARY KEY,
  token      TEXT    NOT NULL,
  created_at INTEGER NOT NULL
);
