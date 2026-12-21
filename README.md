# Drift

Drift is a macOS menu bar assistant for voice, screen sharing and computer control. The Manta cursor shows where the assistant is working.

[Setup and build guide](DRIFT.md) · [Upstream documentation](FREEFALL.md) · [MIT license](LICENSE)

## Build on Apple silicon

Use macOS 14 or later with Swift 6.3 command line tools and Python 3.13. Run `bash build-drift.sh` to produce `build/Drift-Mac.zip`. The script downloads the pinned runtime and dependencies. The local build is ad-hoc signed.

Start with Dry-run and Private sharing in a test app. Dry-run prevents input but can still send data to the configured provider. Live voice streams microphone audio and screen frames. Press Escape twice to stop.

## Project layout

- `app/Sources` contains the SwiftUI client, voice indicator, Manta artwork and desktop controls.
- `src/freefall` contains the Python engine, provider adapters and safety checks.
- `protocol` defines the client and engine messages.
- `upstream-github` preserves the original upstream repository configuration without enabling it here.

Based on [Freefall revision 67d3757](https://github.com/walidboulanouar/freefall/tree/67d375713405aab12cea4bc5eadab121d822af71). The original MIT notice is retained.
