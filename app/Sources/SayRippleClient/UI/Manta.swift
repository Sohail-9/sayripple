// SPDX-License-Identifier: MIT
import SwiftUI

/// Upper-left tip stays at the computer-use hotspot throughout the wing cycle.
public struct MantaShape: Shape {
    public var lift: CGFloat
    public init(lift: CGFloat = 0) { self.lift = lift }
    public var animatableData: CGFloat {
        get { lift }
        set { lift = newValue }
    }
    public func path(in rect: CGRect) -> Path {
        func p(_ x: CGFloat,_ y: CGFloat) -> CGPoint {
            CGPoint(x:rect.minX+x*rect.width/28,y:rect.minY+y*rect.height/28)
        }
        var s = Path()
        s.move(to:p(3,3))
        s.addCurve(to:p(14,6.4),control1:p(4.1,3.05),control2:p(8.2,7.8))
        s.addCurve(to:p(26,7.9-lift),control1:p(19,5.2-lift),control2:p(24.4,5.15-lift))
        s.addCurve(to:p(18.7,15.7),control1:p(22.2,7.9-lift),control2:p(18.6,12.5))
        s.addCurve(to:p(24.7,26),control1:p(18.6,19.3),control2:p(20.8,23.4))
        s.addCurve(to:p(14.3,19.6),control1:p(21.1,24.5),control2:p(17.6,20))
        s.addCurve(to:p(3.5-lift,24.2),control1:p(9.5,18.8),control2:p(5.1-lift,20.7))
        s.addCurve(to:p(5.2,11),control1:p(1.2-lift,21.5),control2:p(4.1-lift,15))
        s.addCurve(to:p(3,3),control1:p(6.2,7.5),control2:p(3,4.3))
        s.closeSubpath()
        return s
    }
}

public struct MantaMark: View {
    let lift: CGFloat
    public init(lift: CGFloat = 0) { self.lift = lift }
    public var body: some View {
        let shape = MantaShape(lift:lift)
        shape.fill(LinearGradient(colors:[
            Color(red:0,green:1,blue:0.94),Color(red:0,green:0.81,blue:0.99),
            Color(red:0.01,green:0.24,blue:0.78),Color(red:0.12,green:0.03,blue:0.67),
            Color(red:0.39,green:0.16,blue:1)
        ],startPoint:UnitPoint(x:0.17,y:0.23),endPoint:UnitPoint(x:0.83,y:0.79)))
        .overlay {
            GeometryReader { g in
                let w = g.size.width
                let rim = LinearGradient(colors:[.cyan,.white,Color.cyan,.blue,.purple],startPoint:.topLeading,endPoint:.bottomTrailing)
                ZStack {
                    shape.stroke(rim,lineWidth:w*0.105).blur(radius:w*0.043)
                    shape.stroke(rim,lineWidth:max(0.85,w*0.013))
                    shape.fill(RadialGradient(colors:[.white.opacity(0.64),.cyan.opacity(0.36),.clear],center:UnitPoint(x:0.31,y:0.23),startRadius:0,endRadius:w*0.23))
                }.clipShape(shape)
            }
        }
        .accessibilityHidden(true)
    }
}
