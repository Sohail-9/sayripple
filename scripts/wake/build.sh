#!/bin/bash
# SPDX-License-Identifier: MIT
set -eu
mkdir -p build/modules
swiftc -O -module-cache-path build/modules app/Sources/SayRippleCore/Manta*.swift \
    scripts/wake/mic.swift -Xlinker -sectcreate -Xlinker __TEXT -Xlinker __info_plist \
    -Xlinker app/Resources/SayRipple-Info.plist -o build/manta-mic
