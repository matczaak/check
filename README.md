# check

the perfect chess client for your old iDevice. 

pour something aged & settle into the armchair - Check brings lichess, offline stockfish 11, tactical puzzles, live tv, and position analysis to classic 32-bit iphones and ipads.

---

## what's on the table

- **play** - live rated & casual seeks, challenges, lichess ai, offline stockfish 11, and local pass & play. premoves, drag or tap input, promotion popover, clocks, and in-game chat.
- **puzzles** - daily puzzles and themed tactical batches, so you can sharpen your eye wherever you want.
- **watch** - live lichess tv channels with real-time clocks, player plates, and move lists.
- **analysis** - on-device stockfish 11 evaluation, lichess cloud eval, masters & lichess opening explorer, syzygy tablebase lookups, fen/study import.
- **club** - your lichess profile, rating history, game archive with board-grid previews, and one-tap handoff straight into analysis.
- **atelier** - the dressing room. walnut parlor and alternate skins, 18 piece sets, 25 board finishes, custom sound packs, coordinates and blindfold mode.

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

Check supports both **lichess oauth (pkce)** via the `check://oauth` callback scheme and **personal api tokens** generated from your lichess account preferences (`board:play`, `challenge:read`, `challenge:write`, `puzzle:read`, `puzzle:write`, `study:read`, `msg:write`, `preference:read`).

you can also stay signed out and play offline against stockfish 11, run pass & play, browse lichess tv, or analyze positions locally.

## license & credits

licensed under **gnu gplv3**.

all engine, artwork, and sound attributions - including non-commercial notices for specific third-party piece sets (`maestro`, `staunty`, `alpha`) - are documented in [ATTRIBUTIONS.md](ATTRIBUTIONS.md).

---

crafted with the assistance of artificial intelligence.
