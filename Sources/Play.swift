import AppKit

struct Press {
    private var previous = 0
    private var down = -100.0
    private var released = -100.0
    private var toy = -100.0
    private(set) var point = CGPoint.zero
    private(set) var leap = Pounce(time:1)
    private(set) var start = CGPoint.zero
    private(set) var angle: CGFloat = 0
    private(set) var facing: CGFloat = 0
    var reach: CGFloat { leap.extend }
    private(set) var toss: CGFloat = 1
    var active: Bool { leap.active || toss < 1 }

    mutating func step(_ buttons:Int, mouse:CGPoint, now:Double, center:CGPoint = .zero, heading:CGFloat = 0, size:CGFloat = 60) {
        if buttons & 1 != 0 {
            if previous & 1 == 0 {
                down = now
                released = .infinity
                toy = -100
                start = center
                facing = heading
                let dx = mouse.x-center.x, dy = center.y-mouse.y-size*0.16
                let slope = max(-0.44,atan2(dy,max(0.1,abs(dx))))
                angle = dx < 0 ? .pi-slope : slope
            }
            point = mouse
        } else if previous & 1 != 0 {
            released = max(now,down+0.36)
        }
        if buttons & 2 != 0 && previous & 2 == 0 {
            toy = now
            point = mouse
        }
        leap = Pounce(time:min(0.36,now-down)+max(0,now-released))
        toss = min(1,max(0,(now-toy)/0.65))
        previous = buttons
    }
}

final class PlayView: NSView {
    override var isFlipped: Bool { true }
    var press = Press()
    var pet = CGPoint.zero
    var coat = Coat.tabby
    override func draw(_ dirtyRect: NSRect) {
        guard let c = NSGraphicsContext.current?.cgContext else { return }
        c.clear(bounds)
        c.translateBy(x:bounds.midX,y:bounds.midY)
        c.scaleBy(x:bounds.width/240,y:bounds.height/240)
        c.setLineCap(.round)
        c.setLineJoin(.round)
        let art = Tabby(g:c,coat:coat)
        let dx = pet.x
        let dir: CGFloat = dx > 0 ? -1:1
        let t = press.toss
        if t < 1 {
            c.saveGState()
            c.setAlpha(min(1,5*(1-t)))
            let lift = 40*abs(sin(2 * .pi*t))*(1-t)
            c.translateBy(x:dir*(8+52*t),y:-9-lift)
            c.rotate(by:t*10*dir)
            art.oval(0,0,11,11,art.ink)
            art.oval(0,0,8.8,8.8,art.pie ? 0xbad940:0xf17799)
            if art.pie {
                for d: CGFloat in [-1,1] { art.stroke(Path(-6,d*6).q(0,0,6,d*6).path,1.8,0xffffff) }
            } else {
                for d: CGFloat in [-1,0,1] { art.stroke(Path(-6,d*4).q(2,5+d*4,7,d*2).path,1.3,0xffdfdb) }
            }
            c.restoreGState()
        }
    }
}
