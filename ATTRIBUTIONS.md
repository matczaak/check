# Attributions, Credits & Open-Source Licenses

**Check** is an iOS 6 chess client licensed under the **GNU General Public License v3.0 (GPLv3)** (matching Stockfish 11's copyleft requirements). It incorporates open-source engine code, third-party artwork, sound packs, and online services as detailed below.

> **Important Non-Commercial Asset Notice:**
> Several bundled chess piece sets carry non-commercial license terms:
> - **`maestro`** and **`staunty`** (by `sadsnake1`) are licensed under **CC BY-NC-SA 4.0** (Attribution-NonCommercial-ShareAlike 4.0 International).
> - **`alpha`** (by Eric Bentzen) is **"free for personal non commercial use"**.
> Commercial distribution of builds containing these specific piece sets requires either removing those sets or obtaining separate permission from their respective authors.

---

## 1. Chess Engine

| Item Name | Author / Copyright Holder | License | Exact Upstream Source URL |
| :--- | :--- | :--- | :--- |
| **Stockfish 11** (`vendor/stockfish11/`, Pure-HCE) | Tord Romstad, Marco Costalba, Joona Kiiski, Gary Linscott & Stockfish Developers (2004–2020) | GPLv3 (`GPL-3.0-or-later`) | https://github.com/official-stockfish/Stockfish/tree/sf_11 |
| **Syzygy Tablebase Probing** (`vendor/stockfish11/syzygy/tbprobe.{cpp,h}`) | Ronald de Man (2013), Marco Costalba, Lucas Braesch (2016–2020) | GPLv3 (`GPL-3.0-or-later`) | https://github.com/official-stockfish/Stockfish/tree/sf_11/src/syzygy |

---

## 2. Piece Artwork (`Resources/Pieces/`)

All 18 piece sets are sourced from `lichess-org/lila` (`public/piece/`) and rasterized to `@1x`/`@2x` PNGs via `scripts/fetch_assets.sh`. Upstream licensing is verified against `lichess-org/lila/COPYING.md`.

| Item Name | Author / Copyright Holder | License | Exact Upstream Source URL |
| :--- | :--- | :--- | :--- |
| **cburnett** | Colin M.L. Burnett | GPLv2+ | https://github.com/lichess-org/lila/tree/master/public/piece/cburnett |
| **merida** | Armando Hernandez Marroquin | GPLv2+ | https://github.com/lichess-org/lila/tree/master/public/piece/merida |
| **chessnut** | Alexis Luengas | Apache 2.0 | https://github.com/LexLuengas/chessnut-pieces |
| **alpha** | Eric Bentzen | Free for personal non-commercial use | http://www.enpassant.dk/chess/downl/alpha.zip |
| **maestro** | sadsnake1 | CC BY-NC-SA 4.0 | https://github.com/lichess-org/lila/tree/master/public/piece/maestro |
| **staunty** | sadsnake1 | CC BY-NC-SA 4.0 | https://github.com/lichess-org/lila/tree/master/public/piece/staunty |
| **pixel** | therealqtpi | AGPLv3+ | https://github.com/lichess-org/lila/tree/master/public/piece/pixel |
| **fantasy** | Maurizio Monge | MIT | https://github.com/maurimo/chess-art |
| **spatial** | Maurizio Monge | MIT | https://github.com/maurimo/chess-art |
| **celtic** | Maurizio Monge | MIT | https://github.com/maurimo/chess-art |
| **rhosgfx** | RhosGFX | CC0 1.0 | https://github.com/lichess-org/lila/tree/master/public/piece/rhosgfx |
| **pirouetti** | pirouetti | AGPLv3+ | https://github.com/lichess-org/lila/tree/master/public/piece/pirouetti |
| **letter** | usolando | AGPLv3+ | https://github.com/lichess-org/lila/tree/master/public/piece/letter |
| **kiwen-suwi** | neverRare | CC BY 4.0 | https://github.com/lichess-org/lila/tree/master/public/piece/kiwen-suwi |
| **firi** | James Faure | CC BY 4.0 | https://github.com/jfaure/Firi-pieceset |
| **mpchess** | Maxime Chupin | GPLv3+ | https://github.com/lichess-org/lila/tree/master/public/piece/mpchess |
| **totoy** | Kosal Sen | CC BY 4.0 | https://github.com/lichess-org/lila/tree/master/public/piece/totoy |
| **papercut** | Nikolay Anzarov | CC BY 4.0 | https://github.com/lichess-org/lila/tree/master/public/piece/papercut |

---

## 3. Board Textures (`Resources/Boards/`)

| Item Name | Author / Copyright Holder | License | Exact Upstream Source URL |
| :--- | :--- | :--- | :--- |
| **Lichess Board Textures (22)** (`wood2`, `wood4`, `maple`, `marble`, `leather`, `brown`, `wood`, `wood3`, `maple2`, `blue2`, `blue3`, `blue-marble`, `green-plastic`, `olive`, `purple`, `purple-diag`, `grey`, `metal`, `canvas2`, `ic`, `ncf-board`, `pink-pyramid`) | The [lila authors](https://github.com/lichess-org/lila/graphs/contributors) & [pirouetti](https://lichess.org/@/pirouetti) | AGPLv3+ | https://github.com/lichess-org/lila/tree/master/public/images/board |
| **Procedural Tournament Boards (3)** (`green`, `blue`, `newspaper`) | matczaak | GPLv3 / CC0 1.0 | `scripts/gen_chrome_assets.py` (in-repo) |

---

## 4. Sound Packs (`Resources/Sounds/`)

| Item Name | Author / Copyright Holder | License | Exact Upstream Source URL |
| :--- | :--- | :--- | :--- |
| **sfx** (`move`, `capture`, `castle`, `check`, `lowtime`, `gameover`) | Enigmahack | AGPLv3+ | https://github.com/lichess-org/lila/tree/master/public/sound/sfx |
| **piano** (`move`, `capture`, `castle`, `check`, `lowtime`, `gameover`) | Enigmahack | AGPLv3+ | https://github.com/lichess-org/lila/tree/master/public/sound/piano |
| **classic_wood** (`move`, `capture`, `castle`, `check`, `lowtime`, `gameover`) | matczaak | GPLv3 / CC0 1.0 | `scripts/gen_chrome_assets.py` (in-repo) |

---

## 5. Lichess APIs & Services

| Item Name | Author / Copyright Holder | License / Terms | Exact Upstream Source URL |
| :--- | :--- | :--- | :--- |
| **Lichess REST & Streaming API** (OAuth2 PKCE, Board API, TV, Broadcasts, Puzzles, Tournaments, Studies, Cloud Eval, User/Social) | Lichess (`lichess-org/lila`) | AGPLv3+ / Lichess Terms of Service | https://lichess.org/api |
| **Lichess Opening Explorer API** (`/masters`, `/lichess`) | Lichess (`lichess-org/lila-openingexplorer`) | AGPLv3+ / Lichess Terms of Service | https://explorer.lichess.ovh |
| **Lichess Endgame Tablebase API** (`/standard`, Syzygy 7-man) | Lichess (`lichess-org/lila-tablebase`) | AGPLv3+ / Lichess Terms of Service | https://tablebase.lichess.ovh |

---

## 6. Original / Procedural Assets & System Frameworks

| Item Name | Author / Copyright Holder | License | Exact Upstream Source URL |
| :--- | :--- | :--- | :--- |
| **Walnut Parlor & Skin Chrome Textures** (`Resources/Chrome/`: `walnut_grain`, `leather_grain`, `linen_paper`, `brushed_metal`, `navbar_*`, `tabbar_*`) | matczaak | GPLv3 / CC0 1.0 | `scripts/gen_chrome_assets.py` (in-repo) |
| **App Icons & Launch Images** (`Resources/Icon*.png`, `Resources/Default*.png`) | matczaak | GPLv3 / CC0 1.0 | `scripts/gen_chrome_assets.py` (in-repo) |
| **UI & Tab Bar Icons** (`Resources/Icons/*.png`) | matczaak | GPLv3 / CC0 1.0 | `scripts/gen_chrome_assets.py` (in-repo) |
| **iOS System Frameworks & Libraries** (`UIKit`, `Foundation`, `CoreGraphics`, `QuartzCore`, `AudioToolbox`, `AVFoundation`, `Security`, `SystemConfiguration`, `CoreText`, `libz`, `libsqlite3`, `libc++`) | Apple Inc. | Apple iOS SDK | System-provided |
