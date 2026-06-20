import SwiftUI
import AVFoundation

enum MediaType {
    case video(URL)
    case gif(URL)
    case webp(URL)
    case image(UIImage)
}

class MediaItem: ObservableObject, Identifiable {
    let id = UUID()
    let mediaType: MediaType
    @Published var thumbnail: UIImage?
    @Published var convertedWebPData: Data?
    @Published var isConverting: Bool = false
    @Published var conversionError: String?

    var sourceURL: URL? {
        switch mediaType {
        case .video(let url), .gif(let url), .webp(let url):
            return url
        case .image:
            return nil
        }
    }

    var displayName: String {
        switch mediaType {
        case .video: return "Vídeo"
        case .gif: return "GIF"
        case .webp: return "WebP"
        case .image: return "Foto"
        }
    }

    init(mediaType: MediaType) {
        self.mediaType = mediaType
    }
}
