import SwiftUI
import Combine

@MainActor
class StickerPackViewModel: ObservableObject {

    @Published var mediaItems: [MediaItem] = []
    @Published var isProcessing = false
    @Published var showError = false
    @Published var showSuccess = false
    @Published var errorMessage = ""

    private let converter = MediaConverterService.shared
    private let bridge = WhatsAppBridgeService.shared
    private let thumbService = ThumbnailService.shared

    // MARK: - Add Media

    func add(items: [MediaItem]) {
        for item in items {
            mediaItems.append(item)
            Task {
                // Generate thumbnail
                let thumb = await thumbService.thumbnail(for: item)
                await MainActor.run { item.thumbnail = thumb }

                // Pre-convert in background
                await MainActor.run { item.isConverting = true }
                let data = await converter.convert(item: item)
                await MainActor.run {
                    item.isConverting = false
                    if let data = data {
                        item.convertedWebPData = data
                    } else {
                        item.conversionError = "Falha na conversão"
                    }
                }
            }
        }
    }

    func remove(item: MediaItem) {
        mediaItems.removeAll { $0.id == item.id }
    }

    // MARK: - Send to WhatsApp

    func sendToWhatsApp(packName: String) {
        guard mediaItems.count >= 3 else {
            showErr("Adicione pelo menos 3 figurinhas.")
            return
        }

        isProcessing = true

        Task {
            // Convert any items not yet converted
            for item in mediaItems where item.convertedWebPData == nil && item.conversionError == nil {
                await MainActor.run { item.isConverting = true }
                let data = await converter.convert(item: item)
                await MainActor.run {
                    item.isConverting = false
                    item.convertedWebPData = data
                }
            }

            let webpList = mediaItems.compactMap { $0.convertedWebPData }

            guard webpList.count >= 3 else {
                await MainActor.run {
                    isProcessing = false
                    showErr("Algumas mídias falharam na conversão. Tente remover e adicionar novamente.")
                }
                return
            }

            // Build tray icon from first sticker
            let trayData = bridge.makeTrayIcon(from: webpList[0])
                ?? UIColor.systemBlue.image(size: CGSize(width: 96, height: 96)).pngData()!

            let result = bridge.sendPack(
                name: packName,
                webpDataList: webpList,
                trayImageData: trayData
            )

            await MainActor.run {
                isProcessing = false
                switch result {
                case .success:
                    showSuccess = true
                case .failure(let error):
                    showErr(error.localizedDescription)
                }
            }
        }
    }

    private func showErr(_ msg: String) {
        errorMessage = msg
        showError = true
    }
}

// Helper
extension UIColor {
    func image(size: CGSize) -> UIImage {
        UIGraphicsImageRenderer(size: size).image { ctx in
            self.setFill()
            ctx.fill(CGRect(origin: .zero, size: size))
        }
    }
}
