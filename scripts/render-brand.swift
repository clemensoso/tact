import AppKit

// Vector-built brand asset. No external fonts or image dependencies.
let destination = CommandLine.arguments[1]
let size = 1024
let colorSpace = CGColorSpaceCreateDeviceRGB()
let context = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8,
                        bytesPerRow: size * 4, space: colorSpace,
                        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
context.setFillColor(CGColor(red: 0.065, green: 0.075, blue: 0.071, alpha: 1))
context.fill(CGRect(x: 0, y: 0, width: size, height: size))
context.setFillColor(CGColor(red: 1, green: 0.353, blue: 0.078, alpha: 1))
let heights: [CGFloat] = [180, 330, 490, 330, 180]
for (index, height) in heights.enumerated() {
    let x = CGFloat(258 + index * 106)
    let rect = CGRect(x: x, y: (1024 - height) / 2, width: 84, height: height)
    context.addPath(CGPath(roundedRect: rect, cornerWidth: 42, cornerHeight: 42, transform: nil))
    context.fillPath()
}
let image = NSBitmapImageRep(cgImage: context.makeImage()!)
try image.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: destination))
