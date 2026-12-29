import AppKit

@main struct Sheet {
    static func main() throws {
        let c = CGContext(data:nil,width:1120,height:700,bitsPerComponent:8,bytesPerRow:0,
                          space:CGColorSpace(name:CGColorSpace.sRGB)!,
                          bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
        c.translateBy(x:0,y:700)
        c.scaleBy(x:1.4,y:-1.4)
        for coat in Coat.allCases {
            c.setFillColor(rgb([0xf1f3fa,0xffecd6,0xfff4dc,0xe0eef1,0xe3f1e4][coat.rawValue]))
            c.fill(CGRect(x:0,y:coat.rawValue*100,width:800,height:100))
            for col in 0..<8 {
                c.saveGState()
                c.translateBy(x:CGFloat(col)*100,y:CGFloat(coat.rawValue)*100)
                let pet = Tabby(g:c,coat:coat)
                if coat == .pie && col == 5 { pet.wave(0.62) } else if col < 5 {
                    pet.draw(CGFloat(col)*CGFloat.pi/4,running:col != 2,phase:0.9,
                             age:0,bounce:col == 0 ? 1:0,dash:col == 4 ? 1:0)
                } else {
                    pet.rest(sleep:col==7,phase:col == 5 ? 1:5,lean:0.2)
                }
                c.restoreGState()
            }
        }
        try NSBitmapImageRep(cgImage:c.makeImage()!).representation(using:.png,properties:[:])!
            .write(to:URL(fileURLWithPath:"Poses.png"))
    }
}
