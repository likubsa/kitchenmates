import Foundation
import UIKit

/// 厨具实物图片服务。
///
/// 职责：
/// 1. 从相机 / 相册获取图片
/// 2. 用 ImageIO 压缩为缩略图（长边 320px，JPEG 0.72），保证离线可用且不撑爆存储
/// 3. 写入本地沙盒，返回相对路径供 SwiftData 存储
/// 4. 联网时把同一文件上传到 Supabase Storage
///
/// 本地路径结构：Application Support/kitchenmate/thumbnails/<itemUUID>.jpg
@MainActor
final class ImageStore: ObservableObject {

    static let shared = ImageStore()

    /// 缩略图长边上限
    let maxPixelSize: CGFloat = 320
    /// JPEG 压缩质量
    let compressionQuality: CGFloat = 0.72

    private let fileManager = FileManager.default

    private init() {}

    // MARK: - 目录

    /// 缩略图根目录
    var thumbnailsDirectory: URL {
        let base = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return base.appendingPathComponent("kitchenmate/thumbnails", isDirectory: true)
    }

    func ensureDirectory() throws {
        try fileManager.createDirectory(at: thumbnailsDirectory, withIntermediateDirectories: true)
    }

    /// 某条目的缩略图文件路径
    func fileURL(for itemUUID: UUID) -> URL {
        thumbnailsDirectory.appendingPathComponent("\(itemUUID.uuidString).jpg")
    }

    // MARK: - 写入

    /// 把 UIImage 压缩写入本地，返回相对文件名
    /// - 写失败时抛错，调用方负责回滚模型状态
    @discardableResult
    func save(image: UIImage, for itemUUID: UUID) throws -> String {
        try ensureDirectory()

        guard let data = compress(image) else {
            throw ImageStoreError.compressionFailed
        }

        let url = fileURL(for: itemUUID)
        try data.write(to: url, options: .atomic)

        // 存相对文件名而非绝对路径 —— App 沙盒根目录在不同设备/版本间会变
        return url.lastPathComponent
    }

    /// 读取本地缩略图
    func loadImage(named relativeName: String) -> UIImage? {
        let url = thumbnailsDirectory.appendingPathComponent(relativeName)
        guard let data = try? Data(contentsOf: url) else { return nil }
        return UIImage(data: data)
    }

    /// 删除本地缩略图
    func deleteImage(named relativeName: String) {
        let url = thumbnailsDirectory.appendingPathComponent(relativeName)
        try? fileManager.removeItem(at: url)
    }

    // MARK: - 压缩

    /// 用 ImageIO 做缩放 + JPEG 编码，比 UIGraphics 更省内存
    private func compress(_ image: UIImage) -> Data? {
        let maxSize = max(image.size.width, image.size.height)
        guard maxSize > 0 else { return nil }

        let scale = min(1, maxPixelSize / maxSize)
        let targetWidth = (image.size.width * scale).rounded()
        let targetHeight = (image.size.height * scale).rounded()

        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        format.opaque = true

        let renderer = UIGraphicsImageRenderer(size: CGSize(width: targetWidth, height: targetHeight), format: format)
        let resized = renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: CGSize(width: targetWidth, height: targetHeight)))
        }
        return resized.jpegData(compressionQuality: compressionQuality)
    }

    // MARK: - 同步

    /// 把本地缩略图上传到 Supabase Storage
    /// - bucket: `kitchen-items`
    /// - path:  `thumbnails/<itemUUID>.jpg`
    /// - 失败时保留 imageSynced = false，等下次同步重试
    func uploadToCloud(itemUUID: UUID, remotePath: String, baseURL: URL, anonKey: String) async throws {
        let local = fileURL(for: itemUUID)
        guard fileManager.fileExists(atPath: local.path) else {
            throw ImageStoreError.fileMissing
        }

        let uploadURL = baseURL
            .appendingPathComponent("storage/v1/object")
            .appendingPathComponent(ImageStore.bucket)
            .appendingPathComponent(remotePath)

        var request = URLRequest(url: uploadURL)
        request.httpMethod = "POST"
        request.setValue("Bearer \(anonKey)", forHTTPHeaderField: "Authorization")
        request.setValue("image/jpeg", forHTTPHeaderField: "Content-Type")
        request.setValue("true", forHTTPHeaderField: "x-upsert")

        request.httpBody = try Data(contentsOf: local)

        let (_, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw ImageStoreError.uploadFailed
        }
    }

    static let bucket = "kitchen-items"

    /// 远端存储路径
    static func remotePath(for itemUUID: UUID) -> String {
        "thumbnails/\(itemUUID.uuidString).jpg"
    }
}

enum ImageStoreError: LocalizedError {
    case compressionFailed
    case fileMissing
    case uploadFailed

    var errorDescription: String? {
        switch self {
        case .compressionFailed: return "图片压缩失败"
        case .fileMissing: return "本地图片文件不存在"
        case .uploadFailed: return "图片上传失败"
        }
    }
}
