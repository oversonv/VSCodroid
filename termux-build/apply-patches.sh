#!/usr/bin/env bash
set -eu
cd "$(dirname "$0")/.."
TERMUX_PACKAGES_DIR="${TERMUX_PACKAGES_DIR:-$PWD/.build/termux-packages}"
PATCH_FAILED=0
for patch in termux-build/patches/*.patch; do
  [ -e "$patch" ] || continue
  if ! patch -d "$TERMUX_PACKAGES_DIR" -p1 --dry-run < "$patch" > /dev/null 2>&1; then
    echo "ERROR: patch does not apply cleanly: $patch (see MIGRATION/SOURCES.md for pinned termux-packages commit)" >&2
    PATCH_FAILED=1
  fi
done
[ "$PATCH_FAILED" -eq 0 ] || { echo "ERROR: aborting, fix termux-build/patches/*" >&2; exit 1; }
for patch in termux-build/patches/*.patch; do
  [ -e "$patch" ] || continue
  patch -d "$TERMUX_PACKAGES_DIR" -p1 < "$patch" || { echo "ERROR: failed to apply $patch" >&2; exit 1; }
done
