// SPDX-License-Identifier: MIT
import Foundation
import AVFoundation

/// A bounded local probe. No file output, networking or screen access.
@main enum Probe {
    static func main() throws {
        guard AVCaptureDevice.authorizationStatus(for: .audio) == .authorized else {
            print("Microphone permission required")
            AVCaptureDevice.requestAccess(for: .audio) { _ in exit(1) }
            RunLoop.main.run(until:Date().addingTimeInterval(60))
            return
        }
        let engine = AVAudioEngine()
        let input = engine.inputNode
        let format = input.outputFormat(forBus: 0)
        let rate = format.sampleRate
        let clock = { ProcessInfo.processInfo.systemUptime }
        var detector = MantaPhraseDetector()
        var pending = Data()
        var frames = 0, active = 0, matches = 0, clips = 0
        var peak: Float = 0
        var next = 0.0
        let synth = AVSpeechSynthesizer()
        print("Input Hz",rate)
        input.installTap(onBus:0,bufferSize:1024,format:format) { buf,_ in
            guard let ptr = buf.floatChannelData?[0] else { return }
            var samples = [Int16]()
            while Int(next) < Int(buf.frameLength) {
                samples.append(Int16(clamping:Int(ptr[Int(next)]*32767)))
                next += rate/24000
            }
            next -= Double(buf.frameLength)
            let block = samples.withUnsafeBytes { Data($0) }
            DispatchQueue.main.async {
                pending.append(block)
                while pending.count >= 1920 {
                    let frame = Data(pending.prefix(1920))
                    pending.removeFirst(1920)
                    let rms = frame.withUnsafeBytes { raw in
                        sqrt(raw.bindMemory(to:Int16.self).reduce(Float.zero) {
                            $0 + pow(Float($1)/32768,2)
                        }/960)
                    }
                    frames += 1
                    peak = max(peak,rms)
                    if rms > 0.006 { active += 1 }
                    guard let clip = detector.push(frame) else { continue }
                    clips += 1
                    let start = clock()
                    let score = MantaKeyword.score(clip)
                    print("clip",clips,"score",score,"inference ms",(clock()-start)*1000)
                    if score >= 0.5 { matches += 1 }
                }
            }
        }
        try engine.start()
        RunLoop.main.run(until: Date().addingTimeInterval(24))
        engine.stop()
        input.removeTap(onBus:0)
        print("frames",frames,"above floor",active,"peak RMS",peak,"clips",clips,"matches",matches)
        for phrase in ["Hello, how can I help?", "It is ready.", "You are welcome."] {
            let u = AVSpeechUtterance(string:phrase)
            u.voice = AVSpeechSynthesisVoice(language:"en-US")
            let start = clock()
            var done = false, first = false
            synth.write(u) { buf in
                guard let b = buf as? AVAudioPCMBuffer else { return }
                let end = b.frameLength == 0
                let elapsed = (clock()-start)*1000
                DispatchQueue.main.async {
                    if end { done = true }
                    else if !first { first = true; print("TTS first buffer ms", elapsed) }
                }
            }
            while !done && clock()-start < 5 { RunLoop.main.run(until: Date().addingTimeInterval(0.02)) }
            if !done { print("TTS timeout"); break }
        }
    }
}
