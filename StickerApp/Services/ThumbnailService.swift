import UIKit
import AVFoundation
import ImageIO

class ThumbnailService {

    static let shared = ThumbnailService()

    func thumbnail(for item: MediaItem) async -> UIImage? {
        switch item.mediaType {
        case .video(let url):
            return await videoThumbnail(url: url)
        case .gif(let url), .webp(let url):
            return await animatedThumbnail(url: url)
        case .image(let img):
            return img
        }
    }

    private func videoThumbnail(url: URL) async -> UIImage? {
        let asset = AVURLAsset(url: url)
        let gen = AVAssetImageGenerator(asset: asset)
        gen.appliesPreferredTrackTransform = true
        gen.maximumSize = CGSize(width: 200, height: 200)
        let time = CMTime(seconds: 0.5, preferredTimescale: 600)
        guard let cgImage = try? gen.copyCGImage(at: time, actualTime: nil) else { return nil }
        return UIImage(cgImage: cgImage)
    }

    private func animatedThumbnail(url: URL) async -> UIImage? {
        guard let data = try? Data(contentsOf: url),
              let source = CGImageSourceCreateWithData(data as CFData, nil),
              let cgImage = CGImageSourceCreateImageAtIndex(source, 0, nil) else { return nil }
        return UIImage(cgImage: cgImage)
    }
}
