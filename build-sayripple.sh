#!/bin/bash
# SPDX-License-Identifier: MIT
set -eu
cd "$(dirname "$0")"
root="$PWD"
export CLANG_MODULE_CACHE_PATH="$root/build/modules"
mkdir -p "$CLANG_MODULE_CACHE_PATH"
cd app
swift build --disable-sandbox -c release --product SayRippleApp
bin=$(swift build --disable-sandbox -c release --show-bin-path)
cd ..
stage=$(mktemp -d)
a="$stage/SayRipple.app"
mkdir -p "$a/Contents/"{Resources,MacOS}
cp "$bin/SayRippleApp" "$a/Contents/MacOS/SayRipple"
strip -S "$a/Contents/MacOS/SayRipple"
cp app/Resources/SayRipple-Info.plist "$a/Contents/Info.plist"
cp app/Resources/AppIcon.icns src/sayripple/model_picks.json LICENSE NOTICE.md "$a/Contents/Resources/"
if [[ "${CLIENT_ONLY:-0}" = 1 ]]; then exit 0; fi
python3.13 scripts/dmg_brain.py stage --app "$a" --cache "$root/build/cache"
python3.13 scripts/dmg_brain.py sign --app "$a" --identity "" --work "$root/build"
ditto -c -k --keepParent --norsrc "$a" build/SayRipple-Mac.zip
