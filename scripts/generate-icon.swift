import CoreGraphics
import ImageIO
import Foundation
import UniformTypeIdentifiers
let canvas = CGContext(data:nil,width:1024,height:1024,bitsPerComponent:8,bytesPerRow:4096,space:CGColorSpace(name:CGColorSpace.sRGB)!,bitmapInfo:CGImageAlphaInfo.noneSkipLast.rawValue)!
canvas.setFillColor(red:0.035,green:0.04,blue:0.04,alpha:1)
canvas.fill(CGRect(x:0,y:0,width:1024,height:1024))
canvas.setFillColor(red:0.99,green:0.57,blue:0.22,alpha:1)
for rect in [CGRect(x:210,y:475,width:604,height:75),CGRect(x:220,y:310,width:155,height:405),CGRect(x:650,y:310,width:155,height:405)] {canvas.addPath(CGPath(roundedRect:rect,cornerWidth:35,cornerHeight:35,transform:nil));canvas.fillPath()}
let output=URL(fileURLWithPath:"App/Assets.xcassets/AppIcon.appiconset/icon.png")
let writer=CGImageDestinationCreateWithURL(output as CFURL,UTType.png.identifier as CFString,1,nil)!
CGImageDestinationAddImage(writer,canvas.makeImage()!,nil)
precondition(CGImageDestinationFinalize(writer))
