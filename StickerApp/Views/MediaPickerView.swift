import SwiftUI
import PhotosUI
import UniformTypeIdentifiers

struct MediaPickerView: UIViewControllerRepresentable {

    @ObservedObject var viewModel: StickerPackViewModel
    @Environment(\.dismiss) var dismiss

    func makeUIViewController(context: Context) -> PHPickerViewController {
        var config = PHPickerConfiguration(photoLibrary: .shared())
        config.selectionLimit = 30
        // Support videos, GIFs, WebP, and images
        config.filter = .any(of: [
            .videos,
            .images,
            .livePhotos
        ])

        let picker = PHPickerViewController(configuration: config)
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: PHPickerViewController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    class Coordinator: NSObject, PHPickerViewControllerDelegate {
        let parent: MediaPickerView

        init(_ parent: MediaPickerView) {
            self.parent = parent
        }

        func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
            parent.dismiss()

            var newItems: [MediaItem] = []
            let group = DispatchGroup()

            for result in results {
                let provider = result.itemProvider

                // Check for GIF first
                if provider.hasItemConformingToTypeIdentifier(UTType.gif.identifier) {
                    group.enter()
                    provider.loadFileRepresentation(forTypeIdentifier: UTType.gif.identifier) { url, error in
                        defer { group.leave() }
                        guard let url = url, error == nil else { return }
                        // Copy to temp because PHPicker URL is temporary
                        let dest = FileManager.default.temporaryDirectory
                            .appendingPathComponent(UUID().uuidString + ".gif")
                        try? FileManager.default.copyItem(at: url, to: dest)
                        newItems.append(MediaItem(mediaType: .gif(dest)))
                    }
                }
                // Check for WebP
                else if provider.hasItemConformingToTypeIdentifier("org.webmproject.webp") {
                    group.enter()
                    provider.loadFileRepresentation(forTypeIdentifier: "org.webmproject.webp") { url, error in
                        defer { group.leave() }
                        guard let url = url, error == nil else { return }
                        let dest = FileManager.default.temporaryDirectory
                            .appendingPathComponent(UUID().uuidString + ".webp")
                        try? FileManager.default.copyItem(at: url, to: dest)
                        newItems.append(MediaItem(mediaType: .webp(dest)))
                    }
                }
                // Check for video
                else if provider.hasItemConformingToTypeIdentifier(UTType.movie.identifier) {
                    group.enter()
                    provider.loadFileRepresentation(forTypeIdentifier: UTType.movie.identifier) { url, error in
                        defer { group.leave() }
                        guard let url = url, error == nil else { return }
                        let dest = FileManager.default.temporaryDirectory
                            .appendingPathComponent(UUID().uuidString + ".mov")
                        try? FileManager.default.copyItem(at: url, to: dest)
                        newItems.append(MediaItem(mediaType: .video(dest)))
                    }
                }
                // Image
                else if provider.canLoadObject(ofClass: UIImage.self) {
                    group.enter()
                    provider.loadObject(ofClass: UIImage.self) { obj, error in
                        defer { group.leave() }
                        guard let image = obj as? UIImage, error == nil else { return }
                        newItems.append(MediaItem(mediaType: .image(image)))
                    }
                }
            }

            group.notify(queue: .main) {
                self.parent.viewModel.add(items: newItems)
            }
        }
    }
}
