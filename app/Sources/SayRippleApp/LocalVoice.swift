// SPDX-License-Identifier: MIT
import AppKit
import AVFoundation
import Speech
import SayRippleClient
import SayRippleCore

/// Deliberately narrow offline vocabulary. Never pass dictated text to the executor.
enum LocalLaunch: String {
    case calculator = "Calculator", textEdit = "TextEdit"
    static func parse(_ phrase: String) -> LocalLaunch? {
        let text = phrase.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.contains("?"), text.allSatisfy({ $0.isLetter || $0.isWhitespace || ",.!".contains($0) }) else { return nil }
        var words = text.split { !$0.isLetter }.map(String.init)
        if words.starts(with:["hey","manta"]) { words.removeFirst(2) }
        switch words {
        case ["open","calculator"]: return .calculator
        case ["open","text","edit"], ["open","textedit"]: return .textEdit
        default: return nil
        }
    }
    var bundle: String { self == .calculator ? "com.apple.calculator" : "com.apple.TextEdit" }
    var path: String { "/System/Applications/\(rawValue).app" }
}

/// One explicitly armed request can authorize at most one launch.
/// Cancel and replacement invalidate even late final recognition callbacks.
struct LocalVoiceGate {
    private var pending: UUID?

    mutating func arm(_ id: UUID) { pending = id }
    mutating func cancel() { pending = nil }

    mutating func accept(_ text: String, id: UUID, final: Bool, failed: Bool) -> LocalLaunch? {
        guard pending == id, final || failed else { return nil }
        pending = nil
        return failed ? nil : LocalLaunch.parse(text)
    }
}

@MainActor final class LocalVoice: NSObject, NSApplicationDelegate {
    private let overlay = OverlayController()
    private let speaker = AVSpeechSynthesizer()
    private var item: NSStatusItem?
    private var stream: MicStreamer?
    private var recognizer: SFSpeechRecognizer?
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var task: SFSpeechRecognitionTask?
    private var gate = LocalVoiceGate()
    private var generation = UUID()
    private var endpoint = UUID()
    private func endUtterance() {
        guard let mic = stream else { return }
        stream = nil
        mic.stop()
        request?.endAudio()
        status("Checking")
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        item = NSStatusBar.system.statusItem(withLength:NSStatusItem.variableLength)
        item?.button?.title = "Manta"
        let menu = NSMenu()
        for (name,action) in [("Listen for one command",#selector(listen)),("Stop",#selector(stop))] {
            menu.addItem(withTitle:name,action:action,keyEquivalent:"").target = self
        }
        menu.addItem(withTitle:"Quit Manta",action:#selector(NSApplication.terminate(_:)),keyEquivalent:"q")
        item?.menu = menu
        overlay.model.onStop = { [weak self] in self?.stop() }
        overlay.model.followPointer = false
        overlay.show()
        status("Idle")
    }

    func applicationWillTerminate(_ notification: Notification) {
        stop()
        overlay.hide()
    }

    private func status(_ text: String) {
        item?.button?.title = "Manta · " + text
        print(text)
        fflush(stdout)
    }

    @objc private func stop() {
        gate.cancel()
        generation = UUID()
        stream?.stop()
        stream = nil
        task?.cancel()
        task = nil
        request = nil
        recognizer = nil
        speaker.stopSpeaking(at:.immediate)
        overlay.model.setMicLevel(0)
        overlay.model.set(state:.idle)
        status("Idle")
    }

    private func fail(_ message: String) {
        stop()
        overlay.model.showError(message)
        status(message)
    }

    @objc private func listen() {
        stop()
        let id = generation
        gate.arm(id)
        status("Permissions")
        Task { @MainActor in
            let permission = await AVCaptureDevice.requestAccess(for:.audio)
            guard generation == id else { return }
            guard permission else { fail("Allow Microphone"); return }
            let speech = await AppleOnDeviceSpeech().authorize()
            guard generation == id else { return }
            guard speech else { fail("Allow Speech Recognition"); return }
            guard let r = SFSpeechRecognizer(locale:Locale(identifier:"en-US")), r.isAvailable,
                  r.supportsOnDeviceRecognition else { fail("US English Dictation unavailable"); return }
            recognizer = r
            let req = AppleOnDeviceSpeech.request()
            req.contextualStrings = ["Open Calculator","Open TextEdit"]
            req.shouldReportPartialResults = true
            request = req
            let mic = MicStreamer()
            stream = mic
            mic.onChunk = { [weak self] data in
                DispatchQueue.main.async {
                    guard let self, self.generation == id, self.stream != nil,
                          let b = AppleOnDeviceSpeech.buffer(data) else { return }
                    self.request?.append(b)
                }
            }
            mic.onLevel = { [weak self] level in
                DispatchQueue.main.async {
                    guard let self, self.generation == id else { return }
                    self.overlay.model.setMicLevel(level)
                }
            }
            task = r.recognitionTask(with:req) { [weak self] result, error in
                let phrase = result?.bestTranscription.formattedString ?? ""
                let final = result?.isFinal == true
                DispatchQueue.main.async {
                    guard let self, self.generation == id else { return }
                    if let target = self.gate.accept(phrase, id: id, final: final, failed: error != nil) {
                        self.run(target)
                    } else if error != nil {
                        self.fail("Speech recognition failed")
                    } else if final {
                        self.fail("No matching command")
                    } else if !phrase.isEmpty {
                        self.overlay.model.transcript(phrase)
                        let token = UUID()
                        self.endpoint = token
                        DispatchQueue.main.asyncAfter(deadline:.now()+1.1) { [weak self] in
                            guard let self, self.generation == id, self.endpoint == token else { return }
                            self.endUtterance()
                        }
                    }
                }
            }
            do { try mic.start() } catch { fail("Microphone unavailable"); return }
            status("Listening")
            overlay.model.set(state:.listening,text:"Say “Open Calculator” or “Open TextEdit”")
            DispatchQueue.main.asyncAfter(deadline:.now()+12) { [weak self] in
                guard let self, self.generation == id else { return }
                self.endUtterance()
            }
            DispatchQueue.main.asyncAfter(deadline:.now()+17) { [weak self] in
                guard let self, self.generation == id else { return }
                self.fail("Try again")
            }
        }
    }

    private func run(_ target: LocalLaunch) {
        stop()
        let id = generation
        status("Opening " + target.rawValue)
        overlay.model.set(state:.working,text:"Opening " + target.rawValue)
        speaker.speak(AVSpeechUtterance(string:"Opening " + target.rawValue))
        Task { @MainActor in
            try? await Task.sleep(nanoseconds:900_000_000)
            guard generation == id else { return }
            if self.windowTarget(target) == nil {
                let ok = await Task.detached {
                    let executor = Executor(mode:.drive)
                    executor.resolveOpen = { name in name == target.rawValue ? .app(path:target.path) : nil }
                    return executor.execute(.open(target:target.rawValue),mapping:nil).ok
                }.value
                guard generation == id else { return }
                guard ok else { fail("Could not open app"); return }
            }
            for _ in 0..<25 {
                guard generation == id else { return }
                if let p = self.windowTarget(target) {
                    overlay.model.point(to:p,hold:4)
                    let answer = target.rawValue + " is open."
                    status(answer)
                    overlay.model.say(answer)
                    speaker.speak(AVSpeechUtterance(string:answer))
                    overlay.model.set(state:.idle)
                    return
                }
                try? await Task.sleep(nanoseconds:120_000_000)
            }
            fail("No visible app window")
        }
    }

    private func windowTarget(_ target: LocalLaunch) -> CGPoint? {
        guard let app = NSWorkspace.shared.frontmostApplication, app.bundleIdentifier == target.bundle,
              let windows = CGWindowListCopyWindowInfo([.optionOnScreenOnly,.excludeDesktopElements],0) as? [[String:Any]] else { return nil }
        for w in windows where w["kCGWindowOwnerPID"] as? Int32 == app.processIdentifier && w["kCGWindowLayer"] as? Int == 0 {
            guard let bounds = w["kCGWindowBounds"] as? NSDictionary,
                  let rect = CGRect(dictionaryRepresentation:bounds), rect.width > 100, rect.height > 60 else { continue }
            return CGPoint(x:rect.midX,y:rect.minY+22)
        }
        return nil
    }
}
