<p align="center">
  <img src="assets/sayripple/manta.png" width="112" alt="Manta, the blue winged pointer">
</p>
<h1 align="center">SayRipple</h1>
<p align="center"><strong>Talk to Manta. Watch it work on your Mac.</strong></p>
<p align="center">
  <a href="#quick-start">Quick start</a> ·
  <a href="#choose-a-mode">Modes</a> ·
  <a href="#try-it">Examples</a> ·
  <a href="#what-gets-shared">Privacy</a> ·
  <a href="#upgrading-to-sayripple-08">Upgrade</a> ·
  <a href="#development">Development</a> ·
  <a href="LICENSE">MIT license</a>
</p>

<p align="center">
  <img src="assets/sayripple/welcome.png" width="620" alt="SayRipple welcome screen with the Manta microphone meter and preview controls">
</p>

SayRipple is a macOS menu bar app for working by voice or text. **Manta** is the assistant and the winged cursor that shows you where it’s looking. Ask it to point out a setting, explain a window, or operate an app while you watch.

**Preview 0.8 · Apple silicon · macOS 14 or later**

## Choose a mode

| What you want to do | Where to start | What Manta can do |
| --- | --- | --- |
| See Manta swim across your desktop | [Floating companion](#floating-manta) | Follow your pointer locally with the microphone off. |
| Launch an app by voice without an API key | [Local voice launcher](#local-voice-launcher) | Open Calculator or TextEdit after you explicitly start listening. |
| Get help with a window | [Main app](#quick-start) | Point out controls, annotate or act within the selected control mode. |
| Ask follow-up questions while sharing a screen | [Hands-free Live](#hands-free-conversations) | Stream audio and screen frames to a configured provider, then return to local standby after inactivity. |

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

## Floating Manta

In the main app, right-click the menu bar icon and choose **Float Manta** if the pointer is hidden. Choose **Hide floating Manta** to dismiss it. Turn on **Follow my cursor when idle** if you want Manta to follow your mouse between actions.

For the standalone companion, quit SayRipple and run this command with the app installed in Applications.

```bash
open -n /Applications/SayRipple.app --args --float-manta
```

Move your pointer and pause to see Manta glide, turn and hover. Clicks pass through to your apps. This mode runs without the AI engine, microphone or screen capture. Use the Manta menu to hide or quit.

### Voice and action targets

During a task in the main app, Manta’s nose marks the target supplied by the executor. That target can be a screen coordinate, an accessibility element or a Guide annotation. In Guide, you make the clicks. In Drive, the app can move your pointer and you can take over. Reduce Motion and Increase Contrast use the compact pointer.

### Local voice launcher

Quit other SayRipple instances, then run the following from Terminal.

```bash
open -n /Applications/SayRipple.app --args --local-voice
```

1. The launcher starts idle with the microphone off. Choose **Manta → Listen for one command**.
2. Allow Microphone and Speech Recognition when prompted. Wait for **Listening**.
3. Say **“Open Calculator”** or **“Open TextEdit”** and pause. Manta checks the foreground window before confirming the result.
4. Choose **Stop** to cancel a pending request or **Listen for one command** to try again.

This mode uses on-device US English recognition. The microphone closes after one utterance or 12 seconds. Only a final, successful match can bring either app forward. The launcher reads window bounds locally and sends no dictated text to a planner. It has no general mouse or keyboard control. For broader tasks, use the main app.

## Hey Manta

### One command

Leave **Start Live after the wake phrase** off.

After setup, open **Settings → Voice → Listen for “Hey Manta”** and allow Microphone and Speech Recognition. The menu bar shows **Hey Manta** while the microphone is on. Try this in Dry-run first.

> Hey Manta, scroll down.

Speak in one phrase, or say “Hey Manta” and wait for the floating listening meter. Finish one short command within nine seconds. Say “cancel” instead to discard it. The listener returns to standby after a command. Select **Turn off** in the menu panel to stop listening.

This opt-in feature uses Apple's on-device US English speech recognition. Wake audio stays on the Mac. Completed command text follows the same provider and screen-sharing settings as typing. This is phrase recognition, not speaker authentication. Other voices or audio playing nearby can trigger it.

### Hands-free conversations

1. Configure a [Live provider](#live-voice) and enable **Speak replies** for spoken answers. Start with Dry-run and a single test window.
2. In **Settings → Voice**, turn off wake listening before selecting **Start Live after the wake phrase**. If prompted, choose **Review Live sharing…**. Approving starts Live immediately. Turn Live off before arming the listener.
3. Enable **Listen for “Hey Manta”**. Say just “Hey Manta” and pause. Once the meter says **Listening**, try “What’s open here?” followed by “Iska Hindi mein summary do.”
4. After 15 seconds of inactivity, Manta closes the Live connection and resumes local listening. Choose 10, 15, 30 or 60 seconds under **Return to standby after**. Stop, sleep or the five-minute session limit disarms hands-free listening.

**Anyone nearby can trigger sharing.** Standby keeps the microphone open locally. A speech detector selects short clips for Apple’s on-device US English recognizer. A matching phrase starts sharing microphone audio and screen frames with the configured providers. Language support and interruption timing depend on the provider.

### Neural Hey Manta filter (preview)

With listening off, open **Settings → Voice → Neural Hey Manta filter (preview)**. This optional on-device network screens isolated wake phrases before Apple verifies them. It applies to hands-free Live and local trials. One-shot commands are unchanged. The filter starts off because it missed three of 12 held-out synthetic targets and the USB microphone test produced no detections. [Read the measurements and reproduce the tests](scripts/wake/README.md).

### Check wake accuracy on your Mac

With Live and wake listening off, open **Settings → Voice → Local wake benchmark**. Alternate **Test Hey Manta** with **Test another phrase** using near matches like “Hey Amanda.” Compare misses, false wakes and median and 95th-percentile delays in quiet and noisy rooms. Trials pause screen sharing and never start Live. Connection time is shown separately after a real activation.

The [offline benchmark](scripts/benchmark-wake.swift) measures speech segmentation alone. Across 42 synthesized clips, the detector forwarded all six target clips and all 36 other spoken clips for verification. Median endpoint delay was 321 ms and the 95th percentile was 344 ms, including the 320 ms pause. These figures exclude phrase recognition, network time and spoken replies.

## Live voice

In **Settings → Voice**, choose Gemini Live, Gemini Live Duplex, OpenAI Realtime or Realtime Mini. Set the matching provider key and restart after changing providers. Turn on **Live voice** from the menu bar. The floating meter shows microphone activity and the sharing scope.

Manta’s wings follow reply volume. Try interrupting a reply with “Stop” or “Manta ruko.” Live adjusts screen capture pacing as speech and tasks progress. Enable **Echo cancellation for Live** before connecting, or use headphones if your audio device cannot use voice processing.

Try “Manta, what can you see in this window?” Manually started Live listens continuously without a wake phrase and switches off Hey Manta. Turn Live off when you finish.

## What gets shared

- **Dry-run controls input.** Screens, prompts or audio can still go to your chosen providers. Use a test window without personal data.
- **Private mode limits capture to one app.** Whole-screen sharing can include other windows and notifications.
- **Live sends microphone audio and periodic screen frames** to the selected provider. Local-only speech settings disable Live. Cloud use may incur charges.
- **Keys saved in the app use macOS Keychain.** Never commit credentials. Review requests involving sensitive data, payments, deletion or sending messages yourself.

## Upgrading to SayRipple 0.8

**Mac app** — Quit the previous version before replacing it in Applications. The ZIP includes a matching client and engine. SayRipple keeps the existing bundle identifier, Keychain service and desktop data paths, including `~/.drift`. macOS may ask for permissions again. See the [setup guide](GUIDE.md).

**Source and CLI installations** — Rebuild the client and engine from the same checkout. Their session handshake changed with the rename. If you run the engine separately, stop the previous engine before reconnecting.

| Component | What to update |
| --- | --- |
| Mac client | Run `bash build-sayripple.sh` from the repository root. |
| Python engine | Reinstall the editable package using the [development commands](#development). Use `import sayripple` in Python and `sayripple` in the terminal. |
| CLI configuration | Copy existing settings to `~/.config/sayripple/config.toml` or use `sayripple.toml` in the working directory. |
| Environment | Update app-specific variables to the `SAYRIPPLE_` prefix. Provider key names stay the same. See [the environment example](.env.example). |

## Development

The Swift client captures the selected screen area, handles audio and draws Manta. A local WebSocket carries events and media to a Python engine. The engine routes requests to local shortcuts or model providers. Action checks run before the client posts input.

| Component | Source |
| --- | --- |
| Menu bar, settings and onboarding | [SayRippleApp](app/Sources/SayRippleApp) |
| Shared types, permissions and coordinate mapping | [SayRippleCore](app/Sources/SayRippleCore) |
| Cursor, voice and screen overlays | [SayRippleClient](app/Sources/SayRippleClient/UI) |
| Local command handling and tests | [LocalVoice.swift](app/Sources/SayRippleApp/LocalVoice.swift) · [LocalVoiceTests.swift](app/Tests/SayRippleAppTests/LocalVoiceTests.swift) |
| Neural wake filter and measurements | [MantaKeyword.swift](app/Sources/SayRippleCore/MantaKeyword.swift) · [Benchmarks](scripts/wake/README.md) |
| Planner and Live sessions | [brain](src/sayripple/brain) · [live](src/sayripple/live) |
| Action checks and execution | [safety](src/sayripple/safety) · [executor](app/Sources/SayRippleClient/Executor.swift) |
| Message formats | [Protocol](protocol/README.md) · [Session schema](protocol/sayripple-protocol.v1.json) |
| Windows and Linux clients | [Rust workspace](clients/README.md) |

Run focused tests from the repository root. The Python command uses a virtual environment with the project's development dependencies.

```bash
bash app/scripts/test.sh --filter 'BrainProof|ProtocolSpec|LocalVoice|Manta|Onboarding|Flight|LiveProtocol'
python3.13 -m venv .venv
.venv/bin/python -m pip install -e '.[dev]'
.venv/bin/python -m pytest tests/test_live.py tests/test_guide.py tests/test_manta_conversation.py tests/test_protocol_spec.py tests/test_owner_token.py
```

## License

See the [MIT license](LICENSE) and [third-party notices](NOTICE.md).
<!-- SPDX-License-Identifier: MIT -->
