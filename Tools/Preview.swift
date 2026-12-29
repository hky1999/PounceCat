import AppKit
import ImageIO

@main struct Preview {
    static func main() {
        let coat: Coat = CommandLine.arguments.contains("--pie") ? .pie : .tabby
        let url = URL(fileURLWithPath:coat == .pie ? "Pie.gif":"Preview.gif")
        let frames = coat == .pie ? 605 : 480
        let output = CGImageDestinationCreateWithURL(url as CFURL,"com.compuserve.gif" as CFString,frames,nil)!
        CGImageDestinationSetProperties(output,[kCGImagePropertyGIFDictionary:[kCGImagePropertyGIFLoopCount:0]] as CFDictionary)
        let rect = CGRect(x:0,y:0,width:600,height:300)
        var cat = Trail()
        var touch = Touch()
        var anchor = CGPoint.zero
        for i in 0..<frames {
            autoreleasepool {
                let clock = CGFloat(i)/25
                let t = coat == .pie ? clock-min(5,max(0,clock-4.5)) : clock
                let angle = CGFloat.pi * (1.0 - min(1,t/4.3)*2)
                var x = 300 + cos(angle)*179
                var y = 130 + sin(angle)*82
                if t < 4.55 { anchor = cat.center }
                if t >= 4.6 && t<16.4 {
                    x = anchor.x + 19*sin(t*3)
                    y = anchor.y + 18 + sin(t*5)*6
                }
                if t >= 16.4 {
                    x = 120+min(1,(t-16.4)*1.8)*250
                    y = 120
                }
                let pointer = CGPoint(x:x,y:y)
                let now = clock+(t>17.8 ? 7.0:0)
                touch.update(mouse:pointer,center:cat.center,size:94,now:now,dt:0.04)
                if !touch.inside {
                    cat.step(mouse:pointer,screen:rect,now:now,dt:0.04,size:94,distance:0.57,speed:7.5)
                }
                let c = CGContext(data:nil,width:600,height:300,bitsPerComponent:8,bytesPerRow:0,space:CGColorSpace(name:CGColorSpace.sRGB)!,bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
                c.translateBy(x:0,y:300)
                c.scaleBy(x:1,y:-1)
                c.setFillColor(rgb(0xf1f2f6))
                c.fill(rect)
                c.setFillColor(rgb(0xdddee5))
                for j in 0..<20 {
                    for k in 0..<10 {
                        c.fillEllipse(in:CGRect(x:14+30*j,y:15+30*k,width:2,height:2))
                    }
                }
                c.saveGState()
                c.translateBy(x:cat.center.x-47,y:300-cat.center.y-47)
                c.scaleBy(x:0.94,y:0.94)
                if coat == .pie, let wave = touch.waveTime(at:now,requested:nil) {
                    Tabby(g:c,coat:coat).greet(wave,from:cat.heading)
                } else if touch.lying || touch.asleep {
                    Tabby(g:c,coat:coat).rest(sleep:touch.asleep,phase:touch.asleep ? now*2:touch.phase,lean:touch.lean,entry:touch.entry)
                } else if touch.inside {
                    Tabby(g:c,coat:coat).draw(cat.heading,running:false,phase:0,age:touch.held,bounce:0,dash:0,
                                    gaze:cat.heading+touch.lean*0.2)
                } else {
                    Tabby(g:c,coat:coat).draw(cat.heading,running:cat.moving,phase:cat.phase,age:cat.age,bounce:cat.bounce,dash:cat.dash,gaze:cat.gaze,tailAngle:cat.tailAngle)
                }
                c.restoreGState()
                c.translateBy(x:x,y:300-y)
                c.setFillColor(rgb(0x302734))
                if coat == .pie {
                    Tabby(g:c,coat:coat).tennisBall(at:.zero,radius:10,spin:(x-y*0.7)/11,squash:0)
                    c.scaleBy(x:0.6,y:0.6)
                } else {
                    c.fillEllipse(in:CGRect(x:-5,y:-5,width:10,height:10))
                }
                c.setStrokeColor(rgb(0xffffff))
                c.setLineWidth(2.5)
                c.setLineJoin(.round)
                c.addLines(between:[CGPoint(x:0,y:0),CGPoint(x:0,y:27),CGPoint(x:7,y:20),CGPoint(x:12,y:31),CGPoint(x:18,y:28),CGPoint(x:13,y:18),CGPoint(x:23,y:18)])
                c.closePath()
                c.drawPath(using:.fillStroke)
                CGImageDestinationAddImage(output,c.makeImage()!,[kCGImagePropertyGIFDictionary:[kCGImagePropertyGIFDelayTime:0.04]] as CFDictionary)
            }
        }
        precondition(CGImageDestinationFinalize(output))
    }
}
