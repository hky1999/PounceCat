import AppKit

// A little ground plane below the panel center keeps the tip just ahead of the paws.
enum Gait: Int { case walk, trot, sprint }
struct Trail {
    private(set) var gait = Gait.walk
    private var filteredSpeed: CGFloat = 0
    private(set) var bounce: CGFloat = 0
    private(set) var dash: CGFloat = 0
    var center = CGPoint.zero
    private(set) var heading: CGFloat = 0
    private(set) var gaze: CGFloat = 0
    private(set) var tailAngle: CGFloat = 0
    var turning: Bool { abs(gaze-heading)+abs(heading-tailAngle) > 0.02 }
    var phase: CGFloat = 0
    var age: CGFloat = 0
    var moving = false
    private var screen = CGRect.zero
    private var direction = CGPoint(x:0.8,y:0.6)
    private var last = CGPoint.zero
    private var lastChange: Double = 0
    private var normal = CGPoint.zero

    mutating func step(mouse:CGPoint, screen frame:CGRect, now:Double, dt:CGFloat, size:CGFloat, distance:CGFloat, speed:CGFloat) {
        let reset = screen != frame
        screen = frame
        let box = frame.insetBy(dx:size/2,dy:size/2)
        let gap = size*distance
        let target = CGPoint(x:mouse.x,y:mouse.y+size*0.235)
        if reset {
            direction = CGPoint(x:mouse.x < frame.midX ? -0.8:0.8, y:0.6)
            center = CGPoint(x:target.x-direction.x*gap,y:target.y+direction.y*gap*0.65)
            lastChange = now
        }
        let mouseSpeed = reset ? 0 : hypot(mouse.x-last.x,mouse.y-last.y)/max(0.001,dt)
        if mouse != last { last = mouse; lastChange = now }
        let dx = target.x-center.x
        let dy = center.y-target.y
        let sy: CGFloat = dy < 0 ? 1.85 : 0.65
        let length = hypot(dx,dy/sy)
        let error = length-gap
        let following = error > 0.35
        if following && length > 0 {
            direction = CGPoint(x:dx/length,y:dy/sy/length)
        }
        if following || (now-lastChange > 0.14 && error < -size*0.07) {
            let goalX = target.x-direction.x*gap
            let goalY = target.y+direction.y*gap*(direction.y < 0 ? 1.85:0.65)
            let f = 1-exp(-dt*speed*2.15)
            center.x += (goalX-center.x)*f
            center.y += (goalY-center.y)*f
        }
        center.x = min(box.maxX,max(box.minX,center.x))
        center.y = min(box.maxY,max(box.minY,center.y))
        let travel = hypot(center.x-normal.x,center.y-normal.y)
        normal = center
        moving = !reset && travel > dt*size*0.18 && now-lastChange < 0.55
        let speedSample = reset ? 0 : max(mouseSpeed, 0.75*travel/max(0.001,dt))
        let alpha = 1-exp(-dt/0.075)
        filteredSpeed += (min(1800,speedSample)-filteredSpeed)*alpha
        // Thresholds in screen points/s. Separate entry and exit speeds prevent chatter.
        if filteredSpeed > 650 { gait = .sprint }
        else if filteredSpeed < 125 { gait = .walk }
        else if filteredSpeed > 180 && gait == .walk || filteredSpeed < 490 && gait == .sprint { gait = .trot }
        bounce += ((moving && gait != .walk ? 1.0:0.0)-bounce)*alpha
        dash += ((moving && gait == .sprint ? 1.0:0.0)-dash)*alpha
        if moving {
            let cadence = 6 + 7*bounce + 6*dash + min(10,filteredSpeed*0.032)
            phase += cadence*dt
            age = 0
        } else { age += dt }
        // Follow the shortest arc. The head leads the shoulders and the tail trails.
        let angle = atan2(direction.y,direction.x)
        if reset { heading = angle; gaze = angle; tailAngle = angle }
        let delta = atan2(sin(angle-heading),cos(angle-heading))
        heading += max(-10*dt,min(10*dt,delta*(1-exp(-dt*12))))
        gaze = heading + max(-0.65,min(0.65,gaze-heading+(heading+delta-gaze)*(1-exp(-dt*22))))
        tailAngle += (heading-tailAngle)*(1-exp(-dt*8))
    }
}

struct Tabby {
    let g: CGContext
    let ink = 0x343440
    var coat: Coat = .tabby
    var fur: Int { coat.colors.0 }
    var accent: Int { coat.colors.1 }
    var pie: Bool { coat == .pie }
    let gray = 0xd7d7dd
    var stripe: Int { coat.colors.2 }

    func stroke(_ path:CGPath, _ width:CGFloat, _ color:Int) {
        g.addPath(path)
        g.setLineWidth(width)
        g.setStrokeColor(rgb(color))
        g.strokePath()
    }
    func fill(_ path:CGPath,_ color:Int,_ line:CGFloat = 0) {
        g.addPath(path)
        g.setFillColor(rgb(color))
        g.fillPath()
        if line > 0 { stroke(path,line,ink) }
    }
    func oval(_ x:CGFloat,_ y:CGFloat,_ w:CGFloat,_ h:CGFloat,_ color:Int) {
        g.setFillColor(rgb(color))
        g.fillEllipse(in:CGRect(x:x-w,y:y-h,width:w*2,height:h*2))
    }

    func face(_ x:CGFloat,_ y:CGFloat,_ yaw:CGFloat,_ back:CGFloat,_ blink:Bool,_ tilt:CGFloat,_ dash:CGFloat) {
        g.saveGState()
        defer { g.restoreGState() }
        if pie { terrier(x,y,yaw,back,blink,tilt,dash); return }
        g.translateBy(x:x,y:y)
        g.rotate(by:tilt)
        g.scaleBy(x:1-0.08*abs(yaw),y:1)
        let ear = -23+dash*4
        let head = Path(-20,-6).q(-22,ear-4,-17,ear).q(-13,ear,-6,-16)
            .q(0,-17,6,-16).q(15,ear-2,18,ear).q(21,ear,20,-6)
            .c(29,9,16,17,0,17).c(-17,17,-28,9,-20,-6).closed
        fill(head,fur,2.65)
        g.saveGState()
        g.addPath(head); g.clip()
        let shift = yaw*8*(1-back)
        if coat == .calico {
            fill(Path(-24,-25).l(shift-2,-25).q(shift,-5,-23,1).closed,accent)
            fill(Path(shift+3,-25).q(shift+4,-7,26,-1).l(24,-26).closed,stripe)
        } else {
        fill(Path(-24,-25).l(25,-25).l(23,1).q(14,1,shift,-6).q(-8,2,-25,0).closed,accent)
        for d:CGFloat in [-1,0,1] {
            let sx = d*5.6+shift
            let sy:CGFloat = -14+back*7
            fill(Path(sx-2,sy).q(sx,sy-3,sx+2,sy).q(sx+2,sy+7,sx+d,sy+(d == 0 ? 11:8)).q(sx-2,sy+4,sx-2,sy).closed,stripe)
        }
        }
        g.restoreGState()
        stroke(head,2.55,ink)
        if back >= 1 { return }
        g.setAlpha(1-back)
        g.addPath(head); g.clip()
        for d:CGFloat in [-1,1] {
            fill(Path(17*d,-10).l(16*d,ear+5).l(11*d,-13).closed,0xf7aca9)
        }
        // As the head turns away, carry the eyes around the cheek and out of sight.
        let e = yaw*(10+6*abs(yaw)+18*back)
        g.setAlpha(1)
        for d:CGFloat in [-1,1] {
            let visible = min(1,max(0,(0.99-d*yaw)*3.8))
            g.saveGState()
            defer { g.restoreGState() }
            if visible <= 0 || d*yaw > 0 && back > 0 { continue }
            let x = e+d*(8-3*abs(yaw))
            g.translateBy(x:x,y:0)
            g.scaleBy(x:visible,y:1)
            g.translateBy(x:-x,y:0)
            oval(x+4*d,8,3.7,1.9,0xffc4bd)
            if blink { stroke(Path(x-3,3).q(x,6,x+3,3).path,2,ink) }
            else {
                oval(x,2,3.9,4.65,0x252432)
                oval(x+1.15,0.6,1.48,1.52,0xffffff)
                oval(x-1,4,0.66,0.66,0xffffff)
            }
        }
        let nx = e+4*yaw
        oval(nx,5,1.9,1.35,ink)
        if abs(yaw) < 0.94 { stroke(Path(nx-4,8).q(nx-2,10,nx,7).q(nx+2,10,nx+4,8).path,1.55,ink) }
        g.setAlpha(1-back)
        for d:CGFloat in [-1,1] where d*yaw < 0.84 {
            let wx = d*15+e*0.65
            stroke(Path(wx,5).l(wx+d*8,4).path,1.5,ink)
            stroke(Path(wx,8).l(wx+d*7,10.5).path,1.5,ink)
        }
    }

    func draw(_ h:CGFloat, running:Bool, phase:CGFloat, age:CGFloat, bounce:CGFloat, dash:CGFloat, gaze:CGFloat? = nil, tailAngle:CGFloat? = nil, leap:Pounce = Pounce(time:1)) {
        g.saveGState()
        defer { g.restoreGState() }
        g.setLineCap(.round)
        g.setLineJoin(.round)
        let sign: CGFloat = cos(h) < 0 ? -1:1
        let side = abs(cos(h)), depth = sin(h)
        if sign < 0 { g.translateBy(x:100,y:0); g.scaleBy(x:-1,y:1) }
        let look = gaze ?? h
        let faceSide = sign*cos(look)
        let hidden = min(1,max(0,-sin(look)*2.3))
        let back = depth < 0
        let wave = running ? sin(phase) : 0
        let up = running ? abs(wave)*(1.4+2*bounce)+dash*(2+wave*2) : sin(age*3)*0.85
        let stretch:CGFloat = (pie ? 15.8:12.5)+2*bounce+3*dash*wave+leap.extend*1.6-leap.crouch*2
        let rebound: CGFloat = pie ? leap.rebound : 0
        let bow: CGFloat = pie ? leap.crouch*5+leap.landing*2-rebound*3 : 0
        let x = 50+side*(pie ? -0.8:3)
        let y = (pie ? 55.5:58)-up+leap.crouch*7+leap.landing*2.5-leap.air*3
        let a = CGPoint(x:x+side*stretch,y:y+depth*10+dash*3+leap.landing*4+bow)
        let b = CGPoint(x:x-side*stretch,y:y-depth*10-bow*1.45)
        g.saveGState()
        g.setAlpha(0.16)
        oval(53,81+2*abs(depth)+10*leap.air,17+side*15-2*up-9*leap.air,4-2*leap.air,ink)
        g.restoreGState()

        func tail() {
            let s = pie ? sin(running ? phase:age*8) : running ? sin(phase-0.6) : sin(age*2)
            let trailing = sign*cos(tailAngle ?? h)
            if pie {
                let wag = s*5+leap.air*6-rebound*3
                let tx = max(6,b.x-19*trailing+(1-side)*sign*12+wag)
                let ty = b.y-24+wag*0.6+side*(dash*10+leap.air*6)
                let tail = Path(b.x-6*side,b.y-2).q(b.x-17*trailing,b.y-9,tx,ty).path
                stroke(tail,8.5,ink); stroke(tail,4.4,fur)
                return
            }
            let tipX = min(91,max(9,b.x-trailing*(26+dash*7)+(1-side)*sign*(back ? 13:7)+s*4*sign))
            let tipY = max(7,b.y - (35+6*depth) + s*4+dash*side*14)
            let tail = Path(b.x-6*side,b.y-3).c(b.x-24*trailing,b.y-6,tipX-3*side,tipY+9,tipX,tipY).path
            stroke(tail,11.5,ink)
            stroke(tail,7,coat == .calico ? accent:fur)
            g.saveGState()
            g.setLineDash(phase:0,lengths:[3.5,4.5])
            g.setLineCap(.butt)
            stroke(tail,7,stripe)
            g.restoreGState()
        }
        func head() {
            if pie {
                let hx = a.x+faceSide*(3.8+leap.extend)
                let hy = max(29,a.y-21+dash*6+leap.landing*1.5-rebound*3)
                let neck = Path(a.x-3*side,a.y+1).q(a.x+3*side,a.y-4,hx,hy+4).path
                g.saveGState()
                g.clip(to:CGRect(x:0,y:0,width:100,height:a.y-5))
                stroke(neck,18.5,ink)
                g.restoreGState()
                stroke(neck,14.4,fur)
                // Open the lower contour where the neck meets the breast.
                oval(a.x-3*side,a.y,8,7,fur)
                stroke(Path(a.x-3*side,a.y-5).l(a.x-4*side,a.y+2).path,9,fur)
                g.saveGState()
                g.translateBy(x:hx,y:hy)
                g.scaleBy(x:0.87,y:0.87)
                let nod = faceSide*(0.04+dash*0.12+leap.landing*0.28-leap.air*0.18-rebound*0.12)
                let blink = !running && age.truncatingRemainder(dividingBy:3.2)>3.04
                terrier(0,0,faceSide,hidden,blink || (leap.time>0.25 && leap.time<0.31),
                        nod+wave*0.04*sign,dash,earLift:leap.air*0.46-leap.landing*0.16+rebound*0.24,
                        happy:dash>0.5 || rebound>0.3)
                g.restoreGState()
                return
            }
            let hy = max(28,a.y-17+dash*6-leap.landing*2)
            face(a.x+faceSide*2,hy,faceSide,hidden,!running && age.truncatingRemainder(dividingBy:3.2)>3.04,
                 faceSide*(0.075+dash*0.14+leap.extend*0.13)+wave*0.04*sign,dash)
        }
        func foot(_ front:Bool,_ near:Bool,blend:Bool = false) {
            let p = front ? a:b
            let d:CGFloat = near ? 1:-1
            // Project shoulder width perpendicular to the spine. Each paw keeps
            // its own phase as the body turns across the screen's vertical axis.
            let limb: CGFloat = front ? 1:-1
            let lane = -depth*d*(pie ? 8.2:9.8)
            let beat = phase + (d*sign > 0 ? 0:CGFloat.pi*(1-0.83*dash))
            let stride = running ? sin(beat)*limb : 0
            let lift = running ? max(0,cos(beat)*limb)*(3.5+2*bounce) : 0
            // Keep the terrier's feet separated under its narrower waist on recovery.
            let tuck: CGFloat = pie && stride*limb < 0 ? 1-0.39*dash:1
            let reach = stride*(5+5*bounce+5*dash)*(1-0.65*side*abs(depth))*tuck
            let hip = p.x+lane*0.8
            let contact = Pounce.toe(h,front:front,near:near)
            let walk = p.x+lane+reach*side
            let kick: CGFloat = pie && !front ? side*leap.air*10 : 0
            let rawToe = walk+(contact.x-walk)*leap.extend-kick
            let toe = pie ? min(92,max(6,rawToe)) : rawToe
            let floor = 76 + limb*depth*7.5 + d*side*3
            let stepY = floor+depth*reach*0.42-lift-dash*(5+wave*3)
            let sole = stepY+(contact.y-stepY)*leap.extend-leap.air*(front ? (near ? 7:12):9)
            let attacking = front && near
            let wrist = attacking ? leap.extend : 0
            let jointX = hip-limb*2*side+(toe-hip)*0.42*wrist
            var leg = Path(hip,p.y+5).q(jointX,sole-4-11*wrist,toe,sole)
                .l(toe+(1.4+1.5*wrist)*side,sole).path
            if pie {
                let knee = hip+side*(front ? -1.5:4)+(toe-hip)*0.25
                let hock = toe-side*(front ? 1:2)
                let bend = max(0,sole-p.y)
                leg = Path(hip,p.y+2).q(knee,p.y+bend*0.52-9*wrist,hock,sole-4)
                    .l(toe,sole).l(toe+side*2,sole).path
                if !front {
                    let thigh = Path(hip-1,p.y).l(knee,p.y+bend*0.3).path
                    if !blend { stroke(thigh,15,ink) }
                    stroke(thigh,10.6,near ? fur:gray)
                }
            }
            if blend {
                stroke(leg,pie ? 6.2:8.9,fur)
                if !running {
                    if pie && attacking && leap.extend > 0.45 {
                        oval(toe+side,sole,5.8,5.1,ink)
                        oval(toe+side,sole,3.9,3.3,fur)
                        stroke(Path(toe-side*1.5,sole-4).l(toe,sole).path,5,fur)
                    } else if attacking && leap.extend > 0.45 {
                        oval(toe,sole,6.4,4.7,fur)
                        for dx:CGFloat in [-1.6,1.8] {
                            stroke(Path(toe+dx,sole+2).l(toe+dx,sole+4.2).path,1.15,stripe)
                        }
                    } else { stroke(Path(toe,sole+2).l(toe,sole+3.6).path,1.1,stripe) }
                }
            } else {
                stroke(leg,pie ? 10.6:14,ink)
                stroke(leg,pie ? 6.2:9,near ? fur:gray)
            }
        }
        func body() {
            g.saveGState()
            defer { g.restoreGState() }
            g.translateBy(x:x,y:y)
            // The projected spine shortens in front and rear views.
            g.rotate(by:depth*side*1.32+bow*side*0.055)
            let w = (pie ? 14+side*12.4:17+side*11)+side*(stretch-12.5)
            let baseHeight = pie ? 14.2-side*2.8-dash*0.8 : 19-side*2-dash*3
            let height = baseHeight-3*leap.landing-2*leap.crouch
            g.scaleBy(x:w/28,y:height/17)
            // Raised rump, dipped back, rounded chest and a shallow belly tuck.
            let trunk = pie ?
                Path(-28,0).c(-28,-13,-21,-18,-13,-16)
                    .q(0,-15,12,-19).c(24,-23,30,-10,26,2)
                    .c(25,16,17,22,8,18).c(-2,14,-6,5,-15,10)
                    .c(-24,16,-29,9,-28,0).closed :
                Path(-28,1).c(-28,-12,-18,-21,-6,-16)
                .q(2,-13,8,-19).c(20,-25,29,-12,26,1)
                .c(25,14,14,19,5,15).q(-2,12,-9,15)
                .c(-19,20,-29,13,-28,1).closed
            fill(trunk,fur,2.45)
            g.saveGState()
            g.addPath(trunk); g.clip()
            if pie {
                // White spine and chest, separate shoulder and rump patches.
                let shift = (1-side)*11
                oval(1-shift,-4,7.1,17,accent)
                oval(-23,-9,8,11,0xa85f2d)
                if back { oval(21,-10,7,11,accent) }
            } else if coat == .calico {
                oval(-19,-7,11,14,accent)
                oval(0,-12,9,10,stripe)
                oval(10,1,6,5,accent)
            } else {
            fill(Path(-30,-6).q(-18,-1,-9,-6).q(0,-9,14,-6).l(20,-25).l(-30,-24).closed,accent)
            for i in 0...2 {
                let u = CGFloat(i)*6-12
                fill(Path(u-2,-17).l(u+2,-17).q(u-1,-7,u+1,-2).q(u-6,-8,u-2,-17).closed,stripe)
            }
            }
            g.restoreGState()
            stroke(trunk,2.45,ink)
            if !back && !pie {
                g.setAlpha(side)
                stroke(Path(-19,0).c(-11,-5,-4,3,-9,11).path,1.9,0x777581)
            }
        }
        if !back { tail() }
        foot(false,false); foot(true,false)
        foot(!back,true); foot(back,true)
        body()
        if side < 0.45 {
            foot(!back,false,blend:true)
            foot(!back,true,blend:true)
        } else {
            foot(false,true,blend:true)
            foot(true,true,blend:true)
        }
        if back {
            // Blend the nape into the shoulders instead of outlining a second oval.
            head()
            let neck = Path(a.x,a.y-5).q(a.x-2*side,a.y-3,a.x-4*side,a.y).path
            stroke(neck,pie ? 14:19,fur)
            tail()
        } else {
            head()
            if pie { return }
            // Leave the cheeks outlined but let the chin flow into the chest.
            let hx = a.x+faceSide*2
            let chin = max(28,a.y-17+dash*6-leap.landing*2)+16
            fill(Path(hx-10,chin-3).q(hx,chin-1,hx+8,chin-3)
                .l(hx+7,chin+3).q(hx,chin+6,hx-10,chin+2).closed,fur)
            stroke(Path(hx-8,chin-1).q(hx-3,chin+1,hx,chin).q(hx+3,chin+3,hx+7,chin-1).path,1.45,gray)
        }
    }
}
