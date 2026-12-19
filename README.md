# check

a native ios 6 lichess client, dressed in walnut, leather, and brass.

pour something aged, settle into the armchair, and play a proper game on hardware that still remembers what skeumorphism felt like. `check` brings the lichess board api, offline stockfish 11, tactical puzzles, live tv, and deep position analysis to classic 32-bit iphones and ipads — no webviews, no electron bloat, no apologies.

---

## what sits on the table

- **play** — live rated & casual seeks, challenges, lichess ai, offline stockfish 11 (pure-hce), and local pass & play. premoves, drag or tap input, promotion popover, clocks, and in-game chat.
- **puzzles** — daily puzzles and themed tactical batches cached locally in sqlite3, so you can sharpen your eye on a flight with no signal and sync your results once you land.
- **watch** — live lichess tv channels with real-time clocks, player plates, and move lists.
- **analysis** — on-device stockfish 11 evaluation, lichess cloud eval, masters & lichess opening explorer, syzygy tablebase lookups, fen/study import, and a built-in fair play guard that locks engine assistance during active online games.
- **club** — your lichess profile, rating history, game archive with board-grid previews, and one-tap handoff straight into analysis.
- **settings** — walnut parlor and alternate skins, 18 lichess piece sets, board finishes, custom sound packs, coordinates, blindfold mode, and live preview before you commit.

---

## craft & requirements

- **target:** ios 6.0+ (universal iphone & ipad, `armv7` / `armv7s`)
- **language:** objective-c (arc) + c++11 (`CKPosition` bitboard engine & pgn parser)
- **engine:** embedded stockfish 11 (pure-hce, no nnue overhead on 32-bit arm)
- **storage:** local `sqlite3` cache + ios keychain for oauth / personal api tokens
- **toolchain:** [theos](https://theos.dev) with an ios 10.3 sdk (targeting deployment `6.0`)

---

## building from source

make sure you have theos installed and `$THEOS` exported in your shell.

```sh
git clone <your-repo-url> check
cd check
make package
```

to install directly onto a jailbroken ios 6 device over ssh:

```sh
THEOS_DEVICE_IP=<device-ip> make package install
```

> note: if you are building without bundled artwork, see `scripts/fetch_assets.sh` to pull and rasterize the piece sets from `lichess-org/lila`.

---

## signing in

`check` supports both **lichess oauth (pkce)** via the `pl.kacper.check://oauth` callback scheme and **personal api tokens** generated from your lichess account preferences (`board:play`, `challenge:read`, `challenge:write`, `puzzle:read`, `puzzle:write`, `study:read`, `msg:write`, `preference:read`).

you can also stay signed out and play offline against stockfish 11, run pass & play, browse lichess tv, or analyze positions locally.

---

## project layout

```text
src/
  Core/     bitboard chess engine, pgn parser, local stockfish 11 bridge, fair play guard
  Board/    interactive board view, clocks, eval bar, arrow/highlight annotations
  Network/  http client, ndjson streamer, oauth/keychain manager, lichess api
  Data/     sqlite3 puzzle & game archive cache
  Theme/    walnut parlor chrome, skins, sound manager
  UI/       play lobby, live game, puzzles, watch, analysis, club, settings
```

---

## license & credits

licensed under **gnu gplv3** (matching stockfish 11).

all engine, artwork, and sound attributions — including non-commercial notices for specific third-party piece sets (`maestro`, `staunty`, `alpha`) — are documented in [ATTRIBUTIONS.md](ATTRIBUTIONS.md).

---

*crafted for those who prefer a quiet board, a steady clock, and a well-poured glass.*
