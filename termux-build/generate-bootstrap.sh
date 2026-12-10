#!/usr/bin/env bash
set -eu
cd "$(dirname "$0")/.."
bash termux-build/assemble-bootstrap.sh || { echo "ERROR: bootstrap assembly failed (run termux-build/build-packages.sh first)" >&2; exit 1; }
