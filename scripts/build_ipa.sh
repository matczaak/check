#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
cd "$ROOT_DIR"

APP_PATH=".theos/obj/Check.app"
if [ ! -d "$APP_PATH" ]; then
    APP_PATH="$(find .theos/obj -maxdepth 3 -name 'Check.app' -type d | head -n 1 || true)"
fi

if [ -z "$APP_PATH" ] || [ ! -d "$APP_PATH" ]; then
    echo "Error: Check.app not found. Run 'make' first." >&2
    exit 1
fi

WORK_DIR="$(mktemp -d)"
trap 'rm -rf "$WORK_DIR"' EXIT

mkdir -p "$WORK_DIR/Payload"
cp -R "$APP_PATH" "$WORK_DIR/Payload/Check.app"

LDID_BIN="${THEOS:-/home/kcpr/theos}/toolchain/linux/iphone/bin/ldid"
if [ ! -x "$LDID_BIN" ]; then
    LDID_BIN="$(command -v ldid || true)"
fi

if [ -n "$LDID_BIN" ] && [ -x "$LDID_BIN" ]; then
    "$LDID_BIN" -Sentitlements.plist "$WORK_DIR/Payload/Check.app/Check"
else
    echo "Warning: ldid not found; binary not re-signed." >&2
fi

OUT_IPA="$ROOT_DIR/Check.ipa"
rm -f "$OUT_IPA"
(cd "$WORK_DIR" && zip -qry "$OUT_IPA" Payload)
echo "Built $OUT_IPA ($(du -h "$OUT_IPA" | cut -f1))"
