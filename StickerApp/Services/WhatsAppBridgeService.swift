import UIKit

class WhatsAppBridgeService {

    static let shared = WhatsAppBridgeService()

    /// Checks if WhatsApp is installed
    var isWhatsAppInstalled: Bool {
        guard let url = URL(string: "whatsapp://") else { return false }
        return UIApplication.shared.canOpenURL(url)
    }

    /// Sends a sticker pack to WhatsApp using the official Sticker API
    func sendPack(name: String, webpDataList: [Data], trayImageData: Data) -> Result<Void, WhatsAppError> {
        guard isWhatsAppInstalled else {
            return .failure(.whatsAppNotInstalled)
        }
        guard webpDataList.count >= 3 else {
            return .failure(.tooFewStickers)
        }

        // Build sticker file entries
        var stickers: [[String: Any]] = []
        for (index, data) in webpDataList.enumerated() {
            let fileName = "sticker_\(index).webp"
            stickers.append([
                "image_data": data.base64EncodedString(),
                "image_file": fileName,
                "emojis": ["🎉"]
            ])
        }

        let payload: [String: Any] = [
            "ios": [[
                "identifier": UUID().uuidString,
                "name": name,
                "publisher": "StickerApp",
                "tray_image_data": trayImageData.base64EncodedString(),
                "animated_sticker_pack": true,
                "stickers": stickers
            ]]
        ]

        guard let jsonData = try? JSONSerialization.data(withJSONObject: payload) else {
            return .failure(.encodingFailed)
        }

        // Write to pasteboard — WhatsApp reads this custom type
        UIPasteboard.general.setData(jsonData,
            forPasteboardType: "net.whatsapp.third-party.sticker-pack")

        // Open WhatsApp sticker screen
        if let url = URL(string: "whatsapp://stickerPack") {
            UIApplication.shared.open(url)
        }

        return .success(())
    }

    /// Creates a tray icon (96x96 PNG) from the first sticker
    func makeTrayIcon(from webpData: Data) -> Data? {
        guard let source = CGImageSourceCreateWithData(webpData as CFData, nil),
              let cgImage = CGImageSourceCreateImageAtIndex(source, 0, nil) else { return nil }

        let size = CGSize(width: 96, height: 96)
        let renderer = UIGraphicsImageRenderer(size: size)
        let image = renderer.image { ctx in
            ctx.cgContext.draw(cgImage, in: CGRect(origin: .zero, size: size))
        }
        return image.pngData()
    }
}

enum WhatsAppError: LocalizedError {
    case whatsAppNotInstalled
    case tooFewStickers
    case encodingFailed

    var errorDescription: String? {
        switch self {
        case .whatsAppNotInstalled:
            return "WhatsApp não está instalado no dispositivo."
        case .tooFewStickers:
            return "Um pacote precisa de pelo menos 3 figurinhas."
        case .encodingFailed:
            return "Erro ao preparar o pacote de figurinhas."
        }
    }
}
