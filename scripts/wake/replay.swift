// SPDX-License-Identifier: MIT
import AVFoundation
import Foundation

/// Replay held-out voices through the actual chunker and Swift network.
/// --paced also streams three local turns into a fixed-response synthesizer.
@main enum Replay {
    static func main() throws {
        let paced = CommandLine.arguments.contains("--paced")
        let folder = URL(fileURLWithPath:"build/manta")
        let clock = { ProcessInfo.processInfo.systemUptime }
        let synth = AVSpeechSynthesizer()
        var pos = 0, neg = 0, hits = 0, falseHits = 0
        var ms = [Double]()
        for url in try FileManager.default.contentsOfDirectory(at:folder,includingPropertiesForKeys:nil).sorted(by: { $0.path < $1.path }) {
            let parts = url.deletingPathExtension().lastPathComponent.split(separator:"-",maxSplits:2)
            guard parts.count == 3, ["Tessa","Rishi"].contains(parts[0]) else { continue }
            if paced && (parts[0] != "Tessa" || parts[2] != "Hey Manta") { continue }
            let expected = ["Hey Manta","Hey, Manta"].contains(parts[2])
            let f = try AVAudioFile(forReading:url,commonFormat:.pcmFormatInt16,interleaved:false)
            let b = AVAudioPCMBuffer(pcmFormat:f.processingFormat,frameCapacity:AVAudioFrameCount(f.length))!
            try f.read(into:b)
            let values = UnsafeBufferPointer(start:b.int16ChannelData![0],count:Int(b.frameLength))
            let last = values.lastIndex(where:{ abs(Int($0)) > 250 }) ?? 0
            var data = Data(bytes:values.baseAddress!,count:values.count*2)
            data.append(Data(count:24000))
            var detector = MantaPhraseDetector()
            var found = false
            let start = clock()
            for end in stride(from:1920,through:data.count,by:1920) {
                if paced { Thread.sleep(forTimeInterval:max(0,start+Double(end)/48000-clock())) }
                guard let clip = detector.push(data.subdata(in:end-1920..<end)) else { continue }
                let t = clock()
                found = MantaKeyword.accepts(clip)
                ms.append((clock()-t)*1000)
                if found { break }
            }
            if expected { pos += 1; if found { hits += 1 } }
            else { neg += 1; if found { falseHits += 1 } }
            if paced && found {
                let origin = start + Double(last)/24000
                var first = false, done = false
                synth.write(AVSpeechUtterance(string:"Hi, how can I help?")) { buf in
                    guard let b = buf as? AVAudioPCMBuffer else { return }
                    let end = b.frameLength == 0
                    let elapsed = (clock()-origin)*1000
                    DispatchQueue.main.async {
                        if end { done = true }
                        else if !first { first = true; print("Local turn ms",elapsed) }
                    }
                }
                while !done && clock()-origin < 5 { RunLoop.main.run(until:Date().addingTimeInterval(0.02)) }
                precondition(first && done)
            }
        }
        precondition(pos == (paced ? 3 : 12) && neg == (paced ? 0 : 72))
        ms.sort()
        print("Hits",hits,"/",pos,"false",falseHits,"/",neg,"inference count",ms.count,
              "p50 ms",ms[(ms.count-1)/2],"p95 ms",ms[Int(ceil(Double(ms.count)*0.95))-1])
    }
}
