# Red Ball leaderboard

One Cloudflare Worker in front of one D1 database. A level is its code -- the
long text is the whole map -- and publishing a level keeps that code behind a
number anybody can type.

- `schema.sql` -- paste it into the D1 console. It converts a database in
  place: every level and run is copied into the new shape and swapped in, so
  existing levels keep their numbers and their boards keep their runs. Running
  it twice is harmless.
- `worker.js` -- the whole board, one file, no comments.

## What is where

| table | what a row is |
| --- | --- |
| `levels` | a published map: number, name, maker, code, the token that published it |
| `runs` | one player's best run on one published level, with its replay |
| `players` | who owns which name, so a name is one player |
| `throttle` | one submission a few seconds, per player |

A run carries the **code** of the map it was made on as well as the number of
the board it belongs to, and the worker refuses a run whose code is not the
code that number publishes. That is what stops a run on one map turning up on
another map's board.

A map that was never published has no board: there is no row to file under, and
`/top` answers `404` for a number that is not in `levels`. Its times stay on
the machine that played them.

There is no minimum time: a run of any length is filed, and only a time below
1 ms (a clock that never started) is refused.

## Routes

```
GET  /health                        { ok }
GET  /crossdomain.xml               the policy the game's own player wants
GET  /levels?q=&limit=&offset=      { ok, total, levels:[...] }
GET  /mine?token=                   { ok, levels:[...] }
GET  /level?id=                     { ok, id, name, creator, code, created_at, updated_at }
GET  /top?level=<id>&limit=         { ok, level, name, creator, runs:[{id,name,time_ms}] }   fastest first, ties oldest first
GET  /replay?id=<run>               { ok, id, level, name, time_ms, sample_ms, replay }
POST /publish   {code,name,creator,token}   -> { ok, id, name, creator }
POST /update    {id,code,name,token}        -> { ok, id, name, creator, code, wiped }
POST /submit    {level,code,name,time_ms,deaths,replay,token,sample_ms}   -> { ok, id, rank, name, tie }
POST /wipe      {level,token,name}
```

`q` in `/levels` matches a number exactly and a name or maker by substring, so
EXPLORE finds a level by either. `limit` is 1 to 50 (20 by default), `offset`
pages.

`/update` checks the token against the level's own token: only the copy of the
game that published a level can replace its map. Replacing it deletes every run
filed on it, because those runs were made on a map that no longer exists. A
`name` replaces the level's name; an update with no name keeps the one it has.

`/top` orders `time_ms ASC, created_at ASC, id ASC`: equal times are listed in
the order they were set, so the first run on a time is above the ones that
matched it. `/submit` answers `tie: true` when another player already holds that
exact time, and `rank` counts only strictly faster runs, so a tie shares a rank.

## A replay

A header record -- the level's code, the sample spacing, how many parts -- and
then a sample every `sample_ms` (100 ms in the game): the ball's x, y, angle and
keys, then every part that moved since the sample before, as plain numbers
joined by `,` and `;`. It is checked for shape and size here and nothing else:
this is a friendly board, not an anti-cheat service. A replay plays at the
speed it was run whatever the player's frame rate is.

## Names

The first token to send a name owns it. Anybody else arriving with the same
name is filed as `name_2`, `name_3` and so on, so a board row always means one
player. A player has one row per level -- their best -- and nothing piles up.

## Bindings

`DB`, a D1 database. Run `schema.sql` against it once, then deploy
`worker.js`:

```sh
npx wrangler d1 execute redball --remote --file=leaderboard/schema.sql
npx wrangler deploy
```
