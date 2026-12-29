import AppKit

// Windows sheet: 48 samples per turn for idle and each gait, sleep, pet.
@main struct Sprites {
    static func main() throws {
        let n = 96, w = 12*n, h = 194*n
        let c = CGContext(data:nil,width:w,height:h,bitsPerComponent:8,bytesPerRow:0,
                          space:CGColorSpace(name:CGColorSpace.sRGB)!,
                          bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
        c.translateBy(x:0,y:CGFloat(h))
        c.scaleBy(x:0.96,y:-0.96)
        let cat = Tabby(g:c)
        for row in 0..<194 {
            for col in 0..<12 {
                c.saveGState()
                c.translateBy(x:CGFloat(col*100),y:CGFloat(row*100))
                c.clip(to:CGRect(x:0,y:0,width:100,height:100))
                let phase = CGFloat(col)*CGFloat.pi/6
                if row >= 192 {
                    cat.rest(sleep:row == 192,phase:phase,lean:sin(phase))
                } else {
                    cat.draw(CGFloat(row%48)*CGFloat.pi/24,running:row>=48,phase:phase,age:col == 11 ? 3.15:phase/2,
                             bounce:row>=96 ? 1:0,dash:row>=144 ? 1:0)
                }
                c.restoreGState()
            }
        }
        try NSBitmapImageRep(cgImage:c.makeImage()!).representation(using:.png,properties:[:])!
            .write(to:URL(fileURLWithPath:"Windows/cats.png"))
    }
}
