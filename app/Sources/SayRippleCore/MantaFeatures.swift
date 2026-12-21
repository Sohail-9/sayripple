// SPDX-License-Identifier: MIT
import Foundation
import Accelerate

/// Scale-independent spectral envelope, aligned to the active speech interval.
public enum MantaFeatures {
    static let size = 512
    static let window = (0..<size).map { Float(0.5 - 0.5*cos(2 * Double.pi * Double($0)/512)) }

    public static func extract(_ pcm: Data) -> [Float]? {
        guard pcm.count >= 9600, pcm.count <= 144000, pcm.count.isMultiple(of: 2),
              let plan = vDSP_DFT_zop_CreateSetup(nil, 512, .FORWARD) else { return nil }
        defer { vDSP_DFT_DestroySetup(plan) }
        let samples = pcm.withUnsafeBytes { $0.bindMemory(to: Int16.self).map { Float($0)/32768 } }
        let power = stride(from: 0, through: samples.count-size, by: 240).map { i in
            samples[i..<i+size].reduce(Float.zero) { $0 + $1*$1 }
        }
        guard let peak = power.max(), peak > 0.001,
              let first = power.firstIndex(where: { $0 > peak*0.012 }),
              let last = power.lastIndex(where: { $0 > peak*0.012 }),
              last-first >= 15 else { return nil }
        let zero = [Float](repeating: 0, count: size)
        var x = zero, re = zero, im = zero
        let edges = [2,5,8,12,17,23,30,39,50,64,81,102,128,160,200]
        var features = [Float]()
        for t in 0..<20 {
            let center = first + (last-first)*t/19
            var bands = [Float](repeating: 0, count: edges.count-1)
            for frame in max(0,center-1)...min(power.count-1,center+1) {
                for j in 0..<size { x[j] = samples[frame*240+j]*window[j] }
                vDSP_DFT_Execute(plan,x,zero,&re,&im)
                for b in bands.indices {
                    for j in edges[b]..<edges[b+1] { bands[b] += re[j]*re[j]+im[j]*im[j] }
                }
            }
            features += bands.map { log1p($0/peak*100)/3 - 1 }
        }
        return features
    }
}
