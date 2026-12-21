// SPDX-License-Identifier: MIT
import SayRippleClient
import AppKit

/// Standalone, click-through desktop companion. No capture or model session.
@MainActor final class FloatingManta: NSObject, NSApplicationDelegate {
    private var panel: NSPanel?
    private var timer: Timer?
    private var item: NSStatusItem?
    private var center = CGPoint.zero
    private var velocity = CGVector.zero
    private var last = 0.0
    private var heading = 0.0
    private let ray = RayView()
    var visible: Bool { panel != nil }

    func applicationDidFinishLaunching(_ notification: Notification) {
        item = NSStatusBar.system.statusItem(withLength:NSStatusItem.variableLength)
        item?.button?.title = "Manta"
        let menu = NSMenu()
        let toggle = menu.addItem(withTitle:"Show / Hide Manta",action:#selector(switchMode),keyEquivalent:"")
        toggle.target = self
        menu.addItem(withTitle:"Quit Manta",action:#selector(NSApplication.terminate(_:)),keyEquivalent:"q")
        item?.menu = menu
        switchMode()
    }

    @objc func switchMode() {
        if let panel {
            timer?.invalidate()
            timer = nil
            panel.orderOut(nil)
            self.panel = nil
            return
        }
        let window = NSPanel(contentRect:NSRect(x:0,y:0,width:144,height:144),
                             styleMask:[.borderless,.nonactivatingPanel],backing:.buffered,defer:false)
        window.level = .floating
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = false
        window.ignoresMouseEvents = true
        window.collectionBehavior = [.canJoinAllSpaces,.fullScreenAuxiliary,.ignoresCycle]
        window.contentView = ray
        panel = window
        center = NSEvent.mouseLocation
        velocity = .zero
        last = ProcessInfo.processInfo.systemUptime
        tick()
        window.orderFrontRegardless()
        let t = Timer(timeInterval:1/60.0,target:self,selector:#selector(tick),userInfo:nil,repeats:true)
        timer = t
        RunLoop.main.add(t,forMode:.common)
    }

    @objc private func tick() {
        let now = ProcessInfo.processInfo.systemUptime
        let dt = min(0.05,now-last)
        last = now
        let mouse = NSEvent.mouseLocation
        guard let screen = NSScreen.screens.first(where: { $0.frame.contains(mouse) }) else { return }
        let r = screen.visibleFrame
        let reduced = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        let x = mouse.x + (mouse.x > r.maxX-145 ? -86 : 86)
        let y = mouse.y + (mouse.y < r.minY+115 ? 65 : -65)
        let target = CGPoint(x:min(r.maxX-54,max(r.minX+54,x)), y:min(r.maxY-54,max(r.minY+54,y)))
        if reduced || hypot(center.x-target.x,center.y-target.y)>1100 {
            center = target
            velocity = .zero
        } else {
            // Damped pursuit keeps momentum through turns without snapping to the pointer.
            velocity.dx += ((target.x-center.x)*41-velocity.dx*11)*dt
            velocity.dy += ((target.y-center.y)*41-velocity.dy*11)*dt
            center.x += velocity.dx*dt
            center.y += velocity.dy*dt
        }
        let speed = hypot(velocity.dx,velocity.dy)
        let desired = speed > 65 ? atan2(-velocity.dx,velocity.dy) : 0.66
        heading += atan2(sin(desired-heading),cos(desired-heading))*min(1,dt*4)
        ray.heading = reduced ? 0.66 : heading
        ray.phase = reduced ? 0 : ray.phase+dt*(2.45+min(2,speed/260))
        ray.needsDisplay = true
        panel?.setFrameOrigin(CGPoint(x:center.x-72,y:center.y-72+(reduced ? 0 : 5*sin(now*1.65))))
    }
}
