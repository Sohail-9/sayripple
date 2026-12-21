// SPDX-License-Identifier: MIT
import Foundation

/// Local wake front end. A 40 ms, 24 kHz PCM16 stream is segmented before
/// invoking the offline keyword recognizer. Never emit a slice of long speech.
public struct MantaPhraseDetector {
    private var floor = 0.002
    private var lead = [Data]()
    private var utterance = Data()
    private var speech = 0, quiet = 0, frames = 0
    public init() {}
    public static func matches(_ text: String) -> Bool {
        let words = text.lowercased().split(whereSeparator: { $0.isWhitespace || $0.isPunctuation })
        return words == ["hey", "manta"] || words == ["हे", "मांटा"] || words == ["हे", "मैंटा"]
    }
    public mutating func push(_ chunk: Data) -> Data? {
        guard chunk.count == 1920 else { return nil }
        var power = 0.0
        chunk.withUnsafeBytes { bytes in
            for sample in bytes.bindMemory(to: Int16.self) {
                let v = Double(Int16(littleEndian:sample))/32768
                power += v*v
            }
        }
        let rms = sqrt(power / 960)
        let active = rms > max(0.006, floor * 3)
        if frames == 0 {
            if !active {
                floor = 0.95 * floor + 0.05 * rms
                lead.append(chunk)
                if lead.count > 4 { lead.removeFirst() }
                return nil
            }
            for d in lead { utterance.append(d) }
            lead.removeAll(keepingCapacity:true)
        }
        frames = min(65,frames+1)
        if frames <= 64 { utterance.append(chunk) }
        if active { speech += 1; quiet = 0 } else { quiet += 1 }
        guard quiet >= 8 else { return nil }
        defer { frames = 0; speech = 0; quiet = 0; utterance = Data() }
        return frames <= 64 && speech >= 5 ? utterance : nil
    }
}

/// Timeouts use a monotonic clock. Audio, transcripts and actual playback
/// extend the turn. A stalled connection never leaves the microphone open.
public struct MantaConversation {
    public enum Decision { case keep, standby, disconnect }
    public let started: Double
    public let seconds: Double
    public private(set) var ready = false
    private var last: Double
    public init(now: Double, seconds: Int) {
        started = now; last = now
        self.seconds = [10,15,30,60].contains(seconds) ? Double(seconds) : 15
    }
    public mutating func connected(_ now: Double) { ready = true; last = now }
    public mutating func activity(_ now: Double) { if ready { last = now } }
    public func decision(_ now: Double, busy: Bool) -> Decision {
        if now - started >= 300 || (!ready && now - started >= 25) { return .disconnect }
        if ready && !busy && now - last >= seconds { return .standby }
        return .keep
    }
}

/// Per-run aggregate measurements only. No transcripts or recordings.
public struct MantaTrial {
    public private(set) var positives = 0, negatives = 0, hits = 0, falseWakes = 0
    private var delays = [Int]()
    public init() {}
    public mutating func record(expected: Bool, matched: Bool, milliseconds: Int) {
        if expected {
            positives += 1
            if matched { hits += 1; delays.append(milliseconds) }
        } else {
            negatives += 1
            if matched { falseWakes += 1 }
        }
    }
    public var summary: String {
        var result = "Detected \(hits)/\(positives) · False wakes \(falseWakes)/\(negatives)"
        if !delays.isEmpty {
            let sorted = delays.sorted()
            let p95 = Int(ceil(Double(sorted.count) * 0.95)) - 1
            result += " · p50 \(sorted[(sorted.count-1)/2]) ms · p95 \(sorted[p95]) ms"
        }
        return result
    }
}
