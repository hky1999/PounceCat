import AppKit

// Timing in seconds. A short click always completes the landing.
// A held button waits at the contact pose before playing the recovery.
struct Pounce {
    let time: CGFloat
    var active: Bool { time >= 0 && time < 0.58 }
    private func progress(_ a:CGFloat,_ b:CGFloat) -> CGFloat {
        let u = min(1,max(0,(time-a)/(b-a)))
        return u*u*(3-2*u)
    }
    var crouch: CGFloat { progress(0,0.065)-progress(0.065,0.13) }
    var air: CGFloat { sin(.pi*min(1,max(0,(time-0.065)/0.205))) }
    var landing: CGFloat { progress(0.185,0.27)-progress(0.36,0.58) }
    var extend: CGFloat { progress(0.06,0.215)-progress(0.36,0.58) }
    var rebound: CGFloat { sin(.pi*min(1,max(0,(time-0.36)/0.22))) }
    var advance: CGFloat { progress(0.065,0.27)-progress(0.36,0.58) }

    // Four real limbs share the same projection. This also defines the contact
    // point used to place the entire window relative to the mouse hotspot.
    static func toe(_ h:CGFloat,front:Bool,near:Bool) -> CGPoint {
        let side = abs(cos(h)), z = sin(h), d:CGFloat = near ? 1:-1
        if front && near {
            // Only this paw lands on the pointer. Its mate stays under the chest.
            return CGPoint(x:50+side*39-z*6.7,y:77+7*z+side*3)
        }
        if front {
            return CGPoint(x:50+side*10+z*9,y:76+4*z)
        }
        return CGPoint(x:50-side*(near ? 22:17)-z*d*8,
                       y:76-5*z+d*side*2)
    }

    func position(start:CGPoint,rest:CGPoint,target:CGPoint,size:CGFloat,angle:CGFloat) -> CGPoint {
        let paw = Self.toe(angle,front:true,near:true)
        let x = target.x - (paw.x-50)*size*0.01*(cos(angle)<0 ? -1:1)
        let y = target.y + (paw.y-50)*size*0.01
        let base = time < 0.36 ? start:rest
        return CGPoint(x:base.x+(x-base.x)*advance,
                       y:base.y+(y-base.y)*advance+size*0.18*air)
    }
}
