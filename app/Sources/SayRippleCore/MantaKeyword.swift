// SPDX-License-Identifier: MIT
import Foundation

/// A dedicated acoustic prefilter for isolated "Hey Manta". Apple still
/// verifies the exact phrase before the app can start a shared session.
public enum MantaKeyword {
    static let weights: [Float] = {
        guard let data = Data(base64Encoded: MantaWeights.encoded, options: .ignoreUnknownCharacters),
              data.count == 6769 * 4 else { return [] }
        return data.withUnsafeBytes { bytes in
            (0..<6769).map { Float(bitPattern: UInt32(littleEndian: bytes.loadUnaligned(fromByteOffset: $0*4, as: UInt32.self))) }
        }
    }()

    public static func score(_ clip: Data) -> Float {
        guard weights.count == 6769, let input = MantaFeatures.extract(clip) else { return 0 }
        var logit = weights[6768]
        for j in 0..<24 {
            var activation = weights[6720+j]
            for i in input.indices { activation += input[i]*weights[i*24+j] }
            logit += tanh(activation)*weights[6744+j]
        }
        return 1/(1+exp(-logit))
    }

    public static func accepts(_ clip: Data) -> Bool { score(clip) >= 0.5 }
}
