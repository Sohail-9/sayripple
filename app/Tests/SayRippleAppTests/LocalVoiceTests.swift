// SPDX-License-Identifier: MIT
import Foundation
import Testing
@testable import SayRippleApp

struct LocalVoiceTests {
    @Test func acceptsOnlyExactLaunchRequests() {
        #expect(LocalLaunch.parse("Hey Manta, open Calculator.") == .calculator)
        #expect(LocalLaunch.parse("Open Text Edit") == .textEdit)
        #expect(LocalLaunch.parse("Open TextEdit") == .textEdit)
        for s in ["don't open calculator", "Open Terminal", "open calculator and send", "calculator", "open 2 calculator", "open calculator?", "open /Calculator", ""] {
            #expect(LocalLaunch.parse(s) == nil)
        }
    }

    @Test func requiresExplicitListeningAndConsumesOnlyOneFinal() {
        var gate = LocalVoiceGate()
        let id = UUID()
        let phrase = "Open Calculator"
        #expect(gate.accept(phrase, id: id, final: true, failed: false) == nil)
        gate.arm(id)
        #expect(gate.accept(phrase, id: id, final: false, failed: false) == nil)
        #expect(gate.accept(phrase, id: id, final: true, failed: false) == .calculator)
        #expect(gate.accept(phrase, id: id, final: true, failed: false) == nil)
    }

    @Test func stopErrorAndReplacedRequestBlockLateResults() {
        var gate = LocalVoiceGate()
        let old = UUID(), current = UUID()
        let phrase = "Open TextEdit"
        gate.arm(old)
        gate.cancel()
        #expect(gate.accept(phrase, id: old, final: true, failed: false) == nil)
        gate.arm(old)
        gate.arm(current)
        #expect(gate.accept(phrase, id: old, final: true, failed: false) == nil)
        #expect(gate.accept(phrase, id: current, final: true, failed: true) == nil)
        #expect(gate.accept(phrase, id: current, final: true, failed: false) == nil)
    }
}
