# SayRipple 0.6 · Mac preview

Quit the previous version. Unzip SayRipple-Mac.zip and move SayRipple.app to Applications. Look for the winged Manta icon in the menu bar. An upgrade may require granting permissions again. This build is locally signed for Apple silicon, macOS 14+. It has no Apple notarization. Avoid replacing the separate prototype if you kept it.

## A quick tour

On a first launch, switch between Voice, Pointer and Highlights in the interactive preview. Click Set up SayRipple to choose a provider. If you already completed setup, use Settings → Run onboarding again to see the preview.

The floating meter at the bottom of your display shows microphone activity during push-to-talk and Live voice. It lets clicks pass through. In Live mode it also shows the selected capture scope. Use the menu bar to turn off Live.

The moving pointer marks the agent’s target. Use Annotate in the command panel to allow annotations, draft a highlight request or clear drawings. Review and submit the draft yourself. Actual highlights depend on the model and the app. Private capture excludes drawings.

## First session

1. Start in Dry-run with a harmless test window. Choose Private sharing and select that app. Grant macOS Screen Recording for capture, Microphone for voice and Accessibility for control when ready. Quit and reopen after permission changes.
2. Configure a planner and provider key in Settings. Under Voice choose Gemini Live, Gemini Live Duplex or OpenAI Realtime. Supply the matching provider API key in the app and restart. Access and usage charges depend on your account. Local-only speech settings disable Live.
3. Switch on Live voice. Ask what is visible. Dry-run still shares data. Live streams microphone audio and periodic frames to the provider. Full screen can include unrelated apps. Other configured models may also process task content. Use test data only.
4. Choose Background for actual actions. Try Calculator with “Click seven”. Drive allows foreground input. Press Escape twice within one second to stop. Verify the outcome yourself. Confirmations can miss sensitive actions.
5. Turn off Live when finished. Quit from the menu bar.

## Source

This preview forks walidboulanouar/freefall at 67d375713405aab12cea4bc5eadab121d822af71. See LICENSE. The client and engine derive from Freefall. The new app icon, voice meter, interactive welcome, pointer styling and annotation controls are SayRipple additions. SayRipple adds a provider selector, sharing scope in the Live panel, separate app identity and storage, dry-run initial mode and disables the upstream app update menu. Upstream docs and internal names remain in the source.

For a fresh Mac build, install Swift 6.3 command line tools and Python 3.13, then run `bash build-sayripple.sh` from this directory. The script downloads the pinned dependencies and produces build/SayRipple-Mac.zip. The upstream Makefile targets Freefall. Use the SayRipple script instead.

The shared Manta shape lives in app/Sources/FreefallClient/UI/Manta.swift. To refresh the included app icon after changing the shape, run the built FreefallApp executable with --render-onboarding "$PWD/build/manta" from the repository root, then run bash app/scripts/manta-icon.sh and rebuild. The older drift-icon.swift is for the previous bars design.
