import AppKit

extension Tabby {
    // Chestnut mask with a narrow white stop that widens into a white muzzle.
    func terrier(_ x:CGFloat, _ y:CGFloat, _ yaw:CGFloat, _ back:CGFloat, _ blink:Bool,
                 _ tilt:CGFloat, _ dash:CGFloat) {
        g.saveGState()
        defer { g.restoreGState() }
        g.translateBy(x:x,y:y)
        g.rotate(by:tilt)
        let tan = 0xc17c40
        let edge = 0x693d28
        // Tapered, upright ears with rounded tips. The lower ear splays outward.
        for d:CGFloat in [-1,1] {
            g.saveGState()
            g.translateBy(x:d*11-yaw*4,y:-9)
            g.scaleBy(x:d*(1-0.28*d*yaw),y:1)
            g.rotate(by:0.25+0.12*dash-0.095*d+tilt*d*0.45)
            let ear = Path(-6,2).c(-6,-6,-1,-15,7,-19).q(11,-21,11,-16)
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
        let noseX = side*22.5
        let noseY = 11.7-5.5*side
        let chinY = 19.6-4.7*side-3*back
        let tipX = 12+15*side+4*back
        let cheek = 13+3*side
        let outline = Path(-18,-3)
            .c(-18,-21,14,-22,17,-6)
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
        let blaze = Path(mid*0.62-1,-18).q(mid*0.7+2,-11,mid-2.3,-11)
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
            let eye = s*13+d*(8.6-3.7*s) + back*12
            if eye > 15 || (d>0 && s>0.72) {continue}
            if blink {
                stroke(Path(eye-3,1).q(eye,4,eye+3,1).path,2.4,ink)
            } else {
                oval(eye,0,4.7,5.2,edge)
                oval(eye,0.4,4,4.45,0x221e22)
                oval(eye+1,-1,1.42,1.55,0xffffff)
                oval(eye-1.2,2.6,0.65,0.65,0xb29078)
            }
        }
        let lipX = noseX-2.2*side
        let lipY = noseY+4.35
        let corner = lipX-5-4*side
        let mouth = Path(corner,lipY-1.5).q(lipX-3,lipY+1,lipX,lipY)
            .q(lipX+2,lipY+0.7-side,lipX+4.7-2.8*side,lipY-1.5+0.5*side)
        if dash > 0.4 && !blink {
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
