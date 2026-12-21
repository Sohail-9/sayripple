#!/bin/bash
set -eu
mkdir -p build/modules
swiftc -O -module-cache-path build/modules app/Sources/FreefallCore/Manta*.swift \
    scripts/wake/mic.swift -Xlinker -sectcreate -Xlinker __TEXT -Xlinker __info_plist \
    -Xlinker app/Resources/Freefall-Info.plist -o build/manta-mic
