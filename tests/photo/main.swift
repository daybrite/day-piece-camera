// Copyright © The Daybrite Project
// SPDX-License-Identifier: MPL-2.0

import Foundation
import ImageIO
import UniformTypeIdentifiers

// Synthetic sensor frame with one white quadrant in its top left corner.
let gray = CGColorSpaceCreateDeviceGray()
func fixture(width: Int, height: Int, orientation: Int) -> Data {
    let ctx = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8,
                        bytesPerRow: width, space: gray, bitmapInfo: CGImageAlphaInfo.none.rawValue)!
    ctx.setFillColor(gray: 0, alpha: 1)
    ctx.fill(CGRect(x: 0, y: 0, width: width, height: height))
    ctx.setFillColor(gray: 1, alpha: 1)
    ctx.fill(CGRect(x: 0, y: height / 2, width: width / 2, height: height / 2))
    let bytes = NSMutableData()
    let dest = CGImageDestinationCreateWithData(bytes, UTType.jpeg.identifier as CFString, 1, nil)!
    CGImageDestinationAddImage(dest, ctx.makeImage()!, [kCGImagePropertyOrientation: orientation] as CFDictionary)
    precondition(CGImageDestinationFinalize(dest))
    return bytes as Data
}

func checkCapture(width: Int, height: Int, orientation: Int, whiteCorner: Int) {
    let input = fixture(width: width, height: height, orientation: orientation)
    let result = capturedJPEG(input)!
    let source = CGImageSourceCreateWithData(result.data as CFData, nil)!
    let image = CGImageSourceCreateImageAtIndex(source, 0, nil)!
    let props = CGImageSourceCopyPropertiesAtIndex(source, 0, nil)! as NSDictionary
    precondition(CGImageSourceGetType(source) as String? == UTType.jpeg.identifier)
    precondition((props[kCGImagePropertyOrientation] as? Int ?? 1) == 1)
    precondition(image.width == (orientation >= 5 ? height : width))
    precondition(image.height == (orientation >= 5 ? width : height))
    precondition(result.width == image.width && result.height == image.height)
    if orientation == 1 { precondition(input == result.data) }

    let sample = CGContext(data: nil, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 1,
                           space: gray, bitmapInfo: CGImageAlphaInfo.none.rawValue)!
    // Top left, top right, bottom left, bottom right in the encoded JPEG.
    for corner in 0..<4 {
        let x = image.width * (corner % 2 == 0 ? 1 : 3) / 4
        let y = image.height * (corner < 2 ? 1 : 3) / 4
        let pixel = image.cropping(to: CGRect(x: x, y: y, width: 1, height: 1))!
        sample.draw(pixel, in: CGRect(x: 0, y: 0, width: 1, height: 1))
        let brightness = sample.data!.load(as: UInt8.self)
        precondition(corner == whiteCorner ? brightness > 240 : brightness < 15, "EXIF orientation \(orientation)")
    }
}

for (index, corner) in [0, 1, 3, 2, 0, 1, 3, 2].enumerated() {
    checkCapture(width: 96, height: 64, orientation: index + 1, whiteCorner: corner)
}
checkCapture(width: 4032, height: 3024, orientation: 6, whiteCorner: 1)
precondition(capturedJPEG(Data()) == nil)
