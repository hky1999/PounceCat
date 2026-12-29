import AppKit
import ImageIO

@main struct Art {
    static func render(_ w:Int,_ h:Int,_ draw:(CGContext)->Void) -> CGImage {
        let c = CGContext(data:nil,width:w,height:h,bitsPerComponent:8,bytesPerRow:0,
                          space:CGColorSpace(name:CGColorSpace.sRGB)!,bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
        c.translateBy(x:0,y:CGFloat(h))
        c.scaleBy(x:1,y:-1)
        draw(c)
        return c.makeImage()!
    }
    static func png(_ image:CGImage,_ path:String) throws {
        try NSBitmapImageRep(cgImage:image).representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:path))
    }
    static func main() throws {
        for n in [16,32,128,256,512] {
            for density in [1,2] {
                let size = n*density, ratio = CGFloat(size)/100
                let icon = render(size,size) { c in
                    c.scaleBy(x:ratio,y:ratio)
                    let tile = CGPath(roundedRect:CGRect(x:9,y:9,width:82,height:82),cornerWidth:19,cornerHeight:19,transform:nil)
                    c.saveGState()
                    c.setShadow(offset:CGSize(width:0,height:-1),blur:ratio*2,color:rgb(0x382835,0.35))
                    c.setFillColor(rgb(0xffb481))
                    c.addPath(tile); c.fillPath()
                    c.restoreGState()
                    c.addPath(tile); c.clip()
                    let gradient = CGGradient(colorsSpace:nil,colors:[rgb(0xffdc85),rgb(0xf97663)] as CFArray,locations:[0,1])!
                    c.drawLinearGradient(gradient,start:CGPoint(x:40,y:9),end:CGPoint(x:55,y:91),options:[])
                    Kitten(g:c,coat:.calico).head(49,57,-0.13,closed:false,gaze:0.55)
                    c.setLineJoin(.round)
                    c.move(to:CGPoint(x:73,y:13)); c.addLine(to:CGPoint(x:68,y:37)); c.addLine(to:CGPoint(x:77,y:32))
                    c.addLine(to:CGPoint(x:86,y:32)); c.closePath()
                    c.setFillColor(rgb(0x382835)); c.setStrokeColor(rgb(0xffffff)); c.setLineWidth(2.5); c.drawPath(using: .fillStroke)
                }
                try png(icon,"build/PounceCat.iconset/icon_\(n)x\(n)\(density == 2 ? "@2x" : "").png")
            }
        }
        let sheet = render(800,480) { c in
            for row in 0..<3 {
                c.setFillColor(rgb([0xfff1d6,0x273148,0xdaecea][row]))
                c.fill(CGRect(x:0,y:row*160,width:800,height:160))
                for (i,pose) in [Pose.run,.reach,.sit,.sleep].enumerated() {
                    c.saveGState()
                    c.translateBy(x:CGFloat(200*i+20),y:CGFloat(160*row))
                    c.scaleBy(x:1.6,y:1.6)
                    Kitten(g:c,coat:Coat(rawValue:row)!).draw(pose,phase:1.35,idle:1,right:true,look:-0.65)
                    c.restoreGState()
                }
            }
        }
        try png(sheet,"build/poses.png")
    }
}
