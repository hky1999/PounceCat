import AppKit
import ImageIO

@main struct Preview {
    static func main() {
        let url = URL(fileURLWithPath:"Preview.gif")
        let output = CGImageDestinationCreateWithURL(url as CFURL,"com.compuserve.gif" as CFString,175,nil)!
        CGImageDestinationSetProperties(output,[kCGImagePropertyGIFDictionary:[kCGImagePropertyGIFLoopCount:0]] as CFDictionary)
        let rect = CGRect(x:0,y:0,width:600,height:300)
        var cat = Trail()
        for i in -175..<175 {
            autoreleasepool {
                let t = CGFloat((i+175)%175)/25
                let keys: [(CGFloat,CGFloat,CGFloat)] = [
                    (0,180,138),(0.25,180,138),(1.85,320,138),(2.57,536,145),
                    (3.24,536,145),(3.66,76,120),(4.05,76,120),(4.55,76,263),
                    (4.9,76,263),(5.4,76,100),(5.78,76,100),(6.45,180,138),(7,180,138)]
                let n = keys.firstIndex { $0.0 > t }!
                let p = keys[n-1], q = keys[n]
                let u = (t-p.0)/(q.0-p.0)
                let x = p.1+(q.1-p.1)*u
                let y = p.2+(q.2-p.2)*u
                let pointer = CGPoint(x:x,y:y)
                cat.step(mouse:pointer,screen:rect,now:CGFloat(i+175)/25,dt:0.04,size:94,distance:0.57,speed:7.5)
                guard i>=0 else { return }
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
                Tabby(g:c).draw(cat.heading,running:cat.moving,phase:cat.phase,age:cat.age,bounce:cat.bounce,dash:cat.dash,gaze:cat.gaze,tailAngle:cat.tailAngle)
                c.restoreGState()
                c.translateBy(x:x,y:300-y)
                c.setFillColor(rgb(0x302734))
                c.fillEllipse(in:CGRect(x:-5,y:-5,width:10,height:10))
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
