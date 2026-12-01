import AppKit

@main
struct BrandRenderer {
    static func main() throws {
        let destination = CommandLine.arguments[1]
        let size = 1024
        let context = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8,
                                bytesPerRow: size * 4, space: CGColorSpaceCreateDeviceRGB(),
                                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        context.setFillColor(CGColor(gray: 0.055, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: size, height: size))
        context.translateBy(x: 0, y: 1024); context.scaleBy(x: 1, y: -1)
        context.setFillColor(CGColor(red: 1, green: 0.353, blue: 0.078, alpha: 1))
        for rect in TactMarkGeometry.bars(in: CGRect(x: 212, y: 212, width: 600, height: 600)) {
            context.addPath(TactMarkGeometry.path(in: rect)); context.fillPath()
        }
        let image = NSBitmapImageRep(cgImage: context.makeImage()!)
        try image.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: destination))
    }
}
