# SayRipple 0.8 · Mac preview

Quit the previous version. Unzip SayRipple-Mac.zip and move SayRipple.app to Applications. Look for the winged Manta icon in the menu bar. An upgrade may require granting permissions again. This build is locally signed for Apple silicon, macOS 14+. It has no Apple notarization. Avoid replacing the separate prototype if you kept it.

## A quick tour

On a first launch, switch between Voice, Pointer and Highlights in the interactive preview. Click Set up SayRipple to choose a provider. If you already completed setup, use Settings → Run onboarding again to see the preview.

The floating meter at the bottom of your display shows microphone activity during push-to-talk and Live voice. It lets clicks pass through. In Live mode it also shows the selected capture scope. Use the menu bar to turn off Live.

The moving pointer marks the agent’s target. Use Annotate in the command panel to allow annotations, draft a highlight request or clear drawings. Review and submit the draft yourself. Actual highlights depend on the model and the app. Private capture excludes drawings.

## Hands-free commands

1. Complete setup. Choose Private sharing and Dry-run before enabling the listener. Leave Live off.
2. Go to Settings → Voice and enable **Listen for “Hey Manta”**. Grant both Microphone and Speech Recognition access. The listener is off by default and stays off on relaunch.
3. Say “Hey Manta, click seven” with Calculator selected. Pause to let the recognizer finalize the command. Alternatively, say “Hey Manta” alone and follow with one short request within nine seconds. Say “cancel” to abandon that request.
4. Check the result before repeating. Commands heard while another task is active may be dropped. To shut down the listener, click the menu bar icon and choose Turn off. Stop, sleep, switching input modes, changing the microphone or changing the control mode also disarms it. Re-enable in Voice when ready.

Wake listening keeps the microphone open and uses Apple's local US English speech model. No audio from this listener goes to a cloud recognizer. The completed command can send text and screen data to your selected model even in Dry-run. Nearby voices and recordings may activate it. Turn it off before confidential conversations.

If unavailable, check System Settings → Privacy & Security → Microphone and Speech Recognition, then check English (US) Dictation availability. There is no automatic cloud fallback. Use push-to-talk or type instead.

## Hands-free Live

Configure Live as described below. While listening is off, select Settings → Voice → Start Live after the wake phrase. Review sharing if needed. Approval starts a manual Live session, so turn it off before enabling Listen for “Hey Manta”.

Say “Hey Manta” alone and wait for Listening. Ask a question in English, Hindi or Hinglish. Follow up without repeating the wake phrase. Enable Speak replies for audio. After 15 idle seconds by default, the provider disconnects and local microphone listening resumes. Stop disarms listening. A five-minute limit also turns hands-free listening off.

Anyone who says the phrase may start sharing your screen and microphone. Use the Local wake benchmark with listening off to check false activations before enabling this mode. See the [voice setup and measurements](README.md#hands-free-conversations).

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
