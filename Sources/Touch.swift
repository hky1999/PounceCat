import AppKit

// Pointer-only contact. The panel never takes clicks away from the app below it.
struct Touch {
    private(set) var inside = false
    private(set) var asleep = false
    private(set) var phase: CGFloat = 0
    private(set) var lean: CGFloat = 0
    private var entered: Double = 0
    private(set) var held: Double = 0
    var lying: Bool { inside && held >= 3 }
    var entry: CGFloat { min(1,max(0,(held-3)/0.48)) }
    private var previous: CGPoint?
    private var lastInput: Double = 0

    func waveTime(at now:Double, requested:Double?) -> CGFloat? {
        let elapsed = now-(requested ?? (lastInput+2))
        guard elapsed >= 0, elapsed < 3.0, requested != nil || !inside else { return nil }
        return elapsed
    }

    mutating func update(mouse: CGPoint, center: CGPoint, size: CGFloat, now: Double, dt: CGFloat, playing: Bool = false) {
        defer { previous = mouse }
        guard let previous else { lastInput = now; return }
        let travel = hypot(mouse.x-previous.x,mouse.y-previous.y)
        let dx = (mouse.x-center.x)/size
        let dy = (mouse.y-center.y)/size
        let contact = inside ? max(abs(dx),abs(dy)) < 0.49 :
            (abs(dx) < 0.39 && dy > -0.34 && dy < 0.39)
        if travel > 0 || playing { lastInput = now }
        if !inside && contact { entered = now }
        inside = contact && (inside || travel > 0)
        held = inside ? now-entered:0
        asleep = !inside && now-lastInput >= 7
        if inside {
            lean += (min(1,max(-1,dx*3))-lean)*(1-exp(-dt*14))
            if lying { phase += dt + min(dt,travel/size*0.14) }
        } else {
            phase = 0
            lean = 0
        }
    }
}

extension Tabby {
    func rest(sleep: Bool, phase t: CGFloat, lean: CGFloat, entry: CGFloat = 1) {
        g.saveGState()
        defer { g.restoreGState() }
        g.setLineCap(.round)
        g.setLineJoin(.round)
        let base = fur
        let spot = pie ? fur:accent
        let band = stripe
        let breath = sin(t)
        g.saveGState()
        g.setAlpha(0.17)
        oval(50,82,38,5,ink)
        g.restoreGState()
        func paw(_ x: CGFloat, _ y: CGFloat) {
            oval(x,y,9,6,ink)
            oval(x,y,6.5,3.6,base)
            for dx: CGFloat in [-2,1] { stroke(Path(x+dx,y+1).l(x+dx,y+3).path,1,band) }
        }
        func tail(_ p: CGPath) {
            stroke(p,13,ink)
            stroke(p,8,spot)
            if pie { return }
            g.saveGState()
            g.setLineDash(phase:0,lengths:[3,5])
            g.setLineCap(.butt)
            stroke(p,8,band)
            g.restoreGState()
        }
        if sleep {
            let top = 39+breath*1.7
            let body = Path(12,66).c(14,top,37,top-5,54,top+5)
                .c(78,top+16,80,81,52,82).c(30,83,9,83,12,66).closed
            fill(body,base,2.6)
            if pie || coat == .calico {
                oval(28,top+15,10,10,accent)
            } else {
                for i in 0..<3 {
                    let x = CGFloat(i)*6+27
                    stroke(Path(x,top+5).q(x-4,top+10,x-3,top+14).path,3,band)
                }
            }
            face(63,60+breath,0,0,true,0.12,0)
            paw(71,79)
            tail(Path(16,64).c(9,79,32,84,52+2*breath,79).path)
            for i in 0..<2 {
                let x = 59+CGFloat(i)*12, y = 20-CGFloat(i)*12+2*breath
                let z = Path(x,y).l(x+8,y).l(x,y+8).l(x+8,y+8).path
                stroke(z,5,fur); stroke(z,2.5,ink)
            }
        } else {
            // An eight-second loop: stretch, pedal, reach for the pointer, then snuggle.
            let sec = t.truncatingRemainder(dividingBy:8)
            func pulse(_ center: CGFloat, _ width: CGFloat) -> CGFloat {
                let x = min(1,abs(sec-center)/width)
                return 0.5+0.5*cos(.pi*x)
            }
            let cycle = sec*CGFloat.pi/4
            let stretch = pulse(1.05,0.95)
            let pedal = pulse(3.05,1.15)
            let reach = pulse(5.15,1.05)
            let curl = pulse(7,0.96)
            let wave = sin(cycle*4)
            let kick = pedal*sin(cycle*16)
            let roll = wave*2.2 + kick*2 + lean*1.3
            let settle = min(1,max(0,entry))
            let ease = (1-settle)*(1-settle)
            let hx = 33+lean*2+curl*4+ease*14
            let hy = 60+roll-5*reach-16*ease
            let tilt = -0.44 + lean*0.18 + wave*0.12 - stretch*0.22 + ease*0.42
            let tip = 82 + 6*sin(cycle*3) + 3*kick
            tail(Path(73,67).c(92,81,97,46+roll,tip,38+10*cos(cycle*3)-7*stretch).path)
            func beans(_ x:CGFloat,_ y:CGFloat,_ tilt:CGFloat,from root:CGPoint) {
                let arm = Path(root.x,root.y).q((root.x+x)/2+3,(root.y+y)/2+1,x,y).path
                stroke(arm,13,ink)
                stroke(arm,8.5,base)
                g.saveGState()
                defer { g.restoreGState() }
                g.translateBy(x:x,y:y)
                g.rotate(by:tilt)
                oval(0,0,8.6,10,ink); oval(0,0,6.4,7.8,base)
                oval(0,2,3.6,2.9,0xff98a3)
                for i in -1...1 { oval(CGFloat(i)*3,-3.2+CGFloat(abs(i)),1.15,1.6,0xf692a2) }
            }
            beans(74+stretch*7-kick*4,43+roll-14*stretch-10*kick,0.45+kick*0.6,
                  from:CGPoint(x:70,y:57))
            beans(50+lean*8-10*stretch,40-roll-10*stretch-14*reach,-0.3+0.42*lean,
                  from:CGPoint(x:50,y:52))
            let belly = 2*wave+2*curl
            let body = Path(29,63).c(28,36+belly,74+stretch*5,33+belly,81,53)
                .c(96,89,29,93,29,63).closed
            fill(body,spot,2.6)
            oval(56,59,23+stretch,16+wave,base)
            oval(57+lean*2,58+roll,14+stretch,11+wave,0xffe6dc)
            let closed = reach < 0.28 || pulse(5.3,0.16)>0.2
            face(hx+(pie ? 4:0),hy,0.32*lean,0,closed,tilt,0)
            beans(73+6*stretch+5*kick-7*curl,69-roll-9*kick-6*curl,0.35+0.46*kick,
                  from:CGPoint(x:69,y:68))
            beans(52+4*lean+reach*lean*8-5*curl,69+roll-22*reach-7*curl,-0.5+lean*0.5+reach*0.6,
                  from:CGPoint(x:55,y:68))
        }
    }
}
