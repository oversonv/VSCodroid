#!/usr/bin/env bash
set -eu
cd "$(dirname "$0")/.."
. termux-build/prefix.env
TERMUX_PACKAGES_DIR="${TERMUX_PACKAGES_DIR:-$PWD/.build/termux-packages}"
OUT_DIR="${OUT_DIR:-$PWD/.build/output}"
[ -d "$TERMUX_PACKAGES_DIR/scripts" ] || { echo "ERROR: $TERMUX_PACKAGES_DIR not found" >&2; exit 1; }
bash termux-build/apply-patches.sh || exit 1
cd "$TERMUX_PACKAGES_DIR"
TERMUX_APP_PACKAGE="$TERMUX_APP_PACKAGE" bash scripts/generate-bootstraps.sh --architectures "$TERMUX_ARCH" --add "${VSCODE_NODE_PACKAGE}" || { echo "ERROR: bootstrap generation failed" >&2; exit 1; }
mkdir -p "$OUT_DIR"
mv -f "bootstrap-${TERMUX_ARCH}.zip" "$OUT_DIR/bootstrap-${TERMUX_ARCH}.zip" || { echo "ERROR: generated bootstrap not found" >&2; exit 1; }
sha256sum "$OUT_DIR/bootstrap-${TERMUX_ARCH}.zip" > "$OUT_DIR/bootstrap-${TERMUX_ARCH}.zip.sha256" || { echo "ERROR: checksum failed" >&2; exit 1; }
cp "$OUT_DIR/bootstrap-${TERMUX_ARCH}.zip.sha256" "$OUT_DIR/bootstrap.marker" || { echo "ERROR: marker write failed" >&2; exit 1; }
echo "Bootstrap ready: $OUT_DIR/bootstrap-${TERMUX_ARCH}.zip"
