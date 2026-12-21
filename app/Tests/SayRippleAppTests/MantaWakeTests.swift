// SPDX-License-Identifier: MIT
import Foundation
import SayRippleClient
import Testing
@testable import SayRippleApp

struct MantaWakeTests {
    @Test func localSpeechOnly() {
        let request = MantaWake.makeRequest()
        #expect(request.requiresOnDeviceRecognition)
        #expect(request.shouldReportPartialResults)
        #expect(request.contextualStrings.contains("Hey Manta"))
    }

    @Test func requiresWholeLeadingPhrase() {
        for text in ["", "Manta scroll down", "hey", "hey man", "hey mantas", "they Manta", "Please say Hey Manta", "hey mantaRay", "hey Manta2"] {
            var gate = MantaWakeGate()
            #expect(gate.consume(text,final:true) == .ignore)
            #expect(!gate.waiting)
        }
    }

    @Test func preservesCaseAndInteriorPunctuation() {
        var gate = MantaWakeGate()
        #expect(gate.consume("  HEY, MANTA! Open Project A, then B.",final:true) == .send("Open Project A, then B"))
        #expect(gate.consume("hey   manta scroll down",final:true) == .send("scroll down"))
    }

    @Test func neverActsOnPartialOrCorrectedWake() {
        var gate = MantaWakeGate()
        #expect(gate.consume("Hey Manta, send it",final:false) == .waiting)
        #expect(gate.consume("Hey Amanda, send it",final:true) == .ignore)
        #expect(gate.consume("send it",final:true) == .ignore)
    }

    @Test func separateUtteranceIsOneShot() {
        var gate = MantaWakeGate()
        #expect(gate.consume("Hey Manta.",final:true) == .waiting)
        #expect(gate.consume("scroll",final:false) == .waiting)
        #expect(gate.consume("scroll up",final:true) == .send("scroll up"))
        #expect(gate.consume("scroll up",final:true) == .ignore)
    }

    @Test func cancellationDisarmsFollowUp() {
        for cancel in ["Stop", "Cancel.", "Never mind", "go back to sleep", "Hey Manta", ""] {
            var gate = MantaWakeGate()
            _ = gate.consume("hey manta",final:true)
            #expect(gate.consume(cancel,final:true) == .cancel)
            #expect(gate.consume("click",final:true) == .ignore)
        }
    }

    @MainActor @Test func disabledUntilSetupAndNeverAutomaticallyArmed() {
        let name = "sayripple.wake.tests." + UUID().uuidString
        let defaults = UserDefaults(suiteName:name)!
        defer { defaults.removePersistentDomain(forName:name) }
        let state = AppState(store:defaults)
        #expect(state.wakePhase == .off)
        state.onboarded = false
        state.setWake(true)
        #expect(!state.wakePhase.enabled)
        state.setWake(false)
        #expect(state.wakePhase == .off)
    }
}
