#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
cd "$ROOT_DIR"

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

echo "[1/5] Fetching open-source assets from lichess-org/lila (sparse checkout)..."
git clone --depth 1 --filter=blob:none --sparse https://github.com/lichess-org/lila.git "$TMP_DIR/lila"
(
  cd "$TMP_DIR/lila"
  git sparse-checkout set \
    public/piece/cburnett \
    public/piece/merida \
    public/piece/chessnut \
    public/piece/alpha \
    public/piece/maestro \
    public/piece/staunty \
    public/piece/pixel \
    public/piece/fantasy \
    public/piece/spatial \
    public/piece/celtic \
    public/piece/rhosgfx \
    public/piece/pirouetti \
    public/piece/letter \
    public/piece/kiwen-suwi \
    public/piece/firi \
    public/piece/mpchess \
    public/piece/totoy \
    public/piece/papercut \
    public/images/board \
    public/sound/sfx \
    public/sound/piano
)

echo "[2/5] Rasterizing 18 piece sets (192x192 @2x and 96x96 @1x)..."
PIECE_SETS=(cburnett merida chessnut alpha maestro staunty pixel fantasy spatial celtic rhosgfx pirouetti letter kiwen-suwi firi mpchess totoy papercut)
PIECES=(wK wQ wR wB wN wP bK bQ bR bB bN bP)

for set in "${PIECE_SETS[@]}"; do
  OUT_DIR="$ROOT_DIR/Resources/Pieces/$set"
  mkdir -p "$OUT_DIR"
  for p in "${PIECES[@]}"; do
    SVG="$TMP_DIR/lila/public/piece/$set/$p.svg"
    if [ -f "$SVG" ]; then
      rsvg-convert -w 192 -h 192 "$SVG" -o "$OUT_DIR/${p}@2x.png"
      rsvg-convert -w 96 -h 96 "$SVG" -o "$OUT_DIR/${p}.png"
    else
      echo "Warning: missing $SVG" >&2
    fi
  done
done

echo "[3/5] Resizing 22 board textures (1024x1024 @2x and 512x512 @1x)..."
mkdir -p "$ROOT_DIR/Resources/Boards"
python3 - <<PYEOF
import os
from PIL import Image

lila_board = "$TMP_DIR/lila/public/images/board"
out_board = "$ROOT_DIR/Resources/Boards"
boards = [
    "wood2", "wood4", "maple", "marble", "leather",
    "brown", "wood", "wood3", "maple2",
    "blue2", "blue3", "blue-marble",
    "green-plastic", "olive",
    "purple", "purple-diag",
    "grey", "metal", "canvas2", "ic", "ncf-board", "pink-pyramid",
]

for b in boards:
    src = None
    for ext in [".jpg", ".png", ".webp", ".thumbnail.jpg"]:
        cand = os.path.join(lila_board, b + ext)
        if os.path.exists(cand):
            src = cand
            break
    if not src:
        print(f"Warning: board {b} not found")
        continue
    im = Image.open(src).convert("RGB")
    im.resize((1024, 1024), Image.LANCZOS).save(os.path.join(out_board, f"{b}@2x.jpg"), quality=92)
    im.resize((512, 512), Image.LANCZOS).save(os.path.join(out_board, f"{b}.jpg"), quality=90)
PYEOF

echo "[4/5] Converting Lichess SFX and Piano sound packs to CAF..."
convert_pack() {
  local src_dir="$1"
  local dst_dir="$2"
  mkdir -p "$dst_dir"

  map_sound() {
    local dst_name="$1"
    shift
    for cand in "$@"; do
      for ext in ogg mp3 wav; do
        if [ -f "$src_dir/${cand}.${ext}" ]; then
          ffmpeg.exe -y -v error -i "$src_dir/${cand}.${ext}" -ar 44100 -ac 1 -c:a pcm_s16be "$dst_dir/${dst_name}.caf"
          return 0
        fi
      done
    done
    return 1
  }

  map_sound move Move || true
  map_sound capture Capture || true
  map_sound castle Castles Move || true
  map_sound check Check GenericNotify Move || true
  map_sound lowtime LowTime GenericNotify Move || true
  map_sound gameover Victory GenericNotify Move || true
}

convert_pack "$TMP_DIR/lila/public/sound/sfx" "$ROOT_DIR/Resources/Sounds/sfx"
convert_pack "$TMP_DIR/lila/public/sound/piano" "$ROOT_DIR/Resources/Sounds/piano"

echo "[5/5] Generating Walnut Parlor chrome assets, icons, launch images & Classic Wood sounds..."
python3 "$SCRIPT_DIR/gen_chrome_assets.py"

cat > "$ROOT_DIR/ATTRIBUTIONS.md" <<'EOF'
# Attributions & Open-Source Licenses

**Check** uses the following open-source assets and engines:

## Chess Pieces, Boards & Sounds
- **cburnett** pieces: Colin M.L. Burnett (GPLv2+)
- **merida** pieces: Armando H. Marroquin (GPLv2+)
- **chessnut** pieces: Alexis Luengas (Apache 2.0)
- **alpha**, **maestro**, **staunty**, **pixel** pieces: Lichess (`lichess-org/lila`, AGPLv3+ / respective authors)
- **fantasy**, **spatial**, **celtic** pieces: Maurizio Monge (MIT)
- **rhosgfx** pieces: RhosGFX (CC0 1.0)
- **pirouetti** pieces: pirouetti (AGPLv3+)
- **letter** pieces: usolando (AGPLv3+)
- **kiwen-suwi** pieces: neverRare (CC BY 4.0)
- **firi** pieces: James Faure (CC BY 4.0)
- **mpchess** pieces: Maxime Chupin (GPLv3+)
- **totoy** pieces: Kosal Sen (CC BY 4.0)
- **papercut** pieces: Nikolay Anzarov (CC BY 4.0)
- **Board textures** (`wood2`, `wood4`, `maple`, `marble`, `leather`, `brown`, `wood`, `wood3`, `maple2`, `blue2`, `blue3`, `blue-marble`, `green-plastic`, `olive`, `purple`, `purple-diag`, `grey`, `metal`, `canvas2`, `ic`, `ncf-board`, `pink-pyramid`): Lichess (`lichess-org/lila`, AGPLv3+)
- **Sound packs** (`sfx`, `piano`): Enigmahack / Lichess (`lichess-org/lila`, AGPLv3+)
- **Classic Wood** sound pack, **Walnut Parlor** textures, **Green/Blue/Newspaper** procedural boards, and app icons: Generated for Check (MIT / CC0).

## Chess Engine
- **Stockfish 11** (Pure-HCE): Stockfish developers (GPLv3).
EOF

echo "Asset pipeline complete!"
