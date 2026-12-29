import AppKit

@main struct Tests {
    static func main() {
        var greeting = Touch()
        greeting.update(mouse:.zero,center:CGPoint(x:80,y:0),size:60,now:10,dt:0.02)
        precondition(greeting.waveTime(at:11.99,requested:nil) == nil)
        precondition(greeting.waveTime(at:12,requested:nil) == 0)
        precondition(greeting.waveTime(at:15,requested:nil) == nil)
        greeting.update(mouse:CGPoint(x:80,y:0),center:CGPoint(x:80,y:0),size:60,now:16,dt:0.02)
        precondition(greeting.waveTime(at:18,requested:nil) == nil)
        precondition(greeting.waveTime(at:18,requested:17) == 1)
        var press = Press()
        press.step(1,mouse:.zero,now:0)
        press.step(1,mouse:.zero,now:0.29)
        precondition(press.reach>0.99)
        press.step(0,mouse:.zero,now:1)
        press.step(0,mouse:.zero,now:1.3)
        precondition(!press.active)
        press.step(2,mouse:.zero,now:2)
        precondition(press.active && press.toss == 0)
        press.step(0,mouse:.zero,now:3)
        precondition(!press.active)
        for k in -4...28 {
            let angle = CGFloat(k)*CGFloat.pi/24
            let point = CGPoint(x:246,y:379)
            let pose = Pounce(time:0.29)
            let c = pose.position(start:.zero,rest:.zero,target:point,size:100,angle:angle)
            let toe = Pounce.toe(angle,front:true,near:true)
            let dx = (toe.x-50)*(cos(angle)<0 ? -1:1)
            precondition(abs(c.x+dx-point.x)<0.01 && abs(c.y-toe.y+50-point.y)<0.01)
        }
        press.step(1,mouse:CGPoint(x:150,y:80),now:5)
        press.step(0,mouse:CGPoint(x:150,y:80),now:5.03)
        press.step(0,mouse:.zero,now:5.3)
        precondition(press.leap.landing == 1 && press.point.x == 150)
        print("Quick tap, held click, release and projected paw contact passed")
        var count = 0
        var cat = Chase()
        var t = 0.0
        for size: CGFloat in [42,60,88] {
            for speed: CGFloat in [4.2,7.5,12] {
                for distance: CGFloat in [0.69,0.96,1.55] {
                    for frame in [CGRect(x:0,y:0,width:1440,height:900),CGRect(x:-1920,y:-180,width:1920,height:1080)] {
                        let points = [CGPoint(x:frame.midX,y:frame.midY),CGPoint(x:frame.minX,y:frame.minY),
                                      CGPoint(x:frame.minX,y:frame.maxY-1), CGPoint(x:frame.maxX-1,y:frame.maxY-1),
                                      CGPoint(x:frame.maxX-1,y:frame.minY),CGPoint(x:frame.midX,y:frame.midY)]
                        for (j,point) in points.enumerated() {
                            var reach = false, run = false, sit = false
                            var last = CGFloat.infinity
                            for i in 0...500 {
                                t += 1/60.0
                                cat.step(mouse:point,screen:frame,now:t,dt:1/60.0,size:size,distance:distance,speed:speed)
                                let c = cat.center
                                precondition(frame.contains(CGRect(x:c.x-size/2,y:c.y-size/2,width:size,height:size)))
                                let gap = hypot(point.x-c.x,point.y-c.y)
                                if i == 0 { last = gap }
                                if cat.pose == .reach { reach = true }
                                if cat.pose == .run { run = true }
                                if cat.pose == .sit { sit = true }
                                if i == 500 {
                                    precondition(cat.pose == .sleep && gap >= size*0.65 && gap <= size*1.7)
                                    precondition(j == 0 || (run && last > gap))
                                    precondition(reach && sit)
                                }
                                count += 1
                            }
                        }
                    }
                }
            }
        }
        let rect = CGRect(x:0,y:0,width:1400,height:900)
        var turns = 0
        for i in 0...720 {
            let x = 1000 - abs(360-i)*2
            let facing = cat.right
            t += 1/60.0
            cat.step(mouse:CGPoint(x:x,y:480),screen:rect,now:t,dt:1/60.0,size:60,distance:0.96,speed:7.5)
            if i > 0 && cat.right != facing { turns += 1 }
        }
        precondition(turns == 1 && !cat.right)
        var trail = Trail()
        var directions = Set<Int>()
        for i in 0...720 {
            let theta = CGFloat(i)*CGFloat.pi/360
            let pt = CGPoint(x:700+cos(theta)*310,y:450+sin(theta)*310)
            trail.step(mouse:pt,screen:rect,now:Double(i)/60,dt:1/60,size:60,distance:0.57,speed:7.5)
            directions.insert(Int((trail.heading*180 / .pi).rounded()))
        }
        precondition(directions.count > 300)
        for i in 721...900 {
            trail.step(mouse:CGPoint(x:1010,y:450),screen:rect,now:Double(i)/60,dt:1/60,size:60,distance:0.57,speed:7.5)
        }
        precondition(!trail.moving && trail.age > 1)
        for i in 901...1250 {
            let pt = CGPoint(x:i < 1050 ? 0 : 1399, y:i < 1050 ? 0 : 899)
            trail.step(mouse:pt,screen:rect,now:Double(i)/60,dt:1/60,size:88,distance:0.57,speed:7.5)
            precondition(rect.contains(CGRect(x:trail.center.x-44,y:trail.center.y-44,width:88,height:88)))
        }
        for (velocity,expected) in [(80.0,Gait.walk),(330.0,.trot),(990.0,.sprint)] {
            var run = Trail()
            for i in 0...50 {
                let pt = CGPoint(x:260+velocity*Double(i)/60,y:300)
                run.step(mouse:pt,screen:rect,now:Double(i)/60,dt:1/60,size:60,distance:0.57,speed:7.5)
            }
            print(velocity,run.gait,run.bounce,run.dash)
            precondition(run.gait == expected && run.moving)
            for i in 51...140 {
                run.step(mouse:CGPoint(x:260+velocity*50/60,y:300),screen:rect,now:Double(i)/60,dt:1/60,size:60,distance:0.57,speed:7.5)
            }
            precondition(!run.moving && run.dash < 0.01)
        }
        var touch = Touch()
        let center = CGPoint(x:300,y:250)
        touch.update(mouse:.zero,center:center,size:60,now:0,dt:0.02)
        for i in 1...100 {
            let mouse = CGPoint(x:300+18*sin(Double(i)*0.2),y:255)
            touch.update(mouse:mouse,center:center,size:60,now:Double(i)*0.02,dt:0.02)
            precondition(touch.inside && !touch.asleep && !touch.lying)
        }
        let end = CGPoint(x:300+18*sin(20.0),y:255)
        touch.update(mouse:end,center:center,size:60,now:3.019,dt:0.02)
        precondition(!touch.lying)
        touch.update(mouse:end,center:center,size:60,now:3.02,dt:0.02)
        precondition(touch.lying)
        touch.update(mouse:end,center:center,size:60,now:9.1,dt:0.02)
        precondition(touch.lying && !touch.asleep)
        touch.update(mouse:.zero,center:center,size:60,now:9.2,dt:0.02)
        precondition(!touch.inside && !touch.asleep)
        touch.update(mouse:.zero,center:center,size:60,now:16.3,dt:0.02)
        precondition(!touch.inside && touch.asleep)
        touch.update(mouse:center,center:center,size:60,now:17,dt:0.02)
        touch.update(mouse:.zero,center:center,size:60,now:19.9,dt:0.02)
        touch.update(mouse:center,center:center,size:60,now:20,dt:0.02)
        precondition(!touch.lying && touch.held == 0)
        print("Pet, sleep and wake transitions passed")
        print("Tabby passes continuous rotation, rest, corners")
        print("OK — \(count) frames, all sizes/speeds/distances, corners, negative coordinates, wake/run/reach/sit/sleep")
    }
}
