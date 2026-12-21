// SPDX-License-Identifier: MIT
import Foundation
@main enum Export {
    static func main() {
        while let line = readLine(), let data = Data(base64Encoded:line) {
            if let f = MantaFeatures.extract(data) {
                print(f.withUnsafeBytes { Data($0).base64EncodedString() })
            } else { print("-") }
            fflush(stdout)
        }
    }
}
