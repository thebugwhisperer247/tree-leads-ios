import UIKit

/// Photos live as JPEGs next to leads.json rather than inside it — a few dozen
/// house photos would bloat the JSON badly.
enum PhotoStore {

    private static let cache = NSCache<NSString, UIImage>()

    private static var directory: URL {
        let base = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Photos", isDirectory: true)
        try? FileManager.default.createDirectory(at: base, withIntermediateDirectories: true)
        return base
    }

    static func url(for fileName: String) -> URL {
        directory.appendingPathComponent(fileName)
    }

    /// Writes a downscaled JPEG and returns its file name.
    @discardableResult
    static func save(_ image: UIImage) throws -> String {
        let shrunk = downscale(image, maxDimension: 1600)
        guard let data = shrunk.jpegData(compressionQuality: 0.7) else {
            throw NSError(domain: "PhotoStore", code: 1,
                          userInfo: [NSLocalizedDescriptionKey: "Could not encode the photo."])
        }
        let name = UUID().uuidString + ".jpg"
        try data.write(to: url(for: name), options: .atomic)
        cache.setObject(shrunk, forKey: name as NSString)
        return name
    }

    static func load(_ fileName: String) -> UIImage? {
        if let hit = cache.object(forKey: fileName as NSString) { return hit }
        guard let image = UIImage(contentsOfFile: url(for: fileName).path) else { return nil }
        cache.setObject(image, forKey: fileName as NSString)
        return image
    }

    static func delete(_ fileName: String) {
        cache.removeObject(forKey: fileName as NSString)
        try? FileManager.default.removeItem(at: url(for: fileName))
    }

    /// A 12 MP phone photo is far more than a lead list needs.
    private static func downscale(_ image: UIImage, maxDimension: CGFloat) -> UIImage {
        let longest = max(image.size.width, image.size.height)
        guard longest > maxDimension else { return image }

        let scale = maxDimension / longest
        let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        return UIGraphicsImageRenderer(size: size, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: size))
        }
    }
}
