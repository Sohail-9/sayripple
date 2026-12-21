#!/bin/bash
# SPDX-License-Identifier: MIT
set -eu
cd "$(dirname "$0")/../.."
mkdir -p build/Drift.iconset
for n in 16 32 128 256 512; do
  for scale in 1 2; do
    suffix=""
    if [ "$scale" = 2 ]; then suffix="@2x"; fi
    sips -Z "$((n*scale))" build/manta/Manta.png --out "build/Drift.iconset/icon_${n}x${n}${suffix}.png" >/dev/null
  done
done
python3 app/scripts/pack-drift-icon.py
