import AppKit

enum Coat: Int, CaseIterable {
    case tabby, calico, ginger, silver, pie
    var colors: (Int, Int, Int, Int) {
        switch self {
        case .tabby: return (0xfffdfa,0xe5e5eb,0x858594,0x858594)
        case .pie: return (0xfffefa,0xb46c35,0x874624,0x934923)
        case .calico: return (0xfff7e7, 0xffa047, 0x645762, 0xf45355)
        case .ginger: return (0xffe3b3, 0xffab45, 0xe47129, 0x19ac9a)
        case .silver: return (0xf9fbff, 0xa6b6cc, 0x546884, 0xf45879)
        }
    }
}
enum Pose { case run, reach, sit, sleep }

func rgb(_ value: Int, _ alpha: CGFloat = 1) -> CGColor {
    CGColor(srgbRed: CGFloat(value >> 16) / 255, green: CGFloat((value >> 8) & 255) / 255,
            blue: CGFloat(value & 255) / 255, alpha: alpha)
}

// All poses share a 100 x 100 canvas. Positive y points down.
struct Kitten {
    let g: CGContext
    let coat: Coat
    let ink = 0x382835
    let cream = 0xfffcf2
    var fur: Int { coat.colors.0 }
    var orange: Int { coat.colors.1 }
    var patch: Int { coat.colors.2 }
    var collar: Int { coat.colors.3 }

    func oval(_ x: CGFloat, _ y: CGFloat, _ rx: CGFloat, _ ry: CGFloat,
              _ fill: Int, line: CGFloat = 0) {
        let box = CGRect(x:x-rx,y:y-ry,width:2*rx,height:2*ry)
        g.setFillColor(rgb(fill))
        g.fillEllipse(in: box)
        if line > 0 {
            g.setStrokeColor(rgb(ink))
            g.setLineWidth(line)
            g.strokeEllipse(in: box)
        }
    }
    func paint(_ p: CGPath, _ fill: Int? = nil, _ width: CGFloat = 0, _ stroke: Int? = nil) {
        g.addPath(p)
        if let color = fill { g.setFillColor(rgb(color)) }
        g.setLineWidth(width)
        g.setStrokeColor(rgb(stroke ?? ink))
        g.drawPath(using: fill == nil ? .stroke : width == 0 ? .fill : .fillStroke)
    }
    func tube(_ p: CGPath, _ width: CGFloat, _ color: Int) {
        paint(p,nil,width+6)
        paint(p,nil,width,color)
    }
    func head(_ x: CGFloat, _ y: CGFloat, _ tilt: CGFloat, closed: Bool, gaze: CGFloat = 1) {
        g.saveGState()
        defer { g.restoreGState() }
        g.translateBy(x: x, y: y)
        g.rotate(by: tilt)
        g.setLineCap(.round)
        g.setLineJoin(.round)
        let shape = Path(-26,-6).c(-27,-16,-27,-29,-23,-29)
            .c(-20,-30,-13,-25,-8,-21).q(0,-23,9,-21)
            .c(15,-26,21,-31,24,-28).q(27,-26,26,-6)
            .c(35,11,23,21,1,21).c(-21,22,-36,12,-26,-6).closed
        paint(shape,fur)
        g.saveGState()
        g.addPath(shape)
        g.clip()
        paint(Path(-34,-36).l(1,-34).c(1,-11,-11,-6,-32,-2).closed,orange)
        paint(Path(5,-32).c(5,-11,20,-6,32,-6).l(32,-35).closed, coat == .ginger ? orange : patch)
        if coat != .calico {
            for dx: CGFloat in [-6,0,6] {
                paint(Path(dx,-24).l(dx,-17 + (dx == 0 ? 4:0)).path,nil,3.4,patch)
            }
        }
        g.restoreGState()
        for d: CGFloat in [-1,1] {
            paint(Path(d*22,-12).q(d*22,-22,d*21,-23).q(d*18,-22,d*14,-18).closed,0xff9997)
        }
        paint(shape,nil,3.3)
        for d: CGFloat in [-1,1] {
            let ex = 11*d + 3*gaze
            oval(ex+5*d,7,4.4,2.4,0xffaaa1)
            if closed {
                paint(Path(ex-4,1).q(ex,5,ex+4,1).path,nil,2.7)
            } else {
                oval(ex,0,4.3,5.5,ink)
                oval(ex+1,-2,1.55,1.65,0xffffff)
            }
            paint(Path(23*d,4).l(32*d,2).path,nil,1.9)
            paint(Path(23*d,8).l(31*d,10).path,nil,1.8)
        }
        let mx = 4*gaze
        paint(Path(mx-5,7).q(mx-3,10,mx,6).q(mx+3,10,mx+5,7).path,nil,1.9)
        paint(Path(mx-2.4,3).q(mx,2,mx+2.4,3).q(mx,8,mx-2.4,3).closed,ink)
    }

    func draw(_ pose: Pose, phase: CGFloat, idle: CGFloat, right: Bool, look: CGFloat) {
        g.saveGState()
        defer { g.restoreGState() }
        g.setLineJoin(.round)
        g.setLineCap(.round)
        if !right { g.translateBy(x:100,y:0); g.scaleBy(x:-1,y:1) }
        let wave = sin(phase), hop = abs(wave)
        let breath = sin(idle*2.7)
        let flick = sin(idle*3)
        g.setFillColor(rgb(0x27182a,0.19))
        g.fillEllipse(in:CGRect(x:16,y:83,width:68,height:8))

        if pose == .sleep {
            oval(43,67+breath,31,19,orange,line:3.3)
            oval(36,61+breath,11,10,patch)
            head(63,63+breath,0.09,closed:true,gaze:0.3)
            oval(69,82,9,4.6,cream,line:2.6)
            tube(Path(17,65).c(8,82,28,85,49+flick*2,81).path,10,orange)
            paint(Path(41,82).l(49+flick*2,81).path,nil,10,patch)
            for i in 0...1 {
                let dx = CGFloat(i)*11, dy = CGFloat(i)*13 + 2*breath
                let z = Path(64+dx,22-dy).l(72+dx,22-dy).l(64+dx,31-dy).l(72+dx,31-dy).path
                paint(z,nil,5,cream)
                paint(z,nil,2.6,ink)
            }
            return
        }
        let running = pose == .run
        let reaching = pose == .reach
        let bob = running ? -hop*5 : breath*1.2
        let hx: CGFloat = running ? 61 : reaching ? 55 : 53
        let hy: CGFloat = (running ? 48 : reaching ? 39 : 42) + bob
        if running {
            tube(Path(32,60+bob).c(16,57,12,44+5*wave,10,36+7*wave).path,9,orange)
            paint(Path(10,36+7*wave).l(12,42+7*wave).path,nil,9,patch)
            for d: CGFloat in [-1,1] {
                let swing = 13*d*wave
                let lift = 7*max(0,d*cos(phase))
                tube(Path(35,63+bob).q(32,73+bob,28-swing,80-lift-hop*4).path,10,d < 0 ? orange:cream)
                tube(Path(55,63+bob).q(55,74+bob,60+swing,80-lift-hop*4).path,10,d < 0 ? patch:cream)
            }
            oval(43,61+bob,24,15,fur,line:3.2)
            oval(31,58+bob,9,9,orange)
        } else {
            tube(Path(41,78).c(18,88,9,74,13+3*flick,54+4*flick).path,10,orange)
            paint(Path(13+3*flick,54+4*flick).l(12+2*flick,61+4*flick).path,nil,10,patch)
            oval(47,65,22,20,orange,line:3.2)
            oval(54,67,14,17,cream)
            oval(36,75,11,10,fur,line:2.8)
            oval(49,81,8,5.4,cream,line:2.8)
            if !reaching { oval(65,81,7,5.4,cream,line:2.8) }
        }
        paint(Path(hx-16,hy+16).q(hx-4,hy+24,hx+11,hy+17).path,nil,8,ink)
        paint(Path(hx-16,hy+16).q(hx-4,hy+24,hx+11,hy+17).path,nil,5,collar)
        oval(hx+1,hy+23,4.6,4.6,0xffc536,line:2.1)
        oval(hx+2,hy+22,1.5,1.5,cream)
        head(hx,hy,look*0.26 + (running ? 0.055*wave : breath*0.035),
             closed: !running && !reaching && idle.truncatingRemainder(dividingBy:3.3) > 3.14)
        if reaching {
            let y = 54 + 8*cos(phase)
            tube(Path(65,71).q(80,69,83,y).path,11,cream)
            oval(83,y,7.6,8,cream,line:2.7)
            oval(83,y+1,3.8,3.2,0xff9098)
        }
    }
}

final class Path {
    let path = CGMutablePath()
    init(_ x: CGFloat, _ y: CGFloat) { path.move(to: CGPoint(x:x,y:y)) }
    func l(_ x: CGFloat,_ y: CGFloat) -> Path { path.addLine(to:CGPoint(x:x,y:y)); return self }
    func q(_ a: CGFloat,_ b: CGFloat,_ x: CGFloat,_ y: CGFloat) -> Path {
        path.addQuadCurve(to:CGPoint(x:x,y:y),control:CGPoint(x:a,y:b)); return self
    }
    func c(_ a: CGFloat,_ b: CGFloat,_ u: CGFloat,_ v: CGFloat,_ x: CGFloat,_ y: CGFloat) -> Path {
        path.addCurve(to:CGPoint(x:x,y:y),control1:CGPoint(x:a,y:b),control2:CGPoint(x:u,y:v)); return self
    }
    var closed: CGPath { path.closeSubpath(); return path }
}
