<p align="center">
  <img src="assets/sayripple/manta.png" width="112" alt="Manta, the blue winged pointer">
</p>
<h1 align="center">SayRipple</h1>
<p align="center"><strong>Talk to Manta. Watch it work on your Mac.</strong></p>
<p align="center">
  <a href="#quick-start">Quick start</a> ·
  <a href="#try-it">Examples</a> ·
  <a href="#what-gets-shared">Privacy</a> ·
  <a href="#development">Development</a> ·
  <a href="LICENSE">MIT license</a>
</p>

<p align="center">
  <img src="assets/sayripple/welcome.png" width="620" alt="SayRipple welcome screen with the Manta microphone meter and preview controls">
</p>

SayRipple is a macOS menu bar app for working by voice or text. **Manta** is the assistant and the winged cursor that shows you where it’s looking. Ask it to point out a setting, explain a window, or operate an app while you watch.

**Preview 0.7 · Apple silicon · macOS 14 or later**

## Quick start

If you already have the Mac ZIP, unzip it and move **SayRipple.app** to Applications. To build from this repository, install Swift 6.3 command line tools and Python 3.13, then run the following with an account that has repository access.

```bash
git clone https://github.com/Sohail-9/sayripple.git
cd sayripple
bash build-sayripple.sh
open build
```

The script downloads the pinned Python runtime and dependencies and creates `build/SayRipple-Mac.zip`. The app includes its own engine. This build is locally signed and has no Apple notarization.

1. **Open SayRipple** and try the Voice, Pointer and Highlights previews. These use sample data. Click **Set up SayRipple** to continue.
2. **Choose a planner** or try Demo for a simulated interaction. For a cloud model, connect a supported account or supply the corresponding API key in the app.
3. **Pick one app** in Private mode. Start with Calculator and Dry-run. Screen Recording lets Manta see the window, Microphone enables speech, and Accessibility enables control. Reopen SayRipple if macOS requests it.
4. **Open the winged menu bar icon** and type a request or hold the talk shortcut shown in the panel. For hands-free commands, enable [Hey Manta](#hey-manta).

> **Press Escape twice within one second to stop.** Check the result before retrying. Stopping cannot undo an action that already ran.

## Try it

| Mode | Try saying | What to expect |
| --- | --- | --- |
| Dry-run | “Click seven.” | Review the planned action without sending input. |
| Guide | “Show me where to change the view.” | Manta can point and draw. You make the clicks. |
| Background | “Click seven.” | Manta attempts to press the button in the target app. |
| Drive | “Scroll down one page.” | Manta can use foreground input after you enable Drive. |

<p align="center">
  <img src="assets/sayripple/pointer.png" width="47%" alt="Pointer preview targeting Save">
  <img src="assets/sayripple/highlights.png" width="47%" alt="Highlights preview with a numbered annotation around Save">
</p>

Use **Annotate** to enable drawings, draft a highlight request, or clear marks. The images above show the built-in practice interface. Results in other apps depend on the selected model and the controls the app exposes.

## Hey Manta

After setup, open **Settings → Voice → Listen for “Hey Manta”** and allow Microphone and Speech Recognition. The menu bar shows **Hey Manta** while the microphone is on. Try this in Dry-run first.

> Hey Manta, scroll down.

Speak in one phrase, or say “Hey Manta” and wait for the floating listening meter. Finish one short command within nine seconds. Say “cancel” instead to discard it. The listener returns to standby after a command. Select **Turn off** in the menu panel to stop listening.

This opt-in feature uses Apple's on-device US English speech recognition. Wake audio stays on the Mac. Completed command text follows the same provider and screen-sharing settings as typing. This is phrase recognition, not speaker authentication. Other voices or audio playing nearby can trigger it.

## Live voice

In **Settings → Voice**, choose Gemini Live, Gemini Live Duplex, OpenAI Realtime or Realtime Mini. Set the matching provider key and restart after changing providers. Turn on **Live voice** from the menu bar. The floating meter shows microphone activity and the sharing scope.

Try “Manta, what can you see in this window?” Live listens continuously without a wake phrase and switches off Hey Manta. Turn Live off when you finish.

## What gets shared

- **Dry-run controls input.** Screens, prompts or audio can still go to your chosen providers. Use a test window without personal data.
- **Private mode limits capture to one app.** Whole-screen sharing can include other windows and notifications.
- **Live sends microphone audio and periodic screen frames** to the selected provider. Local-only speech settings disable Live. Cloud use may incur charges.
- **Keys saved in the app use macOS Keychain.** Never commit credentials. Review requests involving sensitive data, payments, deletion or sending messages yourself.

Upgrading from Drift? Quit the old app first. SayRipple keeps the original bundle identifier, Keychain service and local data paths, including `~/.drift`. macOS may ask for permissions again. See the [setup guide](GUIDE.md) for more detail.

## Development

The Swift client captures the selected screen area, handles audio and draws Manta. A local WebSocket carries events and media to a Python engine. The engine routes requests to local shortcuts or model providers. Action checks run before the client posts input.

| Component | Source |
| --- | --- |
| Menu bar, settings and onboarding | [FreefallApp](app/Sources/FreefallApp) |
| Cursor, voice and screen overlays | [FreefallClient](app/Sources/FreefallClient/UI) |
| Planner and Live sessions | [brain](src/freefall/brain) · [live](src/freefall/live) |
| Action checks and execution | [safety](src/freefall/safety) · [executor](app/Sources/FreefallClient/Executor.swift) |
| Message formats | [Protocol](protocol/README.md) |

Run focused tests from the repository root. The Python command uses a virtual environment with the project's development dependencies.

```bash
bash app/scripts/test.sh --filter 'Manta|Onboarding|Flight|LiveProtocol'
python3.13 -m venv .venv
.venv/bin/python -m pip install -e '.[dev]'
.venv/bin/python -m pytest tests/test_live.py tests/test_guide.py
```

## Credits

SayRipple is a macOS fork of [Freefall](https://github.com/walidboulanouar/freefall/tree/67d375713405aab12cea4bc5eadab121d822af71). Thank you to the Freefall contributors for the desktop client, voice infrastructure and computer-control engine. The [MIT license](LICENSE) and [upstream README](FREEFALL.md) are included. Upstream build targets, benchmarks and platform support describe Freefall. Use the SayRipple build script above for this preview.
