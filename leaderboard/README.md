# Leaderboard

One Cloudflare Worker, one D1 database. No dependencies, no build step, no
account for the players.

```
GET  /health                        { ok: true }
GET  /top?level=<code>&limit=10     { ok, level, runs: [{ id, name, time_ms }] }
GET  /replay?id=<run>               { ok, id, level, name, time_ms, deaths, replay, sample_ms }
POST /submit                        { level, name, time_ms, deaths, replay, client, token, sample_ms }
                                    -> { ok, id, rank, name, kept? } (name as filed;
                                       kept means the run was not better than the
                                       row that already stands)
POST /wipe                          { level, token, name }
                                    -> { ok, deleted } (this token's runs only)
GET  /crossdomain.xml               the policy Flash Player asks for
```

Names are claimed: each copy of the game sends a random `token`, the first
token to send a name owns it, and a later player using that name is filed as
`name_2`, `name_3` and so on.  A board row is therefore one player, and the
reply says which name was used (`{ ok, id, rank, name }`).

A player has **one row per level**: a better run deletes the old row as it goes
in, and a run that is not better is not filed at all -- the row that stands
answers for it (`kept: true`), so a board is a list of bests and never a log of
attempts.  The `players` table
is made by the worker on first use.

A run is filed under the level's own text code (`RB1L...`, lowercased), so a
level that is shared at all gets its own board without the worker knowing
anything about levels.  Each name appears once, on its fastest run, and the
row carries that run's id so WATCH plays back the run the time belongs to.

## Deploying it by hand (what to do on the dashboard)

1. **D1** → *Create database* → name it `redball` (or anything).
   Open it, tab *Console*, paste the whole of [`schema.sql`](schema.sql), *Run*.
2. **Workers & Pages** → *Create* → *Worker* → name it `redball1` (the name
   decides the address: `redball1.<your-subdomain>.workers.dev`).
   *Edit code*, select everything in the editor, replace it with the whole of
   [`worker.js`](worker.js), *Deploy*.
3. In that worker, **Settings** → *Bindings* → *Add binding* → **D1 database**,
   variable name `DB`, pick the database from step 1, *Save*.
4. Open `https://<worker>.workers.dev/health` -- it should say
   `{"ok":true,...}`.  (Too many redirects usually means the address is wrong;
   `no database bound` means step 3 was skipped or the name is not `DB`.)
5. Put that address in `game/src/Board.as` (`URL`) and rebuild.  The game
   needs nothing else: `GET /top`, then `GET /replay` for what it watches,
   then `POST /submit` when a run finishes.

`/crossdomain.xml` allows any origin, because the game is a SWF that people
run from wherever they happen to keep it.

## The tables

`runs` -- one row per player per level: the level code, name, `time_ms`,
`deaths`, the replay text, a client tag, the owning `token`, the `sample_ms` the
replay was sampled at (a hundred unless the client said otherwise; rows from
before it existed read as a hundred), the IP (for easing only) and the time
filed.  A better run replaces the row; a worse one is not filed.

A database from before that rule keeps whatever it has until the players submit
again.  To cut it down to bests in one go, this in the D1 console:

    DELETE FROM runs WHERE id NOT IN (
      SELECT id FROM (
        SELECT id, ROW_NUMBER() OVER (PARTITION BY level, name ORDER BY time_ms ASC, id ASC) AS n
        FROM runs
      ) WHERE n = 1
    );

`players` -- one row per token: the name it owns, once it has filed one.
`throttle` -- one row per IP: when it last submitted, so a run cannot be
filed four times a second.

## Trying it without Cloudflare

`worker.js` only needs a D1-shaped `env.DB` (`prepare`, `bind`, `all`,
`first`, `run`), so it can be exercised against SQLite in Node:

```js
import { DatabaseSync } from "node:sqlite";
const db = new DatabaseSync(":memory:");
db.exec(schemaSql);
const env = { DB: { prepare(sql) { const st = () => db.prepare(sql); return { bind: (...a) => ({
  all: async () => ({ results: st().all(...a) }),
  first: async () => st().get(...a) ?? null,
  run: async () => { const i = st().run(...a); return { meta: { last_row_id: Number(i.lastInsertRowid) } }; }
}) }; } } };
const res = await worker.fetch(new Request("https://x/top?level=rb1l3001egekfeek00eeen00g00yc"), env);
```

## Worth knowing

- Times under a second are refused; a real run is never that quick.
- The throttle is per IP, four seconds apart, and the board never refuses
  reading.
- A replay is numbers only: a header record (level code, spacing, part count)
  and then a sample of the ball and whichever parts moved, joined by `,` and
  `;`.  A run is rebuilt from the code inside it, so the board needs to know
  nothing about levels.
- The replay is checked for shape and size (at most 6000 samples, 80 KB) and
  nothing else.  This is a friendly board, not an anti-cheat service: a run
  that lies about its time still has to carry a plausible path, and anyone can
  watch it.
