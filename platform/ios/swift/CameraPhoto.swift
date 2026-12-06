// Copyright © The Daybrite Project
// SPDX-License-Identifier: MPL-2.0

import Foundation
import ImageIO
import UniformTypeIdentifiers

/// Bake the camera's EXIF orientation into the JPEG at the sensor's pixel dimensions.
func capturedJPEG(_ raw: Data) -> (data: Data, width: Int, height: Int)? {
    guard let source = CGImageSourceCreateWithData(raw as CFData, [kCGImageSourceShouldCache: false] as CFDictionary),
          let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
          let width = properties[kCGImagePropertyPixelWidth] as? Int,
          let height = properties[kCGImagePropertyPixelHeight] as? Int else { return nil }

    let orientation = properties[kCGImagePropertyOrientation] as? Int ?? 1
    if orientation == 1, CGImageSourceGetType(source) as String? == UTType.jpeg.identifier {
        return (raw, width, height)
    }

    // Use the full image even when the camera supplies an embedded preview. Image I/O
    // applies rotation and mirroring in pixels, independent of the phone's display scale.
    let options: [CFString: Any] = [
        kCGImageSourceCreateThumbnailFromImageAlways: true,
        kCGImageSourceCreateThumbnailWithTransform: true,
        kCGImageSourceThumbnailMaxPixelSize: max(width, height),
    ]
    let data = NSMutableData()
    guard let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary),
          let destination = CGImageDestinationCreateWithData(data, UTType.jpeg.identifier as CFString, 1, nil)
    else { return nil }
    CGImageDestinationAddImage(destination, image, [kCGImageDestinationLossyCompressionQuality: 0.92] as CFDictionary)
    guard CGImageDestinationFinalize(destination) else { return nil }
    return (data as Data, image.width, image.height)
}
