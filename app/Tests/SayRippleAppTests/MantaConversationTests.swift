// SPDX-License-Identifier: MIT
import Foundation
import SayRippleCore
import Testing
@testable import SayRippleApp

struct MantaConversationTests {
    @Test func neuralGateRejectsInvalidAndSilentInput() {
        for count in [0, 1919, 9601, 48000, 144002] {
            #expect(!MantaKeyword.accepts(Data(count: count)))
        }
        let tone = (0..<24000).map { Int16(6000*sin(Double($0)*0.1)) }
        let data = tone.withUnsafeBytes { Data($0) }
        #expect(MantaFeatures.extract(data)?.count == 280)
        let score = MantaKeyword.score(data)
        #expect(score > 0 && score <= 1)
    }

    @Test func shortSpeechOnly() {
        let quiet = Data(count:1920)
        let speech = Data(repeating:12,count:1920)
        var detector = MantaPhraseDetector()
        for _ in 0..<200 { #expect(detector.push(quiet) == nil) }
        for _ in 0..<15 { #expect(detector.push(speech) == nil) }
        for _ in 0..<7 { #expect(detector.push(quiet) == nil) }
        #expect(detector.push(quiet)?.count == 27*1920)
        for _ in 0..<105 { #expect(detector.push(speech) == nil) }
        for _ in 0..<9 { #expect(detector.push(quiet) == nil) }
        #expect(detector.push(speech) == nil)
        for _ in 0..<9 { #expect(detector.push(quiet) == nil) }
    }

    @Test func isolatedWakeOnly() {
        #expect(MantaPhraseDetector.matches("Hey, Manta!"))
        #expect(MantaPhraseDetector.matches("हे मांटा"))
        for phrase in ["Hey Amanda", "Hey Santa", "Manta", "Hey Manta open settings", "they manta", "Hey Manta 2"] {
            #expect(!MantaPhraseDetector.matches(phrase))
        }
    }

    @Test func connectionTimeoutAndHardLimit() {
        var turn = MantaConversation(now:1,seconds:987)
        #expect(turn.seconds == 15)
        #expect(turn.decision(25,busy:false) == .keep)
        #expect(turn.decision(26,busy:true) == .disconnect)
        turn.connected(3)
        turn.activity(300)
        #expect(turn.decision(301,busy:true) == .disconnect)
    }

    @Test func turnExtendsOnFollowUp() {
        var turn = MantaConversation(now:0,seconds:15)
        turn.connected(5)
        turn.activity(19)
        #expect(turn.decision(33.9,busy:false) == .keep)
        #expect(turn.decision(34,busy:true) == .keep)
        #expect(turn.decision(34,busy:false) == .standby)
    }

    @Test func trialsReportOnlyAggregateTiming() {
        var t = MantaTrial()
        t.record(expected:true,matched:true,milliseconds:520)
        t.record(expected:true,matched:false,milliseconds:0)
        t.record(expected:false,matched:true,milliseconds:810)
        #expect(t.summary == "Detected 1/2 · False wakes 1/1 · p50 520 ms · p95 520 ms")
    }

    @MainActor @Test func standbyCannotBypassLocalOnlySpeechOrConsent() {
        let name = UUID().uuidString
        let defaults = UserDefaults(suiteName:name)!
        defer { defaults.removePersistentDomain(forName:name) }
        let state = AppState(store:defaults)
        #expect(!state.wakeToLive)
        state.onboarded = true
        state.speechModel = ""
        state.liveProvider = "gemini-live:gemini-live-1"
        state.consent = Disclosure.Consent(accepted:[])
        #expect(!state.permitsWakeLive)
        state.consent = Disclosure.Consent(accepted:Set(state.recipients(includeLive:true)))
        state.speechModel = "parakeet:v3"
        #expect(!state.permitsWakeLive)
        state.startConversation()
        #expect(!state.live)
        #expect(state.conversation == nil)
    }
}
