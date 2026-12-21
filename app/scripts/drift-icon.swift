// SPDX-License-Identifier: MIT
import AppKit
let dir = URL(fileURLWithPath:CommandLine.arguments[1])
func rgb(_ r:CGFloat,_ g:CGFloat,_ b:CGFloat) -> NSColor { NSColor(srgbRed:r,green:g,blue:b,alpha:1) }
for n in [16,32,128,256,512] {
    for factor in 1...2 {
        let px = n*factor
        let rep = NSBitmapImageRep(bitmapDataPlanes:nil,pixelsWide:px,pixelsHigh:px,bitsPerSample:8,samplesPerPixel:4,hasAlpha:true,isPlanar:false,colorSpaceName:.deviceRGB,bytesPerRow:0,bitsPerPixel:0)!
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep:rep)!
        NSGraphicsContext.current!.cgContext.scaleBy(x:CGFloat(px)/1024,y:CGFloat(px)/1024)
        let plate = NSBezierPath(roundedRect:.init(x:100,y:100,width:824,height:824),xRadius:188,yRadius:188)
        NSGradient(colors:[rgb(0.02,0.05,0.13),rgb(0.08,0.16,0.32),rgb(0.07,0.26,0.32)])!.draw(in:plate,angle:65)
        NSColor.white.withAlphaComponent(0.16).setStroke()
        plate.lineWidth = 5
        plate.stroke()
        for i in 0...2 {
            let x = CGFloat(322+190*i)
            let h:CGFloat = [134,250,164][i]
            let shape = NSBezierPath()
            shape.move(to:.init(x:x-58,y:512-h))
            shape.line(to:.init(x:x+58,y:512+h))
            shape.lineWidth = 109
            shape.lineCapStyle = .round
            let ctx = NSGraphicsContext.current!.cgContext
            ctx.saveGState()
            ctx.addPath(shape.cgPath)
            ctx.setLineCap(.round)
            ctx.setLineWidth(109)
            ctx.replacePathWithStrokedPath()
            ctx.clip()
            NSGradient(colors:[rgb(0.33,0.53,1),rgb(0.3,0.85,0.96),rgb(0.42,1,0.8)])!.draw(in:NSRect(x:0,y:175,width:1024,height:674),angle:90)
            ctx.restoreGState()
        }
        NSGraphicsContext.restoreGraphicsState()
        let file = "icon_\(n)x\(n)" + (factor==2 ? "@2x" : "") + ".png"
        try rep.representation(using:.png,properties:[:])!.write(to:dir.appendingPathComponent(file))
    }
}
