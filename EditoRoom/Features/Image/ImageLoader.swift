import EditoRoomCore
import ImageIO
import UIKit

/// 사진을 화면 크기에 맞게 줄여 읽어요(큰 사진도 메모리를 덜 써요).
enum ImageLoader {
    private static let cache: NSCache<NSString, UIImage> = {
        let cache = NSCache<NSString, UIImage>()
        cache.totalCostLimit = 256 * 1024 * 1024
        return cache
    }()

    static func image(at url: URL, maxPixel: CGFloat) async -> UIImage? {
        let key = "\(url.path)#\(Int(maxPixel))" as NSString
        if let cached = cache.object(forKey: key) { return cached }
        let image = await Task.detached(priority: .userInitiated) { () -> UIImage? in
            ScopedFile.withAccess(url) {
                guard let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
                let options: [CFString: Any] = [
                    kCGImageSourceCreateThumbnailFromImageAlways: true,
                    kCGImageSourceCreateThumbnailWithTransform: true,
                    kCGImageSourceThumbnailMaxPixelSize: maxPixel,
                    kCGImageSourceShouldCacheImmediately: true,
                ]
                guard let cg = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else { return nil }
                return UIImage(cgImage: cg)
            }
        }.value
        if let image {
            cache.setObject(image, forKey: key, cost: Int(image.size.width * image.size.height * 4))
        }
        return image
    }

    struct Info: Equatable {
        var pixelWidth: Int?
        var pixelHeight: Int?
        var fileSize: Int64?
        var takenAt: Date?
        var modifiedAt: Date?
        var camera: String?
    }

    static func info(at url: URL) async -> Info {
        await Task.detached(priority: .utility) {
            ScopedFile.withAccess(url) {
                let attributes = ScopedFile.attributes(of: url)
                var info = Info(fileSize: attributes.size, modifiedAt: attributes.modifiedAt)
                guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
                      let props = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any] else { return info }
                var width = props[kCGImagePropertyPixelWidth] as? Int
                var height = props[kCGImagePropertyPixelHeight] as? Int
                // 세로로 찍은 사진(방향 5~8)은 가로·세로를 바꿔 보여 줘요.
                if let orientation = props[kCGImagePropertyOrientation] as? Int, orientation >= 5 {
                    swap(&width, &height)
                }
                info.pixelWidth = width
                info.pixelHeight = height
                if let exif = props[kCGImagePropertyExifDictionary] as? [CFString: Any],
                   let raw = exif[kCGImagePropertyExifDateTimeOriginal] as? String {
                    let formatter = DateFormatter()
                    formatter.locale = Locale(identifier: "en_US_POSIX")
                    formatter.dateFormat = "yyyy:MM:dd HH:mm:ss"
                    info.takenAt = formatter.date(from: raw)
                }
                if let tiff = props[kCGImagePropertyTIFFDictionary] as? [CFString: Any] {
                    let make = tiff[kCGImagePropertyTIFFMake] as? String
                    let model = tiff[kCGImagePropertyTIFFModel] as? String
                    info.camera = [make, model].compactMap { $0 }.joined(separator: " ").nilIfEmpty
                }
                return info
            }
        }.value
    }
}

private extension String {
    var nilIfEmpty: String? { isEmpty ? nil : self }
}

extension UIImage {
    /// 90도씩 돌린 이미지(원본 파일은 그대로)
    func rotated(quarterTurns: Int) -> UIImage {
        let turns = ((quarterTurns % 4) + 4) % 4
        guard turns != 0, let cg = cgImage else { return self }
        let orientation: UIImage.Orientation = [.up, .right, .down, .left][turns]
        return UIImage(cgImage: cg, scale: scale, orientation: orientation)
    }
}
