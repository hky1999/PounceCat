import AppKit

// Windows sheet: 48 samples per turn for idle and each gait, sleep, pet.
@main struct Sprites {
    static func main() throws {
        for coat in Coat.allCases where CommandLine.arguments.count == 1 || CommandLine.arguments[1] == String(coat.rawValue) {
            try autoreleasepool { try sheet(coat) }
        }
    }
    static func sheet(_ coat:Coat) throws {
        let rows = coat == .pie ? 280 : 274
        let n = 96, w = 12*n, h = rows*n
        let c = CGContext(data:nil,width:w,height:h,bitsPerComponent:8,bytesPerRow:0,
                          space:CGColorSpace(name:CGColorSpace.sRGB)!,
                          bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
        c.translateBy(x:0,y:CGFloat(h))
        c.scaleBy(x:0.96,y:-0.96)
        let cat = Tabby(g:c,coat:coat)
        for row in 0..<rows {
            for col in 0..<12 {
                c.saveGState()
                c.translateBy(x:CGFloat(col*100),y:CGFloat(row*100))
                c.clip(to:CGRect(x:0,y:0,width:100,height:100))
                let phase = CGFloat(col)*CGFloat.pi/6
                if row >= 274 {
                    cat.wave(CGFloat((row-274)*12+col)/30)
                } else if row >= 226 {
                    let times:[CGFloat] = [0,0.05,0.08,0.11,0.15,0.18,0.215,coat == .pie ? 0.255 : 0.24,0.32,0.42,0.48,0.54]
                    cat.draw(CGFloat(row-226)*CGFloat.pi/24,running:false,phase:0,age:0,
                             bounce:0,dash:0,leap:Pounce(time:times[col]))
                } else if row >= 193 {
                    // Three lean directions, each with a 12-frame roll and a 120-frame loop.
                    let clip = row-193
                    let frame = (clip%11)*12+col
                    cat.rest(sleep:false,phase:CGFloat(max(0,frame-12))/15,
                             lean:CGFloat(clip/11-1),entry:min(1,CGFloat(frame)/12))
                } else if row == 192 {
                    cat.rest(sleep:true,phase:phase,lean:0)
                } else {
                    cat.draw(CGFloat(row%48)*CGFloat.pi/24,running:row>=48,phase:phase,age:col == 11 ? 3.15:phase/2,
                             bounce:row>=96 ? 1:0,dash:row>=144 ? 1:0)
                }
                c.restoreGState()
            }
        }
        let file = ["cats","calico","ginger","silver","pie"][coat.rawValue]
        try NSBitmapImageRep(cgImage:c.makeImage()!).representation(using:.png,properties:[:])!
            .write(to:URL(fileURLWithPath:"Windows/\(file).png"))
    }
}
