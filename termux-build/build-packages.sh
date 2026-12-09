#!/usr/bin/env bash
set -eu
cd "$(dirname "$0")/.."
. termux-build/prefix.env
TERMUX_PACKAGES_DIR="${TERMUX_PACKAGES_DIR:-$PWD/.build/termux-packages}"
OUT_DIR="${OUT_DIR:-$PWD/.build/output}"
mkdir -p "$OUT_DIR"
[ -d "$TERMUX_PACKAGES_DIR/packages" ] || { echo "ERROR: $TERMUX_PACKAGES_DIR not found; clone termux-packages there (see MIGRATION/SOURCES.md)" >&2; exit 1; }
bash termux-build/apply-patches.sh || exit 1
python3 termux-build/compute-closure.py "$TERMUX_PACKAGES_DIR" termux-build/packages-seed.txt > "$OUT_DIR/closure.txt" || { echo "ERROR: dependency closure computation failed" >&2; exit 1; }
if [ $# -gt 0 ]; then
  printf '%s\n' "$@" > "$OUT_DIR/requested.txt"
else
  cp "$OUT_DIR/closure.txt" "$OUT_DIR/requested.txt"
fi
cd "$TERMUX_PACKAGES_DIR"
TERMUX_DOCKER_EXEC_EXTRA_ARGS="--env HOME=/home/builder --env USER=builder --env TERMUX_TOPDIR=/home/builder/.termux-build" TERMUX_APP_PACKAGE="$TERMUX_APP_PACKAGE" ./scripts/run-docker.sh ./build-package.sh -a "$TERMUX_ARCH" -o "$OUT_DIR" $(cat "$OUT_DIR/requested.txt") || { echo "ERROR: package build failed; see Docker output above" >&2; exit 1; }
echo "Built packages are in $OUT_DIR"
