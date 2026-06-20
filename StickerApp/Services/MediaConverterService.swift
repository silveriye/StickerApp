import AVFoundation
import UIKit
import ImageIO
import UniformTypeIdentifiers

/// Converts videos, GIFs, and WebP files into animated WebP data
/// suitable for WhatsApp stickers (512x512, max 500KB, max 8s)
class MediaConverterService {

    static let shared = MediaConverterService()

    private let targetSize = CGSize(width: 512, height: 512)
    private let maxDurationSeconds: Double = 8.0
    private let maxAnimatedBytes: Int = 490_000   // ~490 KB com margem
    private let maxStaticBytes:   Int =  95_000   // ~95 KB com margem
    private let targetFPS: Double = 15.0

    // MARK: - Entry Point

    func convert(item: MediaItem) async -> Data? {
        switch item.mediaType {
        case .video(let url):   return await convertVideoToAnimatedWebP(url: url)
        case .gif(let url):     return await convertGIFToAnimatedWebP(url: url)
        case .webp(let url):    return await repackWebP(url: url)
        case .image(let img):   return convertImageToStaticWebP(image: img)
        }
    }

    // MARK: - Vídeo → WebP animado

    func convertVideoToAnimatedWebP(url: URL) async -> Data? {
        let asset = AVURLAsset(url: url)
        guard let duration = try? await asset.load(.duration) else { return nil }
        let durationSeconds = min(CMTimeGetSeconds(duration), maxDurationSeconds)

        let generator = AVAssetImageGenerator(asset: asset)
        generator.appliesPreferredTrackTransform = true
        // NÃO definir maximumSize aqui — faremos o resize correto (aspect-fit) depois
        generator.requestedTimeToleranceBefore = CMTime(value: 1, timescale: 30)
        generator.requestedTimeToleranceAfter  = CMTime(value: 1, timescale: 30)

        let frameCount = max(1, Int(durationSeconds * targetFPS))
        var frames: [(image: CGImage, delayMs: Int)] = []
        let delayMs = Int(1000.0 / targetFPS)

        for i in 0..<frameCount {
            let t = (durationSeconds / Double(frameCount)) * Double(i)
            let cmTime = CMTime(seconds: t, preferredTimescale: 600)
            if let cgImage = try? generator.copyCGImage(at: cmTime, actualTime: nil) {
                frames.append((image: cgImage, delayMs: delayMs))
            }
        }

        guard !frames.isEmpty else { return nil }
        return buildAnimatedWebP(frames: frames)
    }

    // MARK: - GIF → WebP animado

    func convertGIFToAnimatedWebP(url: URL) async -> Data? {
        guard let gifData = try? Data(contentsOf: url),
              let source = CGImageSourceCreateWithData(gifData as CFData, nil) else { return nil }

        let count    = CGImageSourceGetCount(source)
        let maxFrames = Int(maxDurationSeconds * targetFPS)
        let step      = max(1, count / maxFrames)
        var frames: [(image: CGImage, delayMs: Int)] = []

        for i in stride(from: 0, to: count, by: step) {
            guard let cgImage = CGImageSourceCreateImageAtIndex(source, i, nil) else { continue }
            let delay = gifFrameDelay(source: source, index: i)
            frames.append((image: cgImage, delayMs: delay))
        }

        guard !frames.isEmpty else { return nil }
        return buildAnimatedWebP(frames: frames)
    }

    // MARK: - WebP repack

    func repackWebP(url: URL) async -> Data? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        if data.count <= maxAnimatedBytes { return data }
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        let count = CGImageSourceGetCount(source)
        var frames: [(image: CGImage, delayMs: Int)] = []
        for i in 0..<count {
            guard let cgImage = CGImageSourceCreateImageAtIndex(source, i, nil) else { continue }
            frames.append((image: cgImage, delayMs: 100))
        }
        return buildAnimatedWebP(frames: frames, quality: 60)
    }

    // MARK: - Imagem estática → WebP

    func convertImageToStaticWebP(image: UIImage) -> Data? {
        let resized = resizeImage(image, to: targetSize)
        guard let cgImage = resized.cgImage else { return nil }
        return buildStaticWebP(cgImage: cgImage)
    }

    // MARK: - WebP estático (sem animação)

    /// Codifica uma única imagem como WebP estático.
    /// NÃO usa nenhuma propriedade de animação.
    private func buildStaticWebP(cgImage: CGImage, quality: Double = 80) -> Data? {
        let safe = safeCGImage(cgImage, size: targetSize)
        let data = NSMutableData()

        // FIX: options deve ser nil (parâmetro deprecated, sem opções definidas)
        guard let dest = CGImageDestinationCreateWithData(
            data,
            UTType.webP.identifier as CFString,
            1,       // apenas 1 frame
            nil      // ← CORRETO: nil, não um dictionary de propriedades
        ) else { return nil }

        // Propriedades apenas de compressão — sem nenhuma chave WebP de animação
        let frameProps: [String: Any] = [
            kCGImageDestinationLossyCompressionQuality as String: quality / 100.0
        ]
        CGImageDestinationAddImage(dest, safe, frameProps as CFDictionary)

        guard CGImageDestinationFinalize(dest) else { return nil }

        // Se ainda grande, reduz qualidade
        if (data as Data).count > maxStaticBytes && quality > 30 {
            return buildStaticWebP(cgImage: cgImage, quality: quality - 15)
        }
        return data as Data
    }

    // MARK: - WebP animado (múltiplos frames)

    /// FIX PRINCIPAL: As propriedades de animação DEVEM ser definidas via
    /// CGImageDestinationSetProperties(), NÃO no parâmetro options de
    /// CGImageDestinationCreateWithData() (que deve ser nil).
    private func buildAnimatedWebP(
        frames: [(image: CGImage, delayMs: Int)],
        quality: Double = 75
    ) -> Data? {
        guard !frames.isEmpty else { return nil }

        // Se só tem 1 frame, trata como estático
        if frames.count == 1 {
            return buildStaticWebP(cgImage: frames[0].image)
        }

        let data = NSMutableData()

        // FIX 1: options = nil (parâmetro deprecated)
        guard let dest = CGImageDestinationCreateWithData(
            data,
            UTType.webP.identifier as CFString,
            frames.count,
            nil  // ← CORRETO
        ) else { return nil }

        // FIX 2: propriedades do arquivo (loop count) via CGImageDestinationSetProperties
        // NÃO no parâmetro options acima
        let fileProps: [String: Any] = [
            kCGImagePropertyWebPDictionary as String: [
                kCGImagePropertyWebPLoopCount as String: 0  // 0 = loop infinito
            ]
        ]
        CGImageDestinationSetProperties(dest, fileProps as CFDictionary)

        for (cgImage, delayMs) in frames {
            let safe = safeCGImage(cgImage, size: targetSize)

            // FIX 3: por-frame só tem DelayTime — LoopCount é nível de arquivo!
            let frameProps: [String: Any] = [
                kCGImagePropertyWebPDictionary as String: [
                    kCGImagePropertyWebPDelayTime as String: Double(delayMs) / 1000.0
                ],
                kCGImageDestinationLossyCompressionQuality as String: quality / 100.0
            ]
            CGImageDestinationAddImage(dest, safe, frameProps as CFDictionary)
        }

        guard CGImageDestinationFinalize(dest) else { return nil }

        if (data as Data).count > maxAnimatedBytes && quality > 30 {
            return buildAnimatedWebP(frames: frames, quality: quality - 15)
        }
        return data as Data
    }

    // MARK: - Resize seguro (aspect-fit + letterbox transparente)

    /// FIX 4: Usa contexto RGBA8 padrão em vez de copiar o bitmapInfo
    /// do frame original (frames de vídeo podem ter bitmapInfo YUV incompatível).
    /// Faz aspect-fit com padding transparente para sempre gerar 512×512.
    private func safeCGImage(_ cgImage: CGImage, size: CGSize) -> CGImage {
        let tw = Int(size.width)
        let th = Int(size.height)

        let iw = CGFloat(cgImage.width)
        let ih = CGFloat(cgImage.height)
        let scale = min(size.width / iw, size.height / ih)
        let sw = iw * scale
        let sh = ih * scale
        let ox = (size.width  - sw) / 2.0
        let oy = (size.height - sh) / 2.0

        // Contexto RGBA8 garantidamente compatível
        guard let ctx = CGContext(
            data: nil,
            width: tw,
            height: th,
            bitsPerComponent: 8,
            bytesPerRow: tw * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGBitmapInfo.byteOrder32Big.rawValue
                      | CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return cgImage }

        // Fundo transparente
        ctx.clear(CGRect(x: 0, y: 0, width: tw, height: th))
        ctx.draw(cgImage, in: CGRect(x: ox, y: oy, width: sw, height: sh))
        return ctx.makeImage() ?? cgImage
    }

    // MARK: - Helpers

    private func gifFrameDelay(source: CGImageSource, index: Int) -> Int {
        let fallback = 100
        guard
            let props = CGImageSourceCopyPropertiesAtIndex(source, index, nil) as? [String: Any],
            let gif   = props[kCGImagePropertyGIFDictionary as String] as? [String: Any]
        else { return fallback }
        let d = (gif[kCGImagePropertyGIFDelayTime as String] as? Double) ?? 0.1
        return max(Int(d * 1000), 20)
    }

    private func resizeImage(_ image: UIImage, to size: CGSize) -> UIImage {
        let fmt = UIGraphicsImageRendererFormat()
        fmt.scale = 1
        return UIGraphicsImageRenderer(size: size, format: fmt).image { _ in
            image.draw(in: CGRect(origin: .zero, size: size))
        }
    }
}
