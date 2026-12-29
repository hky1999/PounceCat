import AppKit

// Pointer-only contact. The panel never takes clicks away from the app below it.
struct Touch {
    private(set) var inside = false
    private(set) var asleep = false
    private(set) var phase: CGFloat = 0
    private(set) var lean: CGFloat = 0
    private var previous: CGPoint?
    private var lastInput: Double = 0

    mutating func update(mouse: CGPoint, center: CGPoint, size: CGFloat, now: Double, dt: CGFloat) {
        defer { previous = mouse }
        guard let previous else { lastInput = now; return }
        let travel = hypot(mouse.x-previous.x,mouse.y-previous.y)
        let dx = (mouse.x-center.x)/size
        let dy = (mouse.y-center.y)/size
        let contact = inside ? max(abs(dx),abs(dy)) < 0.49 :
            (abs(dx) < 0.39 && dy > -0.34 && dy < 0.39)
        if travel > 0 { lastInput = now }
        inside = contact && (inside || travel > 0)
        asleep = now-lastInput >= 7
        if inside {
            lean += (min(1,max(-1,dx*3))-lean)*(1-exp(-dt*14))
            phase += min(0.65,dt*3.5+travel/size*1.5)
        } else {
            phase = 0
            lean = 0
        }
    }
}

extension Tabby {
    func rest(sleep: Bool, phase t: CGFloat, lean: CGFloat, coat: Coat? = nil) {
        g.saveGState()
        defer { g.restoreGState() }
        g.setLineCap(.round)
        g.setLineJoin(.round)
        let base = coat?.colors.0 ?? fur
        let spot = coat?.colors.1 ?? gray
        let band = coat?.colors.2 ?? stripe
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
            for i in 0..<3 {
                let x = CGFloat(i)*6+27
                stroke(Path(x,top+5).q(x-4,top+10,x-3,top+14).path,3,band)
            }
            if let coat {
                Kitten(g:g,coat:coat).head(62,58+breath,0.11,closed:true,gaze:0)
            } else {
                face(63,60+breath,0,0,true,0.12,0)
            }
            paw(71,79)
            tail(Path(16,64).c(9,79,32,84,52+2*breath,79).path)
            for i in 0..<2 {
                let x = 59+CGFloat(i)*12, y = 20-CGFloat(i)*12+2*breath
                let z = Path(x,y).l(x+8,y).l(x,y+8).l(x+8,y+8).path
                stroke(z,5,fur); stroke(z,2.5,ink)
            }
        } else {
            // Roll onto the back. Paws flex independently while the belly rises.
            let roll = breath*2
            tail(Path(74,68).c(92,81,96,57,87+3*lean,41+roll*2).path)
            func beans(_ x:CGFloat,_ y:CGFloat,_ tilt:CGFloat) {
                g.saveGState()
                defer { g.restoreGState() }
                g.translateBy(x:x,y:y)
                g.rotate(by:tilt)
                oval(0,0,8.6,10,ink); oval(0,0,6.4,7.8,base)
                oval(0,2,3.6,2.9,0xff98a3)
                for i in -1...1 { oval(CGFloat(i)*3,-3.2+CGFloat(abs(i)),1.15,1.6,0xf692a2) }
            }
            beans(76,42+roll,0.6)
            beans(44,39-roll,-0.3)
            let body = Path(29,63).c(28,36,74,33,81,53)
                .c(96,89,29,93,29,63).closed
            fill(body,spot,2.6)
            oval(56,59,23,16+breath,base)
            oval(57,58,14,11+breath,0xffe6dc)
            let tilt = -0.48 + lean*0.21 + breath*0.12
            if let coat {
                g.saveGState()
                g.translateBy(x:33+lean*2,y:60+roll)
                g.scaleBy(x:0.8,y:0.8)
                Kitten(g:g,coat:coat).head(0,0,tilt,closed:true,gaze:0)
                g.restoreGState()
            } else {
                face(33+lean*2,60+roll,0,0,true,tilt,0)
            }
            beans(73+2*breath,69-roll,0.35)
            beans(51+2*lean,68+roll,-0.5)
        }
    }
}
