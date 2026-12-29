import AppKit

extension Tabby {
    // Chestnut mask with a narrow white stop that widens into a white muzzle.
    func terrier(_ x:CGFloat, _ y:CGFloat, _ yaw:CGFloat, _ back:CGFloat, _ blink:Bool,
                 _ tilt:CGFloat, _ dash:CGFloat, earLift:CGFloat = 0, happy:Bool = false) {
        g.saveGState()
        defer { g.restoreGState() }
        g.translateBy(x:x,y:y)
        g.rotate(by:tilt)
        let tan = 0xbf7538
        let edge = 0x4a291d
        // Tapered, upright ears with rounded tips. The lower ear splays outward.
        for d:CGFloat in [-1,1] {
            g.saveGState()
            g.translateBy(x:d*11-yaw*4,y:-9)
            g.scaleBy(x:d*(1-0.28*d*yaw),y:1)
            g.rotate(by:0.14+0.12*dash-0.135*d+tilt*d*0.42+earLift)
            let ear = Path(-6,2).c(-6,-6,-1,-15,7,-19).q(10,-20,11,-16)
                .c(12,-6,11,1,6,7).closed
            fill(ear,0xa15d30,2.25)
            fill(Path(-2,1).q(1,-9,8,-14).q(9,-2,5,4).closed,back > 0.6 ? 0x9c5930:0x7e4630)
            if back < 0.6 { fill(Path(0,1).q(3,-5,7,-9).q(7,-2,4,2).closed,0xd39076) }
            g.restoreGState()
        }
        // A continuous silhouette from brow to nose, lower jaw and neck.
        // The far cheek recedes while the near jaw elongates in profile.
        let s = abs(yaw)
        let v = 1-back
        let side = s*v
        if yaw < 0 { g.scaleBy(x:-1,y:1) }
        let noseX = side*24.5
        let noseY = 12.6-6*side
        let chinY = 20-5.5*side-3*back
        let tipX = 11+18*side+5*back
        let cheek = 13+3*side
        let outline = Path(-18,-3)
            .c(-18,-19,13,-21,17,-6)
            .c(18,-2,18-2*side,2,17-side*0.5,4-4.3*side)
            .c(16+4*side,9-6*side,13+12*side,10-6*side,tipX,12-5*side)
            .c(tipX-1,17-4*side,8+14*side,chinY,1+14*side,chinY)
            .q(-7+12*side,chinY+0.8,-11+8*side,14)
            .c(-cheek,10,-19,7,-18,-3).closed
        fill(outline,tan)
        g.saveGState()
        g.addPath(outline)
        g.clip()
        let mid = side*13.0
        // Narrow off-centre blaze, widening over the white muzzle.
        let blaze = Path(mid*0.62-1,-18).q(mid*0.7+2,-11,mid-2.7,-11)
            .c(mid-5,-6,mid-2,2,mid-7,6)
            .q(mid-12,10,-15,14).l(-15,24).l(33,24).l(32,5-3*side)
            .q(mid+7,9-5*side,mid+4,1).q(mid+2,-9,mid*0.62+1,-18).closed
        fill(blaze,fur)
        if back > 0 {
            g.setAlpha(back)
            fill(Path(-24,13).q(0,5,23,13).l(24,25).l(-24,24).closed,fur)
        }
        g.restoreGState()
        stroke(outline,2.4,ink)
        if back >= 0.97 { return }
        g.saveGState()
        defer { g.restoreGState() }
        g.setAlpha(v)
        for d:CGFloat in [-1,1] {
            let eye = s*12.5+d*(8.6-3.4*s) + back*12
            if eye > 15 || (d>0 && s>0.72) {continue}
            g.saveGState()
            g.translateBy(x:eye,y:0.6)
            g.scaleBy(x:d,y:1)
            // Soft almond eyelids, warm iris and a single high catchlight.
            stroke(Path(-2.6,-5.2).q(0,-7,3,-5.9).path,1.55,0xe3a761)
            if blink {
                stroke(Path(-3.6,0.7).q(0,3.7,4,-0.8).path,2.1,edge)
            } else {
                let lid = Path(-4.3,0.7).c(-3.7,-3.5,1.7,-5.5,4.5,-1.9)
                    .c(4.8,2.2,0.5,5.6,-4.3,0.7).closed
                fill(lid,0x6a3823,1.15)
                g.saveGState()
                g.addPath(lid); g.clip()
                oval(0,1.9,3.1,1.95,0x995532)
                oval(-0.25,-0.65,3.25,3.3,0x211c20)
                oval(-1.25,-1.65,1.15,1.2,0xffffff)
                g.restoreGState()
                stroke(Path(-4.3,0.7).c(-3.7,-3.5,1.7,-5.5,4.5,-1.9).path,1.1,0x2a1e1b)
            }
            g.restoreGState()
        }
        let lipX = noseX-2.2*side
        let lipY = noseY+4.35
        let corner = lipX-5-4*side
        let mouth = Path(corner,lipY-1.5).q(lipX-3,lipY+1,lipX,lipY)
            .q(lipX+2,lipY+0.7-side,lipX+4.7-2.8*side,lipY-1.5+0.5*side)
        if (happy || dash > 0.4) && !blink {
            let tx = lipX-3*side
            fill(Path(tx-3.2,lipY).l(tx+3.2,lipY)
                .c(tx+4,lipY+9,tx-4.5,lipY+9,tx-3.2,lipY).closed,0xfd929e,1.6)
        }
        stroke(mouth.path,1.6,ink)
        stroke(Path(noseX,noseY+1).l(lipX,lipY).path,1.35,ink)
        fill(Path(noseX-4.9,noseY-0.8).c(noseX-5.3,noseY-4.8,noseX+5,noseY-4.6,noseX+4.8,noseY-1)
            .q(noseX+4,noseY+2.7,noseX,noseY+2.9).q(noseX-4,noseY+2.4,noseX-4.9,noseY-0.8).closed,0x252126)
        oval(noseX+0.6,noseY-1.95,1.75,0.74,0x76686b)
    }
}

extension Tabby {
    func greet(_ elapsed: CGFloat, from heading: CGFloat) {
        let turn = min(elapsed,3-elapsed)/0.3
        if turn >= 1 {
            wave(elapsed-0.3)
        } else {
            let delta = CGFloat.pi/2-heading
            let h = heading + atan2(sin(delta),cos(delta))*turn*turn*(3-2*turn)
            draw(h,running:false,phase:0,age:0,bounce:0,dash:0)
        }
    }

    // Both hind feet stay planted as Pie rocks back and lifts his forepaws.
    func wave(_ time: CGFloat) {
        g.saveGState()
        defer { g.restoreGState() }
        g.setLineCap(.round)
        g.setLineJoin(.round)
        func ease(_ a:CGFloat,_ b:CGFloat) -> CGFloat {
            let t = min(1,max(0,(time-a)/(b-a)))
            return t*t*(3-2*t)
        }
        let up = ease(0,0.36)-ease(2.03,2.4)
        let beat = 2*CGFloat.pi*3*min(1,max(0,(time-0.36)/1.67))
        let lift = (1-cos(beat))*0.5*up
        let sway = 2.2*sin(beat)*up
        let cx = 50+sway
        let neck = 61-up*15-2*lift
        g.saveGState()
        g.setAlpha(0.18)
        oval(50,87,23,4,ink)
        g.restoreGState()
        let tail = Path(59,76).c(73,84,82,72,77+sin(time*15)*9,64+cos(time*15)*8).path
        stroke(tail,9,ink); stroke(tail,5,fur)
        for d: CGFloat in [-1,1] {
            let x = 50+d*11
            let hip = Path(x,69).q(x+d*4,73,x,84).l(x+d*3,84).path
            stroke(hip,13,ink); stroke(hip,8.5,fur)
        }
        let chest = Path(cx-10,neck-9)
            .c(cx-23,neck+6,40,60,34,69)
            .c(27,84,72,84,66,69)
            .c(60,60,cx+23,neck+6,cx+10,neck-9).closed
        fill(chest,fur,2.5)
        g.saveGState()
        g.addPath(chest); g.clip()
        oval(33,66,6,8,accent)
        oval(68,72,6,5,accent)
        g.restoreGState()
        stroke(Path(46,69).q(50,72,54,69).path,1.4,0xe1d9ce)
        let headY = neck-14+lift*2
        g.saveGState()
        g.translateBy(x:cx,y:headY)
        g.scaleBy(x:0.93,y:0.93)
        terrier(0,0,0.04*sway,0,time>1.25 && time<1.36,
                up*0.11*sin(beat*0.5),0,earLift:0.12*lift,happy:up>0.6)
        g.restoreGState()
        for d:CGFloat in [-1,1] {
            let x = cx+d*(9+up*1.5+lift*7)
            let y = 82-19*up-16*lift
            let arm = Path(cx+d*11,neck+5).q(cx+d*(16+lift*5),neck+13,x,y).path
            stroke(arm,11,ink); stroke(arm,6.8,fur)
            g.saveGState()
            g.translateBy(x:x,y:y)
            g.rotate(by:d*(0.22+lift*0.3))
            oval(0,0,6.6,7,ink); oval(0,0,4.7,5.2,fur)
            if up>0.5 {
                oval(0,1.4,2.6,2,0x73514b)
                for i:CGFloat in [-1,0,1] {
                    oval(i*2.35,-2.2+abs(i)*0.5,0.95,1.1,0x73514b)
                }
            }
            g.restoreGState()
        }
    }

    // The ball is centered at the pointer hotspot, including during compression.
    func tennisBall(at p:CGPoint, radius r:CGFloat, spin:CGFloat, squash:CGFloat) {
        g.saveGState()
        defer { g.restoreGState() }
        g.translateBy(x:p.x,y:p.y)
        g.scaleBy(x:r*(1+0.12*squash),y:r*(1-0.20*squash))
        oval(0,0,1.03,1.03,0x364126)
        g.addEllipse(in:CGRect(x:-0.90,y:-0.90,width:1.8,height:1.8))
        g.clip()
        let gradient = CGGradient(colorsSpace:nil,colors:[rgb(0xfcff95),rgb(0xc9ed35),rgb(0x75af0f)] as CFArray,
                                  locations:[0,0.62,1])!
        let light = CGPoint(x:-0.36,y:-0.42)
        g.drawRadialGradient(gradient,startCenter:light,startRadius:0,endCenter:light,endRadius:1.44,
                             options:.drawsAfterEndLocation)
        g.rotate(by:spin)
        for d: CGFloat in [-1,1] {
            stroke(Path(-0.61,d).c(-0.65,-d*0.06,0.65,-d*0.06,0.61,d).path,0.15,0xffffef)
        }
    }
}
