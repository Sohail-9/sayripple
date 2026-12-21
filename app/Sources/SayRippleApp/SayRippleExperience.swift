// SPDX-License-Identifier: MIT
import AppKit
import SwiftUI
import SayRippleClient

private let lagoon = Color(red:0.26, green:0.95, blue:0.84)
private let polar = Color(red:0.45, green:0.65, blue:1)
private let midnight = Color(red:0.035, green:0.065, blue:0.13)

struct SayRippleMark: View {
    var size: CGFloat = 32
    var body: some View {
        MantaMark().frame(width:size,height:size)
            .shadow(color:polar.opacity(0.3),radius:size*0.1)
    }
}

struct VoiceStrip: View {
    var level: Double
    var live: Bool
    var scope: String
    var caption = "Live voice"
    @Environment(\.accessibilityReduceMotion) var reduce
    var body: some View {
        HStack(spacing:12) {
            MantaMark(lift:reduce ? 0 : level*1.45).frame(width:25,height:25)
            VStack(alignment:.leading,spacing:1) {
                Text(live ? caption : "Listening").font(.system(size:12,weight:.semibold))
                Text(scope).font(.system(size:10)).foregroundStyle(.white.opacity(0.75)).lineLimit(1)
            }.frame(width:102,alignment:.leading)
            Canvas { c,s in
                for i in 0..<15 {
                    let u = Double(i)/14
                    let k = sin(u * .pi) * (0.7 + 0.3*cos(Double(i)*2.3 + level*5))
                    let h = 3 + (reduce ? 11 : min(1,sqrt(max(0,level))*1.7)*22 + 2)*k
                    c.fill(Path(roundedRect:CGRect(x:Double(i)*4.5,y:(s.height-h)/2,width:2.8,height:h),cornerRadius:1.4),with:.color(i<9 ? lagoon : polar))
                }
            }.frame(width:66,height:28)
            Text("esc ×2").font(.system(size:10,weight:.medium,design:.monospaced)).padding(5).background(.white.opacity(0.1),in:Capsule())
        }.foregroundStyle(.white).padding(.horizontal,16).frame(height:54)
        .background(midnight.opacity(0.97),in:Capsule())
        .overlay(Capsule().stroke(LinearGradient(colors:[lagoon.opacity(0.7),polar.opacity(0.35)],startPoint:.topLeading,endPoint:.bottomTrailing)))
        .shadow(color:.black.opacity(0.24),radius:8,y:4)
    }
}

final class SayRippleMeter: ObservableObject {
    @Published var level = 0.0
    @Published var live = false
    @Published var scope = ""
    @Published var caption = "Live voice"
}
private struct MeterHost: View {
    @ObservedObject var meter: SayRippleMeter
    var body: some View { VoiceStrip(level:meter.level, live:meter.live, scope:meter.scope,caption:meter.caption).frame(width:348,height:90) }
}
final class VoiceHUD {
    let meter = SayRippleMeter()
    private var panel: NSPanel?
    func sync(active: Bool, live: Bool, scope: String, woke: Bool = false) {
        guard active else { panel?.orderOut(nil); meter.level = 0; return }
        meter.live = live
        meter.caption = live ? "Live voice" : "Listening"
        meter.scope = woke ? "Hey Manta" : (live ? scope : "Push to talk")
        guard let screen = NSScreen.main else { return }
        if panel == nil {
            let p = NSPanel(contentRect:NSRect(x:0,y:0,width:348,height:90),styleMask:[.borderless,.nonactivatingPanel],backing:.buffered,defer:false)
            p.isOpaque = false
            p.backgroundColor = .clear
            p.hasShadow = false
            p.ignoresMouseEvents = true
            p.hidesOnDeactivate = false
            p.collectionBehavior = [.canJoinAllSpaces,.fullScreenAuxiliary,.ignoresCycle]
            p.level = .statusBar
            p.contentView = NSHostingView(rootView:MeterHost(meter:meter))
            panel = p
        }
        panel?.setFrameOrigin(NSPoint(x:screen.visibleFrame.midX-174,y:screen.visibleFrame.minY+4))
        panel?.orderFrontRegardless()
        if let p = panel { OwnWindows.set(p.windowNumber,ignoresMouseEvents:true) }
    }
}

struct SayRippleWelcome: View {
    var start: () -> Void
    @State private var stage = 0
    init(stage: Int = 0, start: @escaping () -> Void) {
        _stage = State(initialValue:stage)
        self.start = start
    }
    @Environment(\.accessibilityReduceMotion) var reduced
    @Environment(\.onboardingStatic) var still
    private let titles = ["Meet Manta.", "Follow Manta.", "Follow the highlights."]
    private let details = ["Hold your talk shortcut to speak to Manta, or turn on Live for a conversation.","A blue pointer shows the next target. Press Esc twice to stop the action.","Ask Manta to point out a control or mark the next step on screen."]
    var body: some View {
        VStack(spacing:0) {
            HStack(spacing:8) {
                SayRippleMark()
                Text("SayRipple").font(.system(size:23,weight:.semibold)).tracking(-0.8)
                Spacer()
                Text("INTERACTIVE PREVIEW").font(.system(size:10,weight:.medium,design:.monospaced)).tracking(1.4).foregroundStyle(.white.opacity(0.7))
            }.padding(.horizontal,42).padding(.top,34)
            ZStack {
                TimelineView(.animation(minimumInterval:1/30,paused:reduced || still)) { t in
                    let time = reduced || still ? 0 : t.date.timeIntervalSinceReferenceDate
                    Canvas { ctx,s in
                        for i in 0..<46 {
                            var line = Path()
                            let u = Double(i)/45
                            for j in 0...144 {
                                let x = Double(j)/144
                                let y = s.height/2 + (46+u*40)*sin(x*6.3+u*2+time*0.36) + (u-0.5)*90*cos(x*5-time*0.22)
                                let point = CGPoint(x:s.width*x,y:y)
                                if j == 0 { line.move(to:point) } else { line.addLine(to:point) }
                            }
                            ctx.stroke(line,with:.linearGradient(Gradient(colors:[polar.opacity(0.3),lagoon.opacity(0.65),polar.opacity(0.44)]),startPoint:.zero,endPoint:CGPoint(x:s.width,y:s.height)),lineWidth:0.85)
                        }
                    }
                }
                if stage == 0 {
                    TimelineView(.animation(minimumInterval:1/24,paused:reduced || still)) { t in
                        let wave = reduced || still ? 0.45 : 0.25 + 0.23*sin(t.date.timeIntervalSinceReferenceDate*4)
                        VoiceStrip(level:wave,live:true,scope:"Preview only")
                    }
                } else {
                    HStack(spacing:60) {
                        Label("Draft",systemImage:"doc.text").foregroundStyle(midnight)
                        Text("Save").padding(.horizontal,24).padding(.vertical,9).background(Color.indigo,in:Capsule())
                            .overlay { if stage==2 { Capsule().stroke(Color.teal,lineWidth:3).padding(-6) } }
                            .overlay(alignment:.bottomTrailing) {
                                if stage==1 {
                                    TimelineView(.animation(minimumInterval:1/30,paused:reduced || still)) { t in
                                        let now = t.date.timeIntervalSinceReferenceDate
                                        let f = reduced || still ? 1 : min(1,now.truncatingRemainder(dividingBy:3)/1.6)
                                        let progress = f*f*(3-2*f)
                                        BuddyView(state:.working,time:reduced || still ? 0 : now)
                                            .offset(x: -165 + progress*164,y: 49 - 42*progress - 35*sin(.pi*progress))
                                    }.frame(width:28,height:28)
                                }
                                else { Text("1").font(.headline).frame(width:26,height:26).background(midnight,in:Circle()).offset(x:13,y:14) }
                            }
                    }.font(.system(size:15,weight:.semibold)).padding(30).background(.white,in:RoundedRectangle(cornerRadius:20))
                }
            }.frame(height:264).accessibilityHidden(true)
            HStack(spacing:10) {
                ForEach(0..<3,id:\.self) { i in
                    Button { withAnimation(reduced ? nil : .easeInOut(duration:0.24)) { stage = i } } label: {
                        Text(["Voice","Pointer","Highlights"][i]).font(.system(size:13,weight:.medium)).padding(.horizontal,17).padding(.vertical,8)
                            .foregroundStyle(stage == i ? midnight : .white)
                            .background(stage == i ? lagoon : Color.white.opacity(0.1),in:Capsule())
                    }.buttonStyle(.plain)
                }
            }
            Text(titles[stage]).font(.system(size:38,weight:.semibold)).tracking(-1.3).padding(.top,26)
            Text(details[stage]).font(.system(size:16)).lineSpacing(4).foregroundStyle(.white.opacity(0.78)).multilineTextAlignment(.center).frame(width:475,height:60)
            Spacer()
            Button(action:start) {
                HStack { Text("Set up SayRipple"); Image(systemName:"arrow.right") }.font(.system(size:15,weight:.semibold)).padding(.horizontal,32).frame(height:46).background(.white,in:Capsule()).foregroundStyle(midnight)
            }.buttonStyle(.plain).keyboardShortcut(.defaultAction)
            Text("This preview uses no microphone or screen data.").font(.system(size:12)).foregroundStyle(.white.opacity(0.68)).padding(.top,14).padding(.bottom,34)
        }.frame(width:720,height:700).foregroundStyle(.white)
        .background(RadialGradient(colors:[Color(red:0.08,green:0.2,blue:0.32),midnight],center:.init(x:0.5,y:0.3),startRadius:0,endRadius:405))
    }
}
