const MAX_BODY = 96 * 1024;
const MAX_TOKEN = 32;
const MAX_REPLAY = 80 * 1024;
const MAX_SAMPLES = 6000;
const MAX_NAME = 16;
const MIN_TIME = 1;
const MAX_TIME = 3600 * 1000;
const MAX_CODE = 60000;
const LIMIT = 20;
const LIST_LIMIT = 50;
const MIN_SAMPLE_MS = 10;
const MAX_SAMPLE_MS = 1000;
const THROTTLE_MS = 4000;
const MIN_TOKEN = 8;

const CORS = {
  "access-control-allow-origin": "*",
  "access-control-allow-methods": "GET, POST, OPTIONS",
  "access-control-allow-headers": "content-type",
  "access-control-max-age": "86400"
};

function json(body, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: {
      "content-type": "application/json; charset=utf-8",
      "cache-control": "no-store",
      ...CORS
    }
  });
}

function bad(why, status = 400) {
  return json({ ok: false, error: why }, status);
}

function cleanToken(value) {
  if (typeof value !== "string") return "";
  const token = value.replace(/[^0-9a-zA-Z]/g, "").slice(0, MAX_TOKEN);
  return token.length < MIN_TOKEN ? "" : token;
}

function cleanId(value) {
  if (typeof value !== "string" && typeof value !== "number") return null;
  const id = String(value).trim();
  if (!/^\d{1,9}$/.test(id)) return null;
  return Number(id);
}

function cleanCode(value) {
  if (typeof value !== "string") return null;
  const code = value.trim().toLowerCase();
  if (code.length < 10 || code.length > MAX_CODE) return null;
  if (!/^rb1l[0-9a-z]+$/.test(code)) return null;
  return code;
}

function cleanName(value) {
  if (typeof value !== "string") return null;
  const name = value.replace(/\s+/g, " ").trim();
  if (name.length < 1 || name.length > MAX_NAME) return null;
  if (!/^[\p{L}\p{N}][\p{L}\p{N} _.\\-]*$/u.test(name)) return null;
  return name;
}

function cleanReplay(value) {
  if (typeof value !== "string") return null;
  const replay = value.trim();
  if (replay.length < 6 || replay.length > MAX_REPLAY) return null;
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

function limitOf(value, fallback) {
  const n = intIn(value, 1, LIST_LIMIT);
  return n == null ? fallback : n;
}

async function bodyOf(request) {
  const text = await request.text();
  if (text.length > MAX_BODY) return { tooBig: true };
  try {
    return { body: JSON.parse(text) };
  } catch (e) {
    return { broken: true };
  }
}

let ready = false;

async function schema(env) {
  if (ready) return;
  const statements = [
    "CREATE TABLE IF NOT EXISTS levels (" +
      "id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL, creator TEXT NOT NULL, " +
      "code TEXT NOT NULL, token TEXT NOT NULL, ip TEXT, created_at INTEGER NOT NULL, " +
      "updated_at INTEGER NOT NULL DEFAULT 0)",
    "CREATE TABLE IF NOT EXISTS runs (" +
      "id INTEGER PRIMARY KEY AUTOINCREMENT, level INTEGER NOT NULL, code TEXT NOT NULL, " +
      "name TEXT NOT NULL, time_ms INTEGER NOT NULL, deaths INTEGER NOT NULL DEFAULT 0, " +
      "replay TEXT NOT NULL, client TEXT, token TEXT NOT NULL, " +
      "sample_ms INTEGER NOT NULL DEFAULT 100, ip TEXT, created_at INTEGER NOT NULL)",
    "CREATE TABLE IF NOT EXISTS players (" +
      "name TEXT PRIMARY KEY, token TEXT NOT NULL, created_at INTEGER NOT NULL)",
    "CREATE TABLE IF NOT EXISTS throttle (who TEXT PRIMARY KEY, at INTEGER NOT NULL)",
    "CREATE UNIQUE INDEX IF NOT EXISTS idx_runs_level_name ON runs (level, name)",
    "CREATE INDEX IF NOT EXISTS idx_runs_level_time ON runs (level, time_ms)",
    "CREATE INDEX IF NOT EXISTS idx_levels_token ON levels (token, id)",
    "CREATE INDEX IF NOT EXISTS idx_levels_created ON levels (created_at)"
  ];
  for (const sql of statements) {
    try {
      await env.DB.prepare(sql).run();
    } catch (e) {
      continue;
    }
  }
  try {
    await env.DB.prepare("ALTER TABLE levels ADD COLUMN updated_at INTEGER NOT NULL DEFAULT 0").run();
  } catch (e) {
    ready = ready;
  }
  ready = true;
}

async function levelRow(env, id) {
  return env.DB.prepare("SELECT id, name, creator, code, token, created_at, updated_at FROM levels WHERE id = ?")
    .bind(id)
    .first();
}

function levelOut(row) {
  return {
    id: Number(row.id),
    name: row.name,
    creator: row.creator,
    created_at: Number(row.created_at),
    updated_at: Number(row.updated_at || 0),
    runs: Number(row.runs == null ? 0 : row.runs)
  };
}

export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    const route = url.pathname.replace(/\/+$/, "") || "/";

    if (request.method === "OPTIONS") {
      return new Response(null, { status: 204, headers: CORS });
    }
    if (route === "/crossdomain.xml") {
      return new Response(
        '<?xml version="1.0"?>\n' +
          '<!DOCTYPE cross-domain-policy SYSTEM "http://www.adobe.com/xml/dtds/cross-domain-policy.dtd">\n' +
          '<cross-domain-policy>\n  <allow-access-from domain="*" />\n</cross-domain-policy>\n',
        {
          headers: {
            "content-type": "text/x-cross-domain-policy",
            "cache-control": "no-store",
            ...CORS
          }
        }
      );
    }
    if (!env || !env.DB) {
      return bad("no database bound — add a D1 binding named DB", 500);
    }

    try {
      await schema(env);
      if (route === "/" || route === "/health") {
        return json({ ok: true, service: "red-ball leaderboard", version: 2 });
      }
      if (route === "/top" && request.method === "GET") return await top(url, env);
      if (route === "/replay" && request.method === "GET") return await replay(url, env);
      if (route === "/level" && request.method === "GET") return await level(url, env);
      if (route === "/levels" && request.method === "GET") return await levels(url, env);
      if (route === "/mine" && request.method === "GET") return await mine(url, env);
      if (route === "/submit" && request.method === "POST") return await submit(request, env);
      if (route === "/wipe" && request.method === "POST") return await wipe(request, env);
      if (route === "/publish" && request.method === "POST") return await publish(request, env);
      if (route === "/update" && request.method === "POST") return await update(request, env);
      return bad("no such thing", 404);
    } catch (e) {
      const why = e && e.message ? e.message : String(e);
      if (/no such table/i.test(why)) {
        return bad("the database is not set up — paste schema.sql into it", 503);
      }
      return bad("the board broke: " + why, 500);
    }
  }
};

async function top(url, env) {
  const level = cleanId(url.searchParams.get("level"));
  if (level == null) return bad("a board is asked for by a level's ID");
  const row = await levelRow(env, level);
  if (!row) return bad("no level with that ID", 404);

  const limit = limitOf(url.searchParams.get("limit"), 10);
  const rows = await env.DB.prepare(
    "SELECT id, name, time_ms, created_at FROM runs WHERE level = ? " +
      "ORDER BY time_ms ASC, created_at ASC, id ASC LIMIT ?"
  )
    .bind(level, limit)
    .all();

  const runs = ((rows && rows.results) || []).map((r) => ({
    id: Number(r.id),
    name: r.name,
    time_ms: Number(r.time_ms)
  }));
  return json({ ok: true, level: String(level), name: row.name, creator: row.creator, runs });
}

async function replay(url, env) {
  const id = intIn(url.searchParams.get("id"), 1, Number.MAX_SAFE_INTEGER);
  if (id == null) return bad("a replay is asked for by a run's number");
  const row = await env.DB.prepare(
    "SELECT id, level, name, time_ms, replay, sample_ms FROM runs WHERE id = ?"
  )
    .bind(id)
    .first();
  if (!row) return bad("no run with that number", 404);
  return json({
    ok: true,
    id: Number(row.id),
    level: String(row.level),
    name: row.name,
    time_ms: Number(row.time_ms),
    sample_ms: Number(row.sample_ms || 100),
    replay: row.replay
  });
}

async function level(url, env) {
  const id = cleanId(url.searchParams.get("id"));
  if (id == null) return bad("an ID is a number");
  const row = await levelRow(env, id);
  if (!row) return bad("no level with that ID", 404);
  return json({
    ok: true,
    id: Number(row.id),
    name: row.name,
    creator: row.creator,
    code: row.code,
    created_at: Number(row.created_at),
    updated_at: Number(row.updated_at || 0)
  });
}

async function levels(url, env) {
  const raw = (url.searchParams.get("q") || "").trim();
  const limit = limitOf(url.searchParams.get("limit"), LIMIT);
  const offset = intIn(url.searchParams.get("offset") || 0, 0, 100000) || 0;
  const q = raw.slice(0, 24).toLowerCase();

  let rows;
  let total;
  if (q.length === 0) {
    rows = await env.DB.prepare(
      "SELECT l.id, l.name, l.creator, l.created_at, l.updated_at, " +
        "(SELECT COUNT(*) FROM runs r WHERE r.level = l.id) AS runs " +
        "FROM levels l ORDER BY l.id DESC LIMIT ? OFFSET ?"
    )
      .bind(limit, offset)
      .all();
    total = await env.DB.prepare("SELECT COUNT(*) AS n FROM levels").first();
  } else {
    const asId = /^\d{1,9}$/.test(q) ? Number(q) : -1;
    const like = "%" + q.replace(/[%_\\]/g, "") + "%";
    rows = await env.DB.prepare(
      "SELECT l.id, l.name, l.creator, l.created_at, l.updated_at, " +
        "(SELECT COUNT(*) FROM runs r WHERE r.level = l.id) AS runs " +
        "FROM levels l WHERE l.id = ? OR lower(l.name) LIKE ? OR lower(l.creator) LIKE ? " +
        "ORDER BY l.id DESC LIMIT ? OFFSET ?"
    )
      .bind(asId, like, like, limit, offset)
      .all();
    total = await env.DB.prepare(
      "SELECT COUNT(*) AS n FROM levels l WHERE l.id = ? OR lower(l.name) LIKE ? OR lower(l.creator) LIKE ?"
    )
      .bind(asId, like, like)
      .first();
  }

  const list = ((rows && rows.results) || []).map(levelOut);
  return json({ ok: true, total: Number((total && total.n) || 0), levels: list });
}

async function mine(url, env) {
  const token = cleanToken(url.searchParams.get("token"));
  if (!token) return bad("this game has no player token");
  const rows = await env.DB.prepare(
    "SELECT l.id, l.name, l.creator, l.created_at, l.updated_at, " +
      "(SELECT COUNT(*) FROM runs r WHERE r.level = l.id) AS runs " +
      "FROM levels l WHERE l.token = ? ORDER BY l.id DESC LIMIT ?"
  )
    .bind(token, LIST_LIMIT)
    .all();
  const list = ((rows && rows.results) || []).map(levelOut);
  return json({ ok: true, levels: list });
}

async function publish(request, env) {
  const parsed = await bodyOf(request);
  if (parsed.tooBig) return bad("that is too big", 413);
  if (parsed.broken) return bad("that is not JSON");
  const body = parsed.body || {};

  const code = cleanCode(body.code);
  if (!code) return bad("that is not a level code");
  const name = cleanName(body.name == null ? "" : body.name) || "UNTITLED";
  const creator = cleanName(body.creator == null ? "" : body.creator) || "ANON";
  const token = cleanToken(body.token);
  if (!token) return bad("publishing needs this game's player token");

  const ip = request.headers.get("cf-connecting-ip") || "";
  const now = Date.now();
  const gate = await gateOpen(env, ip || token, now);
  if (!gate) return bad("easy — wait a few seconds", 429);

  let id = null;
  try {
    const res = await env.DB.prepare(
      "INSERT INTO levels (name, creator, code, token, ip, created_at, updated_at) " +
        "VALUES (?, ?, ?, ?, ?, ?, ?)"
    )
      .bind(name, creator, code, token, ip ? ip.slice(0, 64) : null, now, now)
      .run();
    const made = res && res.meta ? res.meta.last_row_id : null;
    id = made == null ? null : Number(made);
  } catch (e) {
    return bad("the levels table is not ready — paste schema.sql into the database", 503);
  }
  if (id == null) return bad("the level did not get an ID — try again", 503);

  await touch(env, ip || token, now);
  return json({ ok: true, id: String(id), name, creator });
}

async function update(request, env) {
  const parsed = await bodyOf(request);
  if (parsed.tooBig) return bad("that is too big", 413);
  if (parsed.broken) return bad("that is not JSON");
  const body = parsed.body || {};

  const id = cleanId(body.id);
  if (id == null) return bad("that is not a level ID");
  const code = cleanCode(body.code);
  if (!code) return bad("that is not a level code");
  const token = cleanToken(body.token);
  if (!token) return bad("updating a level needs the token it was published with");

  const row = await levelRow(env, id);
  if (!row) return bad("no level with that ID", 404);
  if (String(row.token) !== token) return bad("that level was published by another player", 403);

  const name = body.name == null || body.name === "" ? row.name : cleanName(body.name);
  if (!name) return bad("a name is 1 to 16 letters, spaces, _ - or .");

  const ip = request.headers.get("cf-connecting-ip") || "";
  const now = Date.now();
  const changed = await env.DB.prepare(
    "UPDATE levels SET code = ?, name = ?, updated_at = ? WHERE id = ? AND token = ?"
  )
    .bind(code, name, now, id, token)
    .run();
  if (!changed || !changed.meta || !changed.meta.changes) {
    return bad("the level did not change — try again", 503);
  }

  const removed = await env.DB.prepare("DELETE FROM runs WHERE level = ?").bind(id).run();
  const wiped = removed && removed.meta && removed.meta.changes != null ? Number(removed.meta.changes) : 0;

  return json({ ok: true, id: String(id), name, creator: row.creator, code, wiped });
}

async function submit(request, env) {
  const parsed = await bodyOf(request);
  if (parsed.tooBig) return bad("that is too big", 413);
  if (parsed.broken) return bad("that is not JSON");
  const body = parsed.body || {};

  const level = cleanId(body.level);
  const code = cleanCode(body.code);
  const name = cleanName(body.name);
  const time = intIn(body.time_ms, MIN_TIME, MAX_TIME);
  const deaths = intIn(body.deaths == null ? 0 : body.deaths, 0, 999);
  const replayText = cleanReplay(body.replay);
  const client = typeof body.client === "string" ? body.client.slice(0, 40) : "";
  const token = cleanToken(body.token);
  const sampleMs = intIn(body.sample_ms == null ? 100 : body.sample_ms, MIN_SAMPLE_MS, MAX_SAMPLE_MS);

  if (level == null) return bad("a run is filed on a published level's ID");
  if (!code) return bad("a run must carry the code it was made on");
  if (!name) return bad("a name is 1 to 16 letters, spaces, _ - or .");
  if (time == null) return bad("that time makes no sense");
  if (replayText == null) return bad("that replay makes no sense");
  if (deaths == null) return bad("deaths?");
  if (!token) return bad("no player token — this game is older than the board");
  if (sampleMs == null) return bad("that replay spacing makes no sense");

  const row = await levelRow(env, level);
  if (!row) return bad("no level with that ID", 404);
  if (String(row.code) !== code) {
    return bad("that run was made on a different level", 409);
  }

  const ip = request.headers.get("cf-connecting-ip") || "";
  const now = Date.now();
  if (!(await gateOpen(env, ip || name, now))) return bad("easy — wait a few seconds", 429);

  const filed = await claimName(env, name, token, now);
  if (filed == null) return bad("that name is taken", 409);

  const previous = await env.DB.prepare(
    "SELECT id, time_ms FROM runs WHERE level = ? AND name = ? ORDER BY time_ms ASC, id ASC LIMIT 1"
  )
    .bind(level, filed)
    .first();

  if (previous && Number(previous.time_ms) <= time) {
    await touch(env, ip || name, now);
    const held = await rankOf(env, level, Number(previous.time_ms));
    return json({ ok: true, id: Number(previous.id), rank: held, name: filed, kept: true });
  }

  if (previous) {
    await env.DB.prepare("DELETE FROM runs WHERE level = ? AND name = ?").bind(level, filed).run();
  }

  const inserted = await env.DB.prepare(
    "INSERT INTO runs (level, code, name, time_ms, deaths, replay, client, ip, created_at, token, sample_ms) " +
      "VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)"
  )
    .bind(level, code, filed, time, deaths, replayText, client, ip ? ip.slice(0, 64) : null, now, token, sampleMs)
    .run();

  await touch(env, ip || name, now);

  const id = inserted && inserted.meta ? inserted.meta.last_row_id : null;
  const rank = await rankOf(env, level, time);
  const same = await env.DB.prepare(
    "SELECT COUNT(*) AS n FROM runs WHERE level = ? AND time_ms = ? AND name <> ?"
  )
    .bind(level, time, filed)
    .first();
  const tie = Number((same && same.n) || 0) > 0;
  return json({ ok: true, id: id == null ? null : Number(id), rank, name: filed, tie });
}

async function rankOf(env, level, time) {
  const faster = await env.DB.prepare(
    "SELECT COUNT(DISTINCT name) AS n FROM runs WHERE level = ? AND time_ms < ?"
  )
    .bind(level, time)
    .first();
  return Number((faster && faster.n) || 0) + 1;
}

async function wipe(request, env) {
  const parsed = await bodyOf(request);
  if (parsed.tooBig) return bad("that is too big", 413);
  if (parsed.broken) return bad("that is not JSON");
  const body = parsed.body || {};

  const level = cleanId(body.level);
  if (level == null) return bad("a board is asked for by a level's ID");
  const token = cleanToken(body.token);
  if (!token) return bad("no player token — this game is older than the board");
  const name = cleanName(body.name);

  const mineRow = name == null ? null : await env.DB.prepare("SELECT token FROM players WHERE name = ?").bind(name).first();
  const owned = mineRow && mineRow.token === token ? name : null;

  const removed =
    owned == null
      ? await env.DB.prepare("DELETE FROM runs WHERE level = ? AND token = ?").bind(level, token).run()
      : await env.DB.prepare("DELETE FROM runs WHERE level = ? AND (token = ? OR name = ?)")
          .bind(level, token, owned)
          .run();

  const deleted = removed && removed.meta && removed.meta.changes != null ? Number(removed.meta.changes) : 0;
  return json({ ok: true, deleted });
}

async function gateOpen(env, who, now) {
  const gate = await env.DB.prepare("SELECT at FROM throttle WHERE who = ?").bind(who).first();
  return !(gate && now - Number(gate.at) < THROTTLE_MS);
}

async function touch(env, who, now) {
  await env.DB.prepare("INSERT INTO throttle (who, at) VALUES (?, ?) ON CONFLICT(who) DO UPDATE SET at = excluded.at")
    .bind(who, now)
    .run();
}

async function claimName(env, name, token, now) {
  const owner = await env.DB.prepare("SELECT token FROM players WHERE name = ?").bind(name).first();
  if (!owner) {
    return (await insertClaim(env, name, token, now)) ? name : claimName(env, name, token, now);
  }
  if (owner.token === token) return name;

  for (let n = 2; n < 100; n++) {
    const suffix = "_" + n;
    const candidate = name.slice(0, MAX_NAME - suffix.length) + suffix;
    const other = await env.DB.prepare("SELECT token FROM players WHERE name = ?").bind(candidate).first();
    if (!other) {
      if (await insertClaim(env, candidate, token, now)) return candidate;
      continue;
    }
    if (other.token === token) return candidate;
  }
  return null;
}

async function insertClaim(env, name, token, now) {
  try {
    await env.DB.prepare("INSERT INTO players (name, token, created_at) VALUES (?, ?, ?)")
      .bind(name, token, now)
      .run();
    return true;
  } catch (e) {
    return false;
  }
}
