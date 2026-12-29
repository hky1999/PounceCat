import AppKit

final class CatView: NSView {
    override var isFlipped: Bool { true }
    var action = Press()
    var touch = Touch()
    var trail = Trail()
    var coat = Coat.tabby
    override func draw(_ dirtyRect: NSRect) {
        guard let c = NSGraphicsContext.current?.cgContext else { return }
        c.clear(bounds)
        c.scaleBy(x:bounds.width/100,y:bounds.height/100)
        let pet = Tabby(g:c,coat:coat)
        if action.leap.active {
            let base = action.leap.time < 0.36 ? action.facing:trail.heading
            let delta = action.angle-base
            let turn = atan2(sin(delta),cos(delta))
            let h = base+turn*action.leap.extend
            pet.draw(h,running:false,phase:0,age:0,bounce:0,dash:0,leap:action.leap)
        } else if touch.lying || touch.asleep {
            pet.rest(sleep:touch.asleep,phase:touch.asleep ? ProcessInfo.processInfo.systemUptime*2 : touch.phase,
                     lean:touch.lean,entry:touch.entry)
        } else if touch.inside {
            pet.draw(trail.heading,running:false,phase:0,age:touch.held,bounce:0,dash:0,
                     gaze:trail.heading+touch.lean*0.2)
        } else {
            pet.draw(trail.heading,running:trail.moving,phase:trail.phase,age:trail.age,
                     bounce:trail.bounce,dash:trail.dash,gaze:trail.gaze,tailAngle:trail.tailAngle)
        }
    }
}

final class TipView: NSView {
    override func draw(_ dirtyRect: NSRect) {
        NSColor.white.withAlphaComponent(0.9).setFill()
        NSBezierPath(ovalIn:bounds.insetBy(dx:1,dy:1)).fill()
        NSColor.black.setFill()
        NSBezierPath(ovalIn:bounds.insetBy(dx:2,dy:2)).fill()
    }
}

enum Option: String, CaseIterable {
    case coat, size, speed, distance, tip
    var menu: (String, [String]) {
        switch self {
        case .coat: return ("伙伴",["线描虎斑","三花","橘猫","银灰","小 Pie · 杰克罗素"])
        case .tip: return ("指针",["箭头加黑点","系统原样"])
        case .size: return ("大小",["迷你","标准","大号"])
        case .speed: return ("追赶速度",["慢悠悠","轻快","飞奔"])
        case .distance: return ("跟随距离",["贴近","适中","远一点"])
        }
    }
    var index: Int {
        let n = UserDefaults.standard.object(forKey:self == .coat ? "style" : rawValue) as? Int
        return n.map { min(menu.1.count-1,max(0,$0)) } ?? (self == .coat || self == .tip ? 0 : 1)
    }
}

final class CatApp: NSObject, NSApplicationDelegate {
    let panel = NSPanel(contentRect:.zero, styleMask:[.borderless,.nonactivatingPanel],
                        backing:.buffered,defer:false)
    let cat = CatView()
    let effect = NSPanel(contentRect:.zero,styleMask:[.borderless,.nonactivatingPanel],backing:.buffered,defer:false)
    let play = PlayView()
    let dot = NSPanel(contentRect:NSRect(x:0,y:0,width:10,height:10),
                      styleMask:[.borderless,.nonactivatingPanel],backing:.buffered,defer:false)
    var showDot = true
    let item = NSStatusBar.system.statusItem(withLength:NSStatusItem.squareLength)
    var timer: Timer?
    var fps = 0
    var lastFrame = 0.0
    var lastDraw = 0.0
    var paused = false
    var size: CGFloat = 60
    var speed: CGFloat = 7
    var distance: CGFloat = 0.96
    var screens = [CGRect]()

    func applicationDidFinishLaunching(_ notification: Notification) {
        for panel in [self.panel,dot,effect] {
            panel.backgroundColor = .clear
            panel.isOpaque = false
            panel.hasShadow = false
            panel.hidesOnDeactivate = false
            panel.ignoresMouseEvents = true
            panel.animationBehavior = .none
            panel.level = NSWindow.Level(rawValue:NSWindow.Level.statusBar.rawValue - 1)
            panel.collectionBehavior = [.canJoinAllSpaces,.fullScreenAuxiliary,.ignoresCycle,.stationary]
            panel.isExcludedFromWindowsMenu = true
        }
        effect.contentView = play
        effect.level = .statusBar
        dot.contentView = TipView()
        dot.level = .statusBar
        panel.contentView = cat
        item.button?.image = NSImage(systemSymbolName:"pawprint.fill",accessibilityDescription:"追光猫")
        item.button?.toolTip = "追光猫 · PounceCat"
        updateScreens()
        configure()
    }
    func updateScreens() {
        screens = NSScreen.screens.map(\.frame)
        cat.touch = Touch()
        cat.trail = Trail()
    }
    func applicationDidChangeScreenParameters(_ notification: Notification) { updateScreens() }
    func configure() {
        cat.coat = Coat(rawValue:Option.coat.index) ?? .tabby
        showDot = Option.tip.index == 0
        if !showDot || paused { dot.orderOut(nil) }
        size = [42,60,88][Option.size.index]
        speed = [4.2,7.5,12][Option.speed.index]
        distance = [0.49,0.57,0.85][Option.distance.index]
        effect.orderOut(nil)
        play.press = Press()
        play.coat = cat.coat
        effect.setContentSize(NSSize(width:size*2.4,height:size*2.4))
        panel.setContentSize(NSSize(width:size,height:size))
        cat.touch = Touch()
        cat.trail = Trail()
        if !paused {
            tick()
            panel.orderFrontRegardless()
            if showDot { dot.orderFrontRegardless() }
        }
        let menu = NSMenu()
        menu.addItem(withTitle:"追光猫   PounceCat",action:nil,keyEquivalent:"")
        menu.addItem(.separator())
        menu.addItem(withTitle:paused ? "继续追逐" : "暂停并隐藏",action:#selector(toggle),keyEquivalent:"").target = self
        for option in Option.allCases {
            let (title,choices) = option.menu
            let submenu = NSMenu(title:title)
            for (i,name) in choices.enumerated() {
                let entry = submenu.addItem(withTitle:name,action:#selector(selectOption(_:)),keyEquivalent:"")
                entry.representedObject = option.rawValue
                entry.tag = i
                entry.state = i == option.index ? .on : .off
                entry.target = self
            }
            menu.addItem(withTitle:title,action:nil,keyEquivalent:"").submenu = submenu
        }
        menu.addItem(.separator())
        menu.addItem(withTitle:"退出追光猫",action:#selector(NSApplication.terminate(_:)),keyEquivalent:"q")
        item.menu = menu
    }
    @objc func selectOption(_ sender: NSMenuItem) {
        guard let key = sender.representedObject as? String else { return }
        UserDefaults.standard.set(sender.tag, forKey:key == "coat" ? "style" : key)
        configure()
    }
    @objc func toggle() {
        paused.toggle()
        if paused {
            timer?.invalidate()
            fps = 0
            panel.orderOut(nil)
        }
        configure()
    }
    func setRate(_ rate:Int) {
        guard rate != fps else { return }
        fps = rate
        timer?.invalidate()
        let next = Timer(timeInterval:1/Double(rate),repeats:true) { [weak self] _ in self?.tick() }
        next.tolerance = 0.1/Double(rate)
        RunLoop.main.add(next,forMode:.common)
        timer = next
    }
    func tick() {
        let now = ProcessInfo.processInfo.systemUptime
        let dt = min(0.05,now-lastFrame)
        lastFrame = now
        let mouse = NSEvent.mouseLocation
        guard let screen = screens.first(where: { $0.contains(mouse) }) ?? screens.first(where: { $0.insetBy(dx:-1,dy:-1).contains(mouse) }) ?? screens.first else {
            setRate(10)
            return
        }
        if showDot {
            let mark = CGPoint(x:(mouse.x-5).rounded(),y:(mouse.y-5).rounded())
            if mark != dot.frame.origin { dot.setFrameOrigin(mark) }
        }
        let current = cat.trail.center
        if !screen.contains(current) { cat.touch = Touch() }
        let wasInside = cat.touch.inside
        cat.touch.update(mouse:mouse,center:current,size:size,now:now,dt:dt)
        if !cat.touch.inside {
            cat.trail.step(mouse:mouse,screen:screen,now:now,dt:dt,size:size,distance:distance,speed:speed)
        }
        let rest = cat.trail.center
        let wasActive = cat.action.leap.active
        play.press.step(NSEvent.pressedMouseButtons & 3,mouse:mouse,now:now,
                        center:rest,heading:cat.trail.heading,size:size)
        cat.action = play.press
        let action = cat.action
        let center = action.leap.active ? action.leap.position(start:action.start,rest:rest,
                            target:action.point,size:size,angle:action.angle) : rest
        let origin = CGPoint(x:(center.x-size/2).rounded(),y:(center.y-size/2).rounded())
        if origin != panel.frame.origin { panel.setFrameOrigin(origin) }

        // Observe only the two mouse buttons. No event tap or click interception.
        if play.press.toss < 1 {
            let p = play.press.point
            play.pet = CGPoint(x:(center.x-p.x)*100/size,y:(p.y-center.y)*100/size)
            effect.setFrameOrigin(CGPoint(x:p.x-1.2*size,y:p.y-1.2*size))
            if !effect.isVisible { effect.orderFrontRegardless() }
            play.needsDisplay = true
        } else if effect.isVisible { effect.orderOut(nil) }

        let running = cat.trail.moving || cat.trail.turning
        if wasActive || action.leap.active || wasInside || cat.touch.inside || running || cat.trail.age <= dt || now-lastDraw >= 0.09 {
            cat.needsDisplay = true
            lastDraw = now
        }
        setRate(play.press.active || running || cat.trail.age < 0.3 ? 60:40)
    }
}

let app = NSApplication.shared
let delegate = CatApp()
app.setActivationPolicy(.accessory)
app.delegate = delegate
app.run()
