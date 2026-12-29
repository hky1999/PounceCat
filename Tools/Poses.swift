import AppKit
@main struct Sheet {
 static func main() throws {
 let c=CGContext(data:nil,width:1120,height:560,bitsPerComponent:8,bytesPerRow:0,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
 c.translateBy(x:0,y:560); c.scaleBy(x:1.4,y:-1.4)
 c.setFillColor(rgb(0xf5f5fa));c.fill(CGRect(x:0,y:0,width:800,height:400))
 for i in 0..<32 {
 c.saveGState(); c.translateBy(x:CGFloat(i%8)*100,y:CGFloat(i/8)*100)
 if i>=24 { Tabby(g:c).rest(sleep:i>=28,phase:CGFloat(i),lean:sin(CGFloat(i))) } else {
 Tabby(g:c).draw(CGFloat(i%8)*CGFloat.pi/4,running:i>7,phase:1.57,age:0,bounce:i<8 ? 0:1,dash:i>=16 ? 1:0)
 }
 c.restoreGState()
 }
 try NSBitmapImageRep(cgImage:c.makeImage()!).representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"Poses.png"))
 }
}
