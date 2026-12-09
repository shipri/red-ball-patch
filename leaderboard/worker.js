/**
 * Red Ball — leaderboard for levels made in the editor.
 *
 * One Cloudflare Worker in front of one D1 database.  A run is filed under the
 * level's own text code, so every level anybody shares gets its own table
 * without the worker knowing anything about levels.
 *
 *   GET  /health                     -> { ok: true }
 *   GET  /crossdomain.xml            -> the Flash policy that allows the game
 *   GET  /top?level=<code>&limit=20  -> { level, runs: [{ id, name, time_ms }] }
 *   GET  /replay?id=<run>            -> { id, level, name, time_ms, replay }
 *   POST /submit                     -> body: { level, name, time_ms, deaths,
 *                                               replay, token, sample_ms }
 *                                       -> { ok: true, id, rank, name }
 *   POST /wipe                       -> body: { level, token, name }
 *                                       -> { ok: true, deleted }
 *
 * Levels have IDs now, the way a game like this shares them: a level is still
 * its code -- the long text is the whole level -- but publishing puts the code
 * behind a short ID anyone can type.  Boards of published levels are filed
 * under that ID, so all a level's runs land on one board.
 *
 *   POST /publish                    -> body: { code, name, creator, token }
 *                                       -> { ok: true, id, name, creator }
 *   GET  /level?id=<id>              -> { ok: true, id, name, creator, code,
 *                                         created_at }
 *
 * The replay is the world: a header record (the level's code, the spacing, how
 * many parts there are) and then a sample every `sample_ms` -- the ball's x, y,
 * angle and keys, then every part that moved since the sample before -- all
 * plain numbers joined by "," and ";".  It is checked for shape and size here
 * and nothing else: this is a friendly board, not an anti-cheat service.
 *
 * Names are claimed.  The first token to send a name owns it, and anybody
 * else arriving with the same name is filed as name_2, name_3 and so on, so a
 * board row always means one player.
 *
 * A player has one row per level -- their best.  A better run replaces it, a
 * worse one is answered with the row that stands, and nothing piles up.
 *
 * A replay is samples at a known spacing (`sample_ms`, 100ms in the game), so
 * it plays at the speed it was run whatever the player's frame rate is.
 *
 * Bindings: DB, a D1 database.  Run schema.sql against it once.
 */

const MAX_BODY = 96 * 1024;
const MAX_TOKEN = 32;
const MAX_REPLAY = 80 * 1024;
const MAX_SAMPLES = 6000;
const MAX_NAME = 16;
const MIN_TIME = 1000;
const MAX_TIME = 3600 * 1000;
const MAX_LEVEL = 600;
const MAX_CODE = 60000;
const MIN_ID = 4;
const MAX_ID = 12;
const LIMIT = 20;
const MIN_SAMPLE_MS = 10;
const MAX_SAMPLE_MS = 1000;
const THROTTLE_MS = 4000;

const CORS = {
  "access-control-allow-origin": "*",
  "access-control-allow-methods": "GET, POST, OPTIONS",
  "access-control-allow-headers": "content-type",
  "access-control-max-age": "86400"
};

function json(body, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { "content-type": "application/json; charset=utf-8", "cache-control": "no-store", ...CORS }
  });
}

function bad(why, status = 400) {
  return json({ ok: false, error: why }, status);
}

/**
 * A board key: a level's code, or the short ID a published level got.  Both
 * are lower-case letters and digits, so a board filed before levels had IDs is
 * still found under the code it was filed with.
 */
function cleanLevel(value) {
  if (typeof value !== "string") return null;
  const level = value.trim().toLowerCase();
  // a published level's ID is a number, and one digit is a level
  if (/^\d{1,9}$/.test(level)) return level;
  if (level.length < MIN_ID || level.length > MAX_LEVEL) return null;
  if (!/^[0-9a-z]+$/.test(level)) return null;
  return level;
}

/**
 * A published level's ID: what /publish hands out.  IDs are numbers now -- the
 * first level published is 1, the next 2 -- so they are short, and saying one
 * out loud cannot be misheard.  The letters are still taken: a database from
 * the first cut of this has five-letter IDs in it, and those keep working.
 */
function cleanId(value) {
  if (typeof value !== "string") return null;
  const id = value.trim().toLowerCase().replace(/[^0-9a-z]/g, "");
  if (/^\d{1,9}$/.test(id)) return id;
  if (id.length < MIN_ID || id.length > MAX_ID) return null;
  return id;
}

/** A name: letters, digits, spaces and _ - . up to 16 characters. */
function cleanName(value) {
  if (typeof value !== "string") return null;
  const name = value.replace(/\s+/g, " ").trim();
  if (name.length < 1 || name.length > MAX_NAME) return null;
  if (!/^[\p{L}\p{N}][\p{L}\p{N} _.\-]*$/u.test(name)) return null;
  return name;
}

/** The ball's track: "x,y;x,y;..." */
function cleanReplay(value) {
  if (typeof value !== "string") return null;
  const replay = value.trim();
  if (replay.length < 6 || replay.length > MAX_REPLAY) return null;
  // One sample is the ball's x,y and then a pair per moving part, so a sample
  // is two numbers or more; samples are split by ";" and nothing else is said.
  if (!/^-?\d{1,5}(,-?\d{1,5})*(;-?\d{1,5}(,-?\d{1,5})*)*;?$/.test(replay)) return null;
  if (replay.split(";").length > MAX_SAMPLES) return null;
  return replay;
}

function intIn(value, low, high) {
  const n = typeof value === "number" ? value : Number(value);
  if (!Number.isFinite(n)) return null;
  const i = Math.round(n);
  if (i < low || i > high) return null;
  return i;
}

function limitOf(value) {
  const n = intIn(value, 1, LIMIT);
  return n == null ? 10 : n;
}

export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    const route = url.pathname.replace(/\/+$/, "") || "/";

    if (request.method === "OPTIONS") {
      return new Response(null, { status: 204, headers: CORS });
    }
    // Flash Player asks for this before it will talk to another domain.
    if (route === "/crossdomain.xml") {
      return new Response(
        '<?xml version="1.0"?>\n' +
          '<!DOCTYPE cross-domain-policy SYSTEM "http://www.adobe.com/xml/dtds/cross-domain-policy.dtd">\n' +
          '<cross-domain-policy>\n  <allow-access-from domain="*" />\n</cross-domain-policy>\n',
        { headers: { "content-type": "text/x-cross-domain-policy", "access-control-allow-origin": "*", ...CORS } }
      );
    }
    if (!env || !env.DB) {
      return bad("no database bound — add a D1 binding named DB", 500);
    }

    try {
      if (route === "/" || route === "/health") {
        return json({ ok: true, service: "red-ball leaderboard", version: 1 });
      }
      if (route === "/top" && request.method === "GET") {
        return await top(url, env);
      }
      if (route === "/replay" && request.method === "GET") {
        return await replay(url, env);
      }
      if (route === "/submit" && request.method === "POST") {
        return await submit(request, env);
      }
      if (route === "/wipe" && request.method === "POST") {
        return await wipe(request, env);
      }
      if (route === "/publish" && request.method === "POST") {
        return await publish(request, env);
      }
      if (route === "/level" && request.method === "GET") {
        return await level(url, env);
      }
      return bad("no such thing", 404);
    } catch (e) {
      return bad("the board broke: " + (e && e.message ? e.message : String(e)), 500);
    }
  }
};

/** Every player's best run on a level, fastest first. */
async function top(url, env) {
  const level = cleanLevel(url.searchParams.get("level"));
  if (!level) return bad("that is not a level code");
  const limit = limitOf(url.searchParams.get("limit"));

  // Each name once, on its fastest run -- and that run's own id, so WATCH
  // shows the replay the time belongs to.
  const { results } = await env.DB.prepare(
    "SELECT id, name, time_ms FROM (" +
      "SELECT id, name, time_ms, " +
      "ROW_NUMBER() OVER (PARTITION BY name ORDER BY time_ms ASC, id ASC) AS place " +
      "FROM runs WHERE level = ?" +
      ") WHERE place = 1 ORDER BY time_ms ASC, name ASC LIMIT ?"
  )
    .bind(level, limit)
    .all();

  return json({ ok: true, level, runs: results || [] });
}

async function replay(url, env) {
  const id = intIn(url.searchParams.get("id"), 1, Number.MAX_SAFE_INTEGER);
  if (id == null) return bad("which run?");
  await ensureColumns(env);
  const row = await env.DB.prepare("SELECT id, level, name, time_ms, deaths, replay, sample_ms FROM runs WHERE id = ?")
    .bind(id)
    .first();
  if (!row) return bad("no such run", 404);
  // runs filed before the spacing was recorded were sampled every third frame
  // of a 30fps game
  const sampleMs = row.sample_ms == null ? 100 : row.sample_ms;
  return json({
    ok: true,
    id: row.id,
    level: row.level,
    name: row.name,
    time_ms: row.time_ms,
    deaths: row.deaths,
    replay: row.replay,
    sample_ms: sampleMs
  });
}

async function submit(request, env) {
  const text = await request.text();
  if (text.length > MAX_BODY) return bad("that is too big", 413);

  let body;
  try {
    body = JSON.parse(text);
  } catch (e) {
    return bad("that is not JSON");
  }

  const level = cleanLevel(body.level);
  const name = cleanName(body.name);
  const time = intIn(body.time_ms, MIN_TIME, MAX_TIME);
  const deaths = intIn(body.deaths == null ? 0 : body.deaths, 0, 999);
  const replayText = cleanReplay(body.replay);
  const client = typeof body.client === "string" ? body.client.slice(0, 40) : "";
  const token = typeof body.token === "string" ? body.token.replace(/[^0-9a-zA-Z]/g, "").slice(0, MAX_TOKEN) : "";
  const sampleMs = intIn(body.sample_ms == null ? 100 : body.sample_ms, MIN_SAMPLE_MS, MAX_SAMPLE_MS);

  if (!level) return bad("that is not a level code");
  if (!name) return bad("a name is 1 to 16 letters, spaces, _ - or .");
  if (time == null) return bad("that time makes no sense");
  if (replayText == null) return bad("that replay makes no sense");
  if (deaths == null) return bad("deaths?");
  if (token.length < 8) return bad("no player token — this game is older than the board");
  if (sampleMs == null) return bad("that replay spacing makes no sense");

  await ensureColumns(env);

  const ip = request.headers.get("cf-connecting-ip") || "";
  const now = Date.now();

  // One submission every few seconds is all a person needs.
  const gate = await env.DB.prepare("SELECT at FROM throttle WHERE who = ?").bind(ip || name).first();
  if (gate && now - Number(gate.at) < THROTTLE_MS) {
    return bad("easy — wait a few seconds", 429);
  }

  // Whose name is it?  The first token to send it keeps it; anyone else is
  // filed as name_2, name_3 ... so one row is always one player.
  const filed = await claimName(env, name, token, now);
  if (filed == null) return bad("that name is taken", 409);

  // One row per player per level: the board keeps the best run, not every
  // attempt.  A run that is not better is not filed -- the old row answers for
  // the player -- and a better one deletes the old row as it goes in.
  const previous = await env.DB.prepare(
    "SELECT id, time_ms FROM runs WHERE level = ? AND name = ? ORDER BY time_ms ASC, id ASC LIMIT 1"
  )
    .bind(level, filed)
    .first();

  if (previous && Number(previous.time_ms) <= time) {
    await env.DB.prepare(
      "INSERT INTO throttle (who, at) VALUES (?, ?) " +
        "ON CONFLICT(who) DO UPDATE SET at = excluded.at"
    )
      .bind(ip || name, now)
      .run();
    const held = await rankOf(env, level, Number(previous.time_ms));
    return json({ ok: true, id: previous.id, rank: held, name: filed, kept: true });
  }

  if (previous) {
    await env.DB.prepare("DELETE FROM runs WHERE level = ? AND name = ?")
      .bind(level, filed)
      .run();
  }

  const inserted = await env.DB.prepare(
    "INSERT INTO runs (level, name, time_ms, deaths, replay, client, ip, created_at, token, sample_ms) " +
      "VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)"
  )
    .bind(level, filed, time, deaths, replayText, client, ip ? ip.slice(0, 64) : null, now, token, sampleMs)
    .run();

  await env.DB.prepare(
    "INSERT INTO throttle (who, at) VALUES (?, ?) " +
      "ON CONFLICT(who) DO UPDATE SET at = excluded.at"
  )
    .bind(ip || name, now)
    .run();

  const id = inserted && inserted.meta ? inserted.meta.last_row_id : null;

  const rank = await rankOf(env, level, time);

  return json({ ok: true, id, rank, name: filed });
}

/** Where a time sits: one better than the number of players who are faster. */
async function rankOf(env, level, time) {
  const faster = await env.DB.prepare(
    "SELECT COUNT(DISTINCT name) AS n FROM runs WHERE level = ? AND time_ms < ?"
  )
    .bind(level, time)
    .first();
  return (faster && Number(faster.n) || 0) + 1;
}

/**
 * A run, taken back: everything this token filed on one level.  A row filed
 * before tokens were kept is matched by the name the token owns.
 */
async function wipe(request, env) {
  const text = await request.text();
  if (text.length > MAX_BODY) return bad("that is too big", 413);

  let body;
  try {
    body = JSON.parse(text);
  } catch (e) {
    return bad("that is not JSON");
  }

  const level = cleanLevel(body.level);
  if (!level) return bad("that is not a level code");
  const token = typeof body.token === "string" ? body.token.replace(/[^0-9a-zA-Z]/g, "").slice(0, MAX_TOKEN) : "";
  if (token.length < 8) return bad("no player token — this game is older than the board");
  const name = cleanName(body.name);

  await ensureColumns(env);
  const mine = name == null ? null : await env.DB.prepare("SELECT token FROM players WHERE name = ?").bind(name).first();
  const owned = mine && mine.token === token ? name : null;

  const removed = owned == null
    ? await env.DB.prepare("DELETE FROM runs WHERE level = ? AND token = ?").bind(level, token).run()
    : await env.DB.prepare("DELETE FROM runs WHERE level = ? AND (token = ? OR (token IS NULL AND name = ?))")
        .bind(level, token, owned)
        .run();

  const deleted = removed && removed.meta && removed.meta.changes != null ? Number(removed.meta.changes) : 0;
  return json({ ok: true, deleted });
}

/** The table of who owns which name; made on first use if it is not there. */
let tableReady = false;

async function ensurePlayers(env) {
  if (tableReady) return;
  await env.DB.prepare(
    "CREATE TABLE IF NOT EXISTS players (name TEXT PRIMARY KEY, token TEXT NOT NULL, created_at INTEGER NOT NULL)"
  ).run();
  tableReady = true;
}

/**
 * Columns added after the first version of this worker.  A database made from
 * the first schema.sql gets them here instead of needing a migration by hand;
 * "duplicate column" errors mean they are already there and are expected.
 */
let columnsReady = false;

/**
 * Publish a level: keep its code under a fresh ID and hand the ID back.
 *
 * The code is the level; this only puts a short name on it.  Publishing the
 * same code twice gives two IDs -- which is what a level edited and published
 * again is: two levels that were once the same.
 */
async function publish(request, env) {
  const text = await request.text();
  if (text.length > MAX_BODY) return bad("that is too big", 413);

  let body;
  try {
    body = JSON.parse(text);
  } catch (e) {
    return bad("that is not JSON");
  }

  const code = typeof body.code === "string" ? body.code.trim().toLowerCase() : "";
  if (!code || code.length < 10 || code.length > MAX_CODE || !/^rb1l[0-9a-z]+$/.test(code)) {
    return bad("that is not a level code");
  }
  const name = cleanName(body.name == null ? "" : body.name) || "UNTITLED";
  const creator = cleanName(body.creator == null ? "" : body.creator) || "ANON";
  // a token is not asked for here: a level is not a score, and a player who
  // has never sent a run can still publish one
  const token = typeof body.token === "string" ? body.token.replace(/[^0-9a-zA-Z]/g, "").slice(0, MAX_TOKEN) : "";

  await ensureColumns(env);

  const ip = request.headers.get("cf-connecting-ip") || "";
  const now = Date.now();
  const gate = await env.DB.prepare("SELECT at FROM throttle WHERE who = ?").bind(ip || creator).first();
  if (gate && now - Number(gate.at) < THROTTLE_MS) {
    return bad("easy — wait a few seconds", 429);
  }

  // the number comes from the table itself, so two publishes at once cannot
  // take the same one: SQLite hands out the row id, and it only goes up
  let id = null;
  try {
    const res = await env.DB.prepare(
      "INSERT INTO levels (name, creator, code, token, ip, created_at) VALUES (?, ?, ?, ?, ?, ?)"
    )
      .bind(name, creator, code, token, ip ? ip.slice(0, 64) : null, now)
      .run();
    const row = res && res.meta ? res.meta.last_row_id : null;
    id = row == null ? null : String(row);
  } catch (e) {
    return bad("the levels table is not ready — paste schema.sql into the database", 503);
  }
  if (id == null) return bad("the level did not get an ID — try again", 503);

  await env.DB.prepare(
    "INSERT INTO throttle (who, at) VALUES (?, ?) ON CONFLICT(who) DO UPDATE SET at = excluded.at"
  )
    .bind(ip || creator, now)
    .run();

  return json({ ok: true, id, name, creator });
}

/** One published level, by ID: its code travels back so it can be played. */
async function level(url, env) {
  const id = cleanId(url.searchParams.get("id"));
  if (!id) return bad("an ID is a few letters and digits");
  await ensureColumns(env);
  const row = await env.DB.prepare(
    "SELECT id, name, creator, code, created_at FROM levels WHERE id = ?"
  )
    .bind(id)
    .first();
  if (!row) return bad("no level with that ID", 404);
  return json({
    ok: true,
    id: row.id,
    name: row.name,
    creator: row.creator,
    code: row.code,
    created_at: Number(row.created_at)
  });
}

async function ensureColumns(env) {
  if (columnsReady) return;
  await ensurePlayers(env);
  try {
    await env.DB.prepare(
      "CREATE TABLE IF NOT EXISTS levels (" +
        "id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL, creator TEXT NOT NULL, " +
        "code TEXT NOT NULL, token TEXT, ip TEXT, created_at INTEGER NOT NULL)"
    ).run();
  } catch (e) {
    // already there
  }
  for (const sql of ["ALTER TABLE runs ADD COLUMN token TEXT", "ALTER TABLE runs ADD COLUMN sample_ms INTEGER"]) {
    try {
      await env.DB.prepare(sql).run();
    } catch (e) {
      // already there
    }
  }
  columnsReady = true;
}

/**
 * The name this token is filed under: its own if it got there first, otherwise
 * the first of name_2, name_3 ... that is free or already its own.  null when
 * a hundred of them are taken.
 */
async function claimName(env, name, token, now) {
  await ensurePlayers(env);

  const owner = await env.DB.prepare("SELECT token FROM players WHERE name = ?").bind(name).first();
  if (!owner) {
    return insertClaim(env, name, token, now) ? name : claimName(env, name, token, now);
  }
  if (owner.token === token) return name;

  for (let n = 2; n < 100; n++) {
    const suffix = "_" + n;
    const candidate = name.slice(0, MAX_NAME - suffix.length) + suffix;
    const other = await env.DB.prepare("SELECT token FROM players WHERE name = ?").bind(candidate).first();
    if (!other) {
      if (insertClaim(env, candidate, token, now)) return candidate;
      continue;
    }
    if (other.token === token) return candidate;
  }
  return null;
}

/** One attempt at taking a name; false when somebody got there first. */
async function insertClaim(env, name, token, now) {
  try {
    await env.DB.prepare("INSERT INTO players (name, token, created_at) VALUES (?, ?, ?)").bind(name, token, now).run();
    return true;
  } catch (e) {
    return false;
  }
}
