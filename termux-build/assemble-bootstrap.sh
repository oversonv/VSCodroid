#!/usr/bin/env bash
set -eu
cd "$(dirname "$0")/.."
. termux-build/prefix.env
OUT_DIR="${OUT_DIR:-$PWD/.build/output}"
ROOTFS="$OUT_DIR/bootstrap-rootfs"
rm -rf "$ROOTFS"
mkdir -p "$ROOTFS"
command -v dpkg-deb > /dev/null 2>&1 || { echo "ERROR: dpkg-deb is required to assemble the bootstrap" >&2; exit 1; }
shopt -s nullglob
debs=( "$OUT_DIR"/*.deb )
shopt -u nullglob
[ ${#debs[@]} -gt 0 ] || { echo "ERROR: no .deb files in $OUT_DIR; run termux-build/build-packages.sh first" >&2; exit 1; }
for deb in "${debs[@]}"; do
  dpkg-deb -x "$deb" "$ROOTFS" || { echo "ERROR: failed to extract $deb" >&2; exit 1; }
done
mkdir -p "$ROOTFS/etc/apt/sources.list.d"
printf 'deb https://oversonv.github.io/VSCodroid/ vscodroid main\n' > "$ROOTFS/etc/apt/sources.list.d/vscodroid.list" || { echo "ERROR: failed to write sources.list.d/vscodroid.list" >&2; exit 1; }
rm -f "$ROOTFS/SYMLINKS.txt"
find "$ROOTFS" -type l -print0 | while IFS= read -r -d '' link; do
  rel="${link#"$ROOTFS"/}"
  target="$(readlink "$link")"
  printf '%s←%s\n' "$target" "$rel" >> "$ROOTFS/SYMLINKS.txt" || { echo "ERROR: failed to record symlink $rel" >&2; exit 1; }
  rm -f "$link"
done
command -v zip > /dev/null 2>&1 || { echo "ERROR: zip is required to pack the bootstrap" >&2; exit 1; }
(cd "$ROOTFS" && zip -qr "$OUT_DIR/bootstrap-${TERMUX_ARCH}.zip" .) || { echo "ERROR: bootstrap zip failed" >&2; exit 1; }
sha256sum "$OUT_DIR/bootstrap-${TERMUX_ARCH}.zip" > "$OUT_DIR/bootstrap-${TERMUX_ARCH}.zip.sha256" || { echo "ERROR: checksum failed" >&2; exit 1; }
cp "$OUT_DIR/bootstrap-${TERMUX_ARCH}.zip.sha256" "$OUT_DIR/bootstrap.marker" || { echo "ERROR: marker write failed" >&2; exit 1; }
echo "Bootstrap ready: $OUT_DIR/bootstrap-${TERMUX_ARCH}.zip"
