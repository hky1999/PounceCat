import AppKit
import ImageIO

@main struct Tap {
    static func main() {
        let url = URL(fileURLWithPath:"Pounce.gif")
        let out = CGImageDestinationCreateWithURL(url as CFURL,"com.compuserve.gif" as CFString,80,nil)!
        CGImageDestinationSetProperties(out,[kCGImagePropertyGIFDictionary:[kCGImagePropertyGIFLoopCount:0]] as CFDictionary)
        for i in 0..<80 {
            autoreleasepool {
                let c = CGContext(data:nil,width:640,height:224,bitsPerComponent:8,bytesPerRow:0,
                                  space:CGColorSpace(name:CGColorSpace.sRGB)!,
                                  bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
                c.translateBy(x:0,y:224); c.scaleBy(x:1,y:-1)
                for j in 0..<2 {
                    c.saveGState()
                    c.translateBy(x:CGFloat(j*320),y:0)
                    c.setFillColor(rgb(j==0 ? 0xf1f3fa:0xe3f1e4))
                    c.fill(CGRect(x:0,y:0,width:320,height:224))
                    let t = (CGFloat(i)-CGFloat(10+j*7))*0.02
                    let jump = Pounce(time:t>0.36 ? max(0.36,t-0.43):t)
                    let start = CGPoint(x:104,y:102)
                    let point = CGPoint(x:243,y:61)
                    let center = jump.position(start:start,rest:start,target:point,size:152,angle:0)
                    let pet = Tabby(g:c,coat:j==0 ? .calico:.pie)
                    if j == 0 { pet.oval(point.x,224-point.y,5,5,0x2a2631) }
                    c.saveGState()
                    c.translateBy(x:center.x-76,y:224-center.y-76)
                    c.scaleBy(x:1.52,y:1.52)
                    pet.draw(0,running:false,phase:0,age:0,bounce:0,dash:0,leap:jump)
                    c.restoreGState()
                    c.translateBy(x:point.x,y:224-point.y)
                    if j == 1 {
                        pet.tennisBall(at:.zero,radius:15,spin:0.45,squash:jump.landing-jump.rebound*0.35)
                    }
                    c.addLines(between:[.zero,CGPoint(x:0,y:26),CGPoint(x:7,y:20),CGPoint(x:12,y:31),
                                        CGPoint(x:18,y:28),CGPoint(x:13,y:18),CGPoint(x:23,y:18)])
                    c.closePath()
                    c.setLineWidth(2.4); c.setLineJoin(.round)
                    c.setStrokeColor(rgb(0xffffff)); c.setFillColor(rgb(0x2a2631))
                    c.drawPath(using:.fillStroke)
                    c.restoreGState()
                }
                CGImageDestinationAddImage(out,c.makeImage()!,[kCGImagePropertyGIFDictionary:[kCGImagePropertyGIFDelayTime:0.03]] as CFDictionary)
            }
        }
        precondition(CGImageDestinationFinalize(out))
    }
}
