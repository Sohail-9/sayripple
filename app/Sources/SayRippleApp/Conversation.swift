// SPDX-License-Identifier: MIT
import SayRippleClient
import SayRippleCore
import Foundation

extension AppState {
    var permitsWakeLive: Bool {
        canWake && !voiceKeptLocal && !voiceStaysLocal && current == nil &&
        pendingText.isEmpty && !quietSessions && consent.covers(recipients(includeLive:true))
    }

    func startConversation() {
        guard permitsWakeLive, wakeToLive, wakePhase == .standby else {
            wake.stop(.failed("Review Live sharing and local speech settings before trying again."))
            return
        }
        conversation = MantaConversation(now:audioClock(),seconds:followUpSeconds)
        wakePhase = .conversation
        setLive(true, fromWake:true)
        guard live else { finishConversation(rearm:false); return }
        voiceHUD.meter.caption = "Connecting…"
        let id = UUID()
        conversationID = id
        pollConversation(id)
    }

    func pollConversation(_ id: UUID) {
        guard conversationID == id, let turn = conversation else { return }
        let busy = current != nil || label == .working || label == .thinking || label == .waiting
        if busy { conversation?.activity(audioClock()) }
        switch turn.decision(audioClock(),busy:busy) {
        case .disconnect:
            finishConversation(rearm:false)
            showProblem("Hands-free Live reached its connection or five-minute session limit. Listening is off.")
        case .standby:
            finishConversation(rearm:true)
        case .keep:
            DispatchQueue.main.asyncAfter(deadline:.now()+0.5) { [weak self] in self?.pollConversation(id) }
        }
    }

    func closeForStandby() {
        connectionAttempt = UUID()
        reconnectWork?.cancel()
        session?.close()
        session = nil
        status = .off
        label = .idle
    }

    func finishConversation(rearm: Bool) {
        guard conversation != nil else { return }
        conversation = nil
        conversationID = UUID()
        if live { endLive(notify:true) }
        closeForStandby()
        wake.stop()
        if rearm && permitsWakeLive && wakeToLive { wake.enable(self) }
    }

    func showVoiceLevel(_ level: Double) {
        guard live else { return }
        let now = audioClock()
        if level > 0 {
            conversation?.activity(now)
            playbackUntil = now + 0.22
            voiceHUD.meter.caption = "Speaking"
            voiceHUD.meter.level = level
            overlay.model.setMicLevel(level)
        } else {
            playbackUntil = 0
            voiceHUD.meter.caption = "Listening"
            voiceHUD.meter.level = 0
            overlay.model.setMicLevel(0)
        }
    }
}
