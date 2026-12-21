// SPDX-License-Identifier: MIT
import AppKit
import SwiftUI

/// The leading edge rises first. The tips and trailing edge follow out of phase.
public final class RayView: NSView {
    public override init(frame: NSRect) { super.init(frame: frame) }
    public required init?(coder: NSCoder) { super.init(coder: coder) }
    public var pulse = 0.0
    public var phase = 0.0, heading = 0.0
    public override var isOpaque: Bool { false }
    public override func draw(_ dirtyRect: NSRect) {
        guard let c = NSGraphicsContext.current?.cgContext else { return }
        c.clear(bounds)
        RayPainter.draw(c,phase:phase,heading:heading,pulse:pulse)
    }
}

private enum RayPainter {
    static func draw(_ c: CGContext, phase: Double, heading: Double, pulse: Double) {
        c.translateBy(x:72,y:72)
        c.rotate(by:heading)
        let t = phase
        let tail = NSBezierPath()
        tail.move(to:.init(x:0,y:-10))
        tail.curve(to:.init(x:10*sin(t-1.8),y:-49),controlPoint1:.init(x:0,y:-28),
                   controlPoint2:.init(x:10*sin(t-0.6),y:-36))
        tail.lineWidth = 1.8
        tail.lineCapStyle = .round
        NSColor.systemCyan.setStroke()
        tail.stroke()
        let body = NSBezierPath()
        body.move(to:.init(x:0,y:24))
        for side in [1.0,-1.0] {
            func p(_ x:Double,_ y:Double)->CGPoint { CGPoint(x:x*side,y:y) }
            let wave = sin(t-0.85+side*0.13)
            let tip = p(40+6*cos(t-0.8)+pulse*4,7+(11+pulse*4)*wave)
            if side < 0 { body.move(to:p(0,24)) }
            body.curve(to:tip,controlPoint1:p(12,25),controlPoint2:p(23,12+6*sin(t)))
            body.curve(to:p(0,-21),controlPoint1:p(35,-7+10*sin(t-1.35)),controlPoint2:p(15,-8+5*sin(t-1.8)))
        }
        // Join mirrored halves by filling each back to the central spine.
        // Fill implicitly closes each half. Leave the spine unstroked.
        c.saveGState()
        c.setShadow(offset:.init(width:0,height:-3),blur:9,color:NSColor.systemBlue.cgColor)
        NSColor.systemBlue.setFill()
        body.fill()
        c.restoreGState()
        NSGradient(colors:[.init(srgbRed:0.27,green:0.1,blue:0.92,alpha:1),
                           .init(srgbRed:0,green:0.35,blue:0.93,alpha:1),
                           .init(srgbRed:0,green:0.96,blue:0.97,alpha:1)])?.draw(in:body,angle:90)
        NSGradient(colors:[.white.withAlphaComponent(0.76),.clear])?.draw(in:body,relativeCenterPosition:.init(x:0,y:0.66))
        NSColor.white.withAlphaComponent(0.72).setStroke()
        body.lineWidth = 0.85
        body.stroke()
    }
}

/// The nose sits exactly 24 points ahead of the drawing origin. Keep it
/// on the executor's global target through every turn and wing stroke.
struct SwimmingManta: View {
    let phase: Double
    let level: Double

    var body: some View {
        Canvas { context, size in
            context.withCGContext { cg in
                cg.saveGState()
                cg.translateBy(x:0,y:size.height)
                cg.scaleBy(x:1,y:-1)
                NSGraphicsContext.saveGraphicsState()
                NSGraphicsContext.current = NSGraphicsContext(cgContext:cg,flipped:false)
                RayPainter.draw(cg,phase:phase,heading:0,pulse:level)
                NSGraphicsContext.restoreGraphicsState()
                cg.restoreGState()
            }
        }
    }
}
