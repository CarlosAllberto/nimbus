import CoreGraphics
import Foundation

/// Scales an image so one side is exactly `pixels`, keeping the aspect ratio
/// (upscaling allowed). EXIF rotation is applied first. JPEG and WebP keep
/// their format; everything else becomes PNG.
enum ImageResizer {
    enum Axis: String, Sendable, CaseIterable {
        case width, height
    }

    static let defaultPixels = 240
    static let maxSide = 16384

    static func run(input: URL, axis: Axis, pixels: Int) async throws -> URL {
        let source = try EngineIO.imageSource(input)
        let image = try EngineIO.decodeOriented(source, maxWidth: .max)
        try Task.checkCancellation()

        let target = max(1, pixels)
        let scale = Double(target) / Double(axis == .width ? image.width : image.height)
        let width = axis == .width ? target : max(1, Int((Double(image.width) * scale).rounded()))
        let height = axis == .height ? target : max(1, Int((Double(image.height) * scale).rounded()))

        // A typo like 240000 or a sliver of an image would allocate gigabytes.
        guard width <= maxSide, height <= maxSide else {
            throw EngineError.encodingFailed(String(localized: "The result would be larger than \(maxSide) pixels.", bundle: .l10n))
        }
        let context = try EngineIO.makeContext(width: width, height: height)
        context.interpolationQuality = .high
        context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
        guard let resized = context.makeImage() else {
            throw EngineError.encodingFailed(String(localized: "Could not resize the image.", bundle: .l10n))
        }

        switch EngineIO.imageType(source) {
        case .jpeg?: return try EngineIO.write(try EngineIO.encode(resized, as: .jpeg, quality: 0.9), for: input, ext: "jpg")
        case .webP?: return try EngineIO.write(try WebPCodec.encode(resized, lossless: false, quality: 90, method: 4), for: input, ext: "webp")
        default: return try EngineIO.write(try EngineIO.encode(resized, as: .png), for: input, ext: "png")
        }
    }
}
