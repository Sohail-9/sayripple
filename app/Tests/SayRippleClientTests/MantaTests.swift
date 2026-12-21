// SPDX-License-Identifier: MIT
import Testing
import SwiftUI
import SayRippleClient

struct MantaTests {
    @Test func fixedPointerTip() {
        let frame = CGRect(x:0,y:0,width:28,height:28)
        for i in -10...10 {
            let path = MantaShape(lift:CGFloat(i)/8).path(in:frame)
            var tip: CGPoint?
            path.forEach { if case .move(let p) = $0 { tip = p } }
            #expect(tip == CGPoint(x:3,y:3))
            #expect(frame.contains(path.boundingRect))
            #expect(path.contains(CGPoint(x:13,y:13)))
        }
    }
}
