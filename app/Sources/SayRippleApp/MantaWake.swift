// SPDX-License-Identifier: MIT
import SayRippleCore
import AppKit
import AVFoundation
import SayRippleClient
import Speech

/// Partial recognition is for feedback only. Never execute a provisional transcript.
struct MantaWakeGate {
    enum Result: Equatable {
        case ignore, waiting, cancel, send(String)
    }
    private(set) var waiting = false
    mutating func consume(_ text: String, final: Bool) -> Result {
        let words = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let match = words.range(of: #"(?i)^hey[\s,!.?]+manta(?=$|[\s,!.?:;])"#, options: .regularExpression)
        guard waiting || match != nil else { return .ignore }
        let command = (match.map { String(words[$0.upperBound...]) } ?? words)
            .trimmingCharacters(in: CharacterSet.whitespacesAndNewlines.union(CharacterSet(charactersIn: ",.:;!?")))
        let normalized = command.lowercased()
        if ["cancel","stop","never mind","nevermind","go back to sleep"].contains(normalized) {
            waiting = false
            return .cancel
        }
        guard final else { return .waiting }
        guard !command.isEmpty else {
            if waiting { waiting = false; return .cancel }
            waiting = true
            return .waiting
        }
        waiting = false
        return .send(command)
    }
}

/// All state transitions and audio appends are serialized on the main queue.
/// Each recognition window has its own token so late finals cannot act twice.
final class MantaWake {
    enum Phase: Equatable {
        case off, authorizing, standby, listening, conversation, failed(String)
        var enabled: Bool {
            switch self { case .off, .failed: return false; default: return true }
        }
        var note: String {
            switch self {
            case .off: return "Off"
            case .authorizing: return "Checking microphone and speech permissions…"
            case .standby: return "On this Mac · Say “Hey Manta”"
            case .conversation: return "Live · microphone and screen shared"
            case .listening: return "Listening for one command…"
            case .failed(let reason): return reason
            }
        }
    }
    private var detector = MantaPhraseDetector()
    private var generation = UUID()
    private var window = UUID()
    private var task: SFSpeechRecognitionTask?
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var recognizer: SFSpeechRecognizer?
    private var stream: MicStreamer?
    private var gate = MantaWakeGate()
    private weak var owner: AppState?
    private var timeout: DispatchWorkItem?
    private var endpoint: DispatchWorkItem?
    private var lastAudio = 0.0
    private var attempts = 0
    private var closing = false
    private var monitors: [Any] = []
    private var observers: [NSObjectProtocol] = []
    private var lockObserver: NSObjectProtocol?
    private var lastEsc = -10.0

    static func makeRequest() -> SFSpeechAudioBufferRecognitionRequest {
        let req = AppleOnDeviceSpeech.request()
        req.shouldReportPartialResults = true
        req.contextualStrings = ["Hey Manta", "Manta"]
        return req
    }

    func stop(_ phase: Phase = .off) {
        if let state = owner, state.conversation != nil {
            state.finishConversation(rearm:false)
            return
        }
        generation = UUID()
        endWindow()
        stream?.stop()
        stream = nil
        recognizer = nil
        monitors.forEach { NSEvent.removeMonitor($0) }
        monitors.removeAll()
        observers.forEach { NSWorkspace.shared.notificationCenter.removeObserver($0) }
        observers.removeAll()
        if let lockObserver { DistributedNotificationCenter.default().removeObserver(lockObserver) }
        lockObserver = nil
        owner?.trialExpected = nil
        owner?.wakePhase = phase
        owner = nil
    }

    private func endWindow() {
        window = UUID()
        timeout?.cancel()
        endpoint?.cancel()
        task?.cancel()
        task = nil
        request = nil
        closing = false
    }

    func enable(_ state: AppState) {
        stop()
        owner = state
        guard state.canWake else { stop(.failed("Finish setup and stop Live or push-to-talk first.")); return }
        if state.trialExpected == nil && state.wakeToLive && !state.permitsWakeLive {
            stop(.failed("Finish active tasks, disable local-only speech and approve Live sharing first."))
            return
        }
        let token = generation
        state.wakePhase = .authorizing
        Task { @MainActor [weak self] in
            let micOK = await AVCaptureDevice.requestAccess(for: .audio)
            guard let self, self.generation == token else { return }
            guard micOK else { self.stop(.failed("Allow Microphone in System Settings → Privacy & Security.")); return }
            let speechOK = await AppleOnDeviceSpeech().authorize()
            guard self.generation == token else { return }
            guard speechOK else { self.stop(.failed("Allow Speech Recognition in System Settings → Privacy & Security.")); return }
            guard state.canWake else { self.stop(); return }
            guard let r = SFSpeechRecognizer(locale: Locale(identifier:"en-US")), r.supportsOnDeviceRecognition, r.isAvailable else {
                self.stop(.failed("On-device English (US) speech is unavailable. Check macOS Dictation languages."))
                return
            }
            self.recognizer = r
            self.begin(state, token: token)
        }
    }

    private func begin(_ state: AppState, token: UUID) {
        if state.wakeToLive || state.trialExpected != nil {
            guard state.permitsWakeLive || state.trialExpected != nil else { stop(); return }
            state.closeForStandby()
            detector = MantaPhraseDetector()
        }
        lastEsc = -10
        gate = MantaWakeGate()
        attempts = 0
        let mic = MicStreamer()
        stream = mic
        mic.deviceID = state.chosenMicrophone
        lastAudio = ProcessInfo.processInfo.systemUptime
        mic.onChunk = { [weak self] pcm in
            DispatchQueue.main.async {
                guard let self, self.generation == token else { return }
                guard self.stream != nil else { return }
                self.lastAudio = ProcessInfo.processInfo.systemUptime
                if self.owner?.wakeToLive == true || self.owner?.trialExpected != nil {
                    if self.task == nil, let clip = self.detector.push(pcm) { self.verify(clip) }
                    return
                }
                guard !self.closing, let request = self.request, let b = AppleOnDeviceSpeech.buffer(pcm) else { return }
                request.append(b)
            }
        }
        mic.onLevel = { [weak self] value in
            DispatchQueue.main.async {
                guard let self, self.generation == token, self.owner?.wakePhase == .listening else { return }
                self.owner?.voiceHUD.meter.level = value
            }
        }
        do { try mic.start() } catch { stop(.failed("Microphone unavailable. Check your input device.")); return }
        let escape: (NSEvent) -> Void = { [weak self] e in
            guard e.keyCode == 53, !e.isARepeat, let self, self.generation == token else { return }
            if e.timestamp - self.lastEsc <= 1 { self.stop() }
            self.lastEsc = e.timestamp
        }
        if let m = NSEvent.addLocalMonitorForEvents(matching:.keyDown,handler:{ escape($0); return $0 }) { monitors.append(m) }
        if let m = NSEvent.addGlobalMonitorForEvents(matching:.keyDown,handler:escape) { monitors.append(m) }
        for name in [NSWorkspace.willSleepNotification, NSWorkspace.screensDidSleepNotification, NSWorkspace.sessionDidResignActiveNotification] {
            observers.append(NSWorkspace.shared.notificationCenter.addObserver(forName:name,object:nil,queue:.main) { [weak self] _ in
                if self?.generation == token { self?.stop() }
            })
        }
        lockObserver = DistributedNotificationCenter.default().addObserver(forName:.init("com.apple.screenIsLocked"),object:nil,queue:.main) { [weak self] _ in
            if self?.generation == token { self?.stop() }
        }
        checkAudio(token)
        if state.wakeToLive || state.trialExpected != nil { state.wakePhase = .standby } else { listen() }
        if state.trialExpected != nil {
            state.trialStatus = "Speak now · one local trial"
            DispatchQueue.main.asyncAfter(deadline:.now()+8) { [weak self] in
                guard let self, self.generation == token, self.task == nil else { return }
                self.completeTrial(false, elapsed:0)
            }
        }
    }

    private func checkAudio(_ token: UUID) {
        DispatchQueue.main.asyncAfter(deadline:.now()+2) { [weak self] in
            guard let self, self.generation == token else { return }
            guard self.stream != nil else { return }
            if ProcessInfo.processInfo.systemUptime - self.lastAudio > 4 {
                self.stop(.failed("No microphone audio. Check the input and enable Hey Manta again."))
            } else { self.checkAudio(token) }
        }
    }

    private func completeTrial(_ matched: Bool, elapsed: Int) {
        guard let state = owner, let expected = state.trialExpected else { return }
        state.wakeTrial.record(expected:expected,matched:matched,milliseconds:elapsed)
        state.trialStatus = matched ? "Wake detected · \(elapsed) ms" : "No wake detected"
        stop()
    }

    /// Local-only isolated keyword verification. No clip is handed to Live.
    private func verify(_ clip: Data) {
        let started = ProcessInfo.processInfo.systemUptime
        guard owner?.neuralWake != true || MantaKeyword.accepts(clip) else {
            if owner?.trialExpected != nil { completeTrial(false, elapsed: 0) }
            return
        }
        guard let r = recognizer, r.supportsOnDeviceRecognition, r.isAvailable,
              let buffer = AppleOnDeviceSpeech.buffer(clip) else {
            stop(.failed("On-device speech unavailable.")); return
        }
        endWindow()
        let id = window
        let req = AppleOnDeviceSpeech.request()
        req.contextualStrings = ["Hey Manta"]
        request = req
        req.append(buffer)
        req.endAudio()
        task = r.recognitionTask(with:req) { [weak self] result,error in
            let matched = result?.isFinal == true && MantaPhraseDetector.matches(result?.bestTranscription.formattedString ?? "")
            let done = result?.isFinal == true || error != nil
            DispatchQueue.main.async {
                guard let self, done, self.window == id else { return }
                self.endWindow()
                if self.owner?.trialExpected != nil {
                    self.completeTrial(matched,elapsed:320 + Int(1000 * (ProcessInfo.processInfo.systemUptime - started)))
                    return
                }
                guard matched, let state = self.owner else { return }
                self.stream?.stop()
                self.stream = nil
                self.recognizer = nil
                state.startConversation()
            }
        }
        DispatchQueue.main.asyncAfter(deadline:.now()+4) { [weak self] in
            if let self, self.window == id {
                self.endWindow()
                if self.owner?.trialExpected != nil { self.completeTrial(false,elapsed:0) }
            }
        }
    }

    private func listen() {
        endWindow()
        guard let r = recognizer, r.supportsOnDeviceRecognition, r.isAvailable,
              owner?.canWake == true else { stop(.failed("Wake listening paused. Check speech availability and enable again.")); return }
        let id = window
        let req = Self.makeRequest()
        request = req
        owner?.wakePhase = gate.waiting ? .listening : .standby
        task = r.recognitionTask(with:req) { [weak self] result,error in
            let text = result?.bestTranscription.formattedString
            let final = result?.isFinal == true
            DispatchQueue.main.async {
                guard let self, self.window == id else { return }
                if let error, !final {
                    let e = error as NSError
                    if e.domain == "kAFAssistantErrorDomain" && e.code == 1110 {
                        self.restart(after:0.15)
                    } else if self.attempts < 2 {
                        self.attempts += 1
                        self.restart(after:1)
                    } else { self.stop(.failed("Local speech stopped. Check Speech Recognition and try again.")) }
                    return
                }
                guard let text else { return }
                self.attempts = 0
                self.receive(text,final:final)
            }
        }
        let limit = DispatchWorkItem { [weak self] in
            guard let self, self.window == id else { return }
            self.restart(after:0)
        }
        timeout = limit
        DispatchQueue.main.asyncAfter(deadline:.now() + (gate.waiting ? 9 : 50),execute:limit)
    }

    private func receive(_ text: String, final: Bool) {
        let action = gate.consume(text,final:final)
        switch action {
        case .cancel: restart(after:0.3); return
        case .send(let command):
            guard let state = owner, state.canWake, state.current == nil, state.pendingText.isEmpty else {
                restart(after:1); return
            }
            restart(after:1.5)
            state.session?.stopSpeaking()
            let savedDraft = state.draft
            state.ask(command)
            state.draft = savedDraft
            return
        case .waiting:
            if final { listen(); return }
            if owner?.wakePhase != .listening {
                owner?.wakePhase = .listening
                // A phrase heard near the end of a standby window still gets
                // a full command interval, bounded below the task lifetime.
                timeout?.cancel()
                let id = window
                let limit = DispatchWorkItem { [weak self] in
                    if self?.window == id { self?.restart(after:0) }
                }
                timeout = limit
                DispatchQueue.main.asyncAfter(deadline:.now()+9,execute:limit)
            }
        case .ignore:
            if final { restart(after:0); return }
        }
        guard !closing else { return }
        endpoint?.cancel()
        let id = window
        let finish = DispatchWorkItem { [weak self] in
            guard let self, self.window == id else { return }
            self.closing = true
            self.request?.endAudio()
            DispatchQueue.main.asyncAfter(deadline:.now()+3) { [weak self] in
                if self?.window == id { self?.restart(after:0) }
            }
        }
        endpoint = finish
        DispatchQueue.main.asyncAfter(deadline:.now()+1.6,execute:finish)
    }

    private func restart(after delay: Double) {
        endWindow()
        gate = MantaWakeGate()
        owner?.wakePhase = .standby
        let id = window
        DispatchQueue.main.asyncAfter(deadline:.now()+delay) { [weak self] in
            guard let self, self.window == id else { return }
            self.listen()
        }
    }
}
