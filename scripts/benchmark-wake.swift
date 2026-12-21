// SPDX-License-Identifier: MIT
// swiftc -O app/Sources/SayRippleCore/MantaConversation.swift scripts/benchmark-wake.swift -o build/benchmark-wake
// Pass a directory of mono 24 kHz WAV files named Voice-rate-phrase.wav.
// This measures segmentation, before macOS Speech checks the phrase.
import AVFoundation
import Foundation

@main enum Benchmark {
    static func main() throws {
        let folder = URL(fileURLWithPath:CommandLine.arguments[1])
        var timings = [Double](), delays = [Double]()
        var positives = 0, hits = 0, negatives = 0, passes = 0
        for url in try FileManager.default.contentsOfDirectory(at:folder,includingPropertiesForKeys:nil).sorted(by: { $0.path < $1.path }) {
            let parts = url.deletingPathExtension().lastPathComponent.split(separator:"-",maxSplits:2)
            guard url.pathExtension == "wav", parts.count == 3 else { continue }
            let f = try AVAudioFile(forReading:url,commonFormat:.pcmFormatInt16,interleaved:false)
            precondition(f.length > 0 && f.processingFormat.channelCount == 1 && f.processingFormat.sampleRate == 24000)
            let b = AVAudioPCMBuffer(pcmFormat:f.processingFormat,frameCapacity:AVAudioFrameCount(f.length))!
            try f.read(into:b)
            let values = UnsafeBufferPointer(start:b.int16ChannelData![0],count:Int(b.frameLength))
            let last = values.lastIndex(where:{ abs(Int($0)) > 250 }) ?? 0
            var data = Data(bytes:values.baseAddress!,count:values.count*2)
            data.append(Data(count:24000))
            var detector = MantaPhraseDetector()
            var found = false
            for end in stride(from:1920,through:data.count,by:1920) {
                let frame = data.subdata(in:end-1920..<end)
                let start = DispatchTime.now().uptimeNanoseconds
                let hit = detector.push(frame) != nil
                timings.append(Double(DispatchTime.now().uptimeNanoseconds-start)/1000)
                if hit && !found && parts[2] == "Hey Manta" {
                    delays.append(Double(end/2-last)/24)
                }
                found = found || hit
            }
            if parts[2] == "Hey Manta" { positives += 1; if found { hits += 1 } }
            else { negatives += 1; if found { passes += 1 } }
        }
        precondition(positives > 0 && negatives > 0 && !delays.isEmpty)
        func percentile(_ a:[Double], _ p:Double) -> Double { a.sorted()[Int(ceil(Double(a.count)*p))-1] }
        print("Wake clips forwarded: \(hits)/\(positives). Other clips forwarded for speech verification: \(passes)/\(negatives).")
        for p in [0.50,0.95] {
            print(String(format:"p%.0f  Endpoint %.1f ms  CPU wall time %.2f µs/frame",p*100,percentile(delays,p),percentile(timings,p)))
        }
    }
}
