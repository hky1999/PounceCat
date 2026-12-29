import AppKit

struct Chase {
    private(set) var center = CGPoint.zero
    private(set) var pose = Pose.sit
    private(set) var phase: CGFloat = 0
    private(set) var idle: CGFloat = 0
    private(set) var look: CGFloat = 0
    private(set) var right = true
    private var previous: CGPoint?
    private var bounds = CGRect.zero
    private var lastMovement: TimeInterval = 0
    private var active = false

    mutating func step(mouse: CGPoint, screen: CGRect, now: TimeInterval, dt: CGFloat,
                       size: CGFloat, distance: CGFloat, speed: CGFloat) {
        let safe = screen.insetBy(dx:size/2,dy:size/2)
        let gap = size * distance
        let start = previous == nil || bounds != screen
        if start || mouse != previous {
            lastMovement = now
            previous = mouse
        }
        bounds = screen
        let dx = mouse.x-center.x
        if start || dx > size*0.15 { right = true }
        else if dx < -size*0.15 { right = false }
        if mouse.x < safe.minX + gap*0.75 { right = false }
        else if mouse.x > safe.maxX - gap*0.75 { right = true }

        var tx = min(safe.maxX,max(safe.minX,mouse.x + (right ? -gap : gap)))
        // Let an approaching pointer pass before starting a run in the other direction.
        // After a short stop, make space again so the cat never rests on the pointer.
        if !start && now-lastMovement < 0.16 && (right ? tx < center.x : tx > center.x) {
            tx = center.x
        }
        let ty = min(safe.maxY,max(safe.minY,mouse.y - size*0.42))
        if start {
            center = CGPoint(x:tx,y:ty)
            active = true
            idle = 0
        }
        let error = hypot(tx-center.x,ty-center.y)
        let fraction = 1 - exp(-speed * dt)
        if error < 0.5 { center = CGPoint(x:tx,y:ty) }
        else {
            center.x += (tx-center.x)*fraction
            center.y += (ty-center.y)*fraction
        }
        center.x = min(safe.maxX,max(safe.minX,center.x))
        center.y = min(safe.maxY,max(safe.minY,center.y))
        look = min(1,max(-1,(center.y-mouse.y)/size*1.6))
        if error > size*0.12 {
            phase += dt * min(35,12 + error*speed/size)
            active = true
            pose = .run
            idle = 0
        } else if active && now-lastMovement > 0.075 {
            if pose != .reach { idle = 0 }
            idle += dt
            phase = idle*2*CGFloat.pi/0.42
            pose = .reach
            if idle >= 0.42 { active = false; idle = 0; pose = .sit }
        } else {
            idle += dt
            pose = now-lastMovement > 7 ? .sleep : .sit
        }
    }
}
