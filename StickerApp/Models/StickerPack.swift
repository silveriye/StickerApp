import Foundation

struct StickerPack: Codable {
    var identifier: String
    var name: String
    var publisher: String
    var trayImageFileName: String
    var stickers: [Sticker]
    var animatedStickerPack: Bool

    enum CodingKeys: String, CodingKey {
        case identifier
        case name
        case publisher
        case trayImageFileName = "tray_image_file"
        case stickers
        case animatedStickerPack = "animated_sticker_pack"
    }

    init(name: String, publisher: String = "StickerApp") {
        self.identifier = UUID().uuidString
        self.name = name
        self.publisher = publisher
        self.trayImageFileName = "tray.png"
        self.stickers = []
        self.animatedStickerPack = true
    }
}

struct Sticker: Codable, Identifiable {
    var id: String { imageFileName }
    var imageFileName: String
    var emojis: [String]

    enum CodingKeys: String, CodingKey {
        case imageFileName = "image_file"
        case emojis
    }
}

struct WhatsAppPayload: Codable {
    var ios: [StickerPack]
}
