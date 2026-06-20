import SwiftUI
import PhotosUI
import AVFoundation

struct ContentView: View {

    @StateObject private var viewModel = StickerPackViewModel()
    @State private var showPhotoPicker = false
    @State private var showCamera = false
    @State private var showNameSheet = false
    @State private var packName = "Meu Pack"

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {

                // Header info
                if viewModel.mediaItems.isEmpty {
                    emptyState
                } else {
                    mediaList
                }

                Spacer()

                // Bottom action bar
                bottomBar
            }
            .navigationTitle("🎭 Sticker Maker")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    addMediaMenu
                }
            }
        }
        .sheet(isPresented: $showPhotoPicker) {
            MediaPickerView(viewModel: viewModel)
        }
        .fullScreenCover(isPresented: $showCamera) {
            CameraPickerView(viewModel: viewModel)
        }
        .sheet(isPresented: $showNameSheet) {
            PackNameSheet(packName: $packName) {
                viewModel.sendToWhatsApp(packName: packName)
            }
        }
        .alert("Erro", isPresented: $viewModel.showError) {
            Button("OK") {}
        } message: {
            Text(viewModel.errorMessage)
        }
        .alert("✅ Sucesso!", isPresented: $viewModel.showSuccess) {
            Button("OK") {}
        } message: {
            Text("Pack enviado para o WhatsApp!")
        }
    }

    // MARK: - Subviews

    private var emptyState: some View {
        VStack(spacing: 16) {
            Spacer()
            Image(systemName: "photo.on.rectangle.angled")
                .font(.system(size: 64))
                .foregroundColor(.gray)
            Text("Adicione vídeos, GIFs ou fotos")
                .font(.headline)
                .foregroundColor(.gray)
            Text("Mínimo de 3 mídias para criar um pack")
                .font(.caption)
                .foregroundColor(.secondary)
            Spacer()
        }
    }

    private var mediaList: some View {
        ScrollView {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 100))], spacing: 12) {
                ForEach(viewModel.mediaItems) { item in
                    MediaGridCell(item: item) {
                        viewModel.remove(item: item)
                    }
                }
            }
            .padding()
        }
    }

    private var addMediaMenu: some View {
        Menu {
            Button {
                showPhotoPicker = true
            } label: {
                Label("Galeria", systemImage: "photo.on.rectangle")
            }
            Button {
                showCamera = true
            } label: {
                Label("Câmera", systemImage: "camera")
            }
        } label: {
            Image(systemName: "plus.circle.fill")
                .font(.title2)
        }
    }

    private var bottomBar: some View {
        VStack(spacing: 8) {
            Divider()

            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(viewModel.mediaItems.count) mídia(s)")
                        .font(.subheadline).bold()
                    Text(viewModel.mediaItems.count < 3 ? "Adicione pelo menos 3" : "Pronto para enviar!")
                        .font(.caption)
                        .foregroundColor(viewModel.mediaItems.count < 3 ? .orange : .green)
                }

                Spacer()

                Button {
                    if viewModel.mediaItems.count >= 3 {
                        showNameSheet = true
                    }
                } label: {
                    HStack {
                        if viewModel.isProcessing {
                            ProgressView()
                                .tint(.white)
                                .scaleEffect(0.8)
                        } else {
                            Image(systemName: "paperplane.fill")
                        }
                        Text(viewModel.isProcessing ? "Convertendo..." : "Enviar ao WhatsApp")
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(viewModel.mediaItems.count >= 3 ? Color.green : Color.gray)
                    .foregroundColor(.white)
                    .cornerRadius(20)
                }
                .disabled(viewModel.mediaItems.count < 3 || viewModel.isProcessing)
            }
            .padding(.horizontal)
            .padding(.bottom, 8)
        }
        .background(Color(.systemBackground))
    }
}

// MARK: - Media Grid Cell

struct MediaGridCell: View {
    @ObservedObject var item: MediaItem
    let onDelete: () -> Void

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Group {
                if let thumb = item.thumbnail {
                    Image(uiImage: thumb)
                        .resizable()
                        .aspectRatio(1, contentMode: .fill)
                } else {
                    Rectangle()
                        .fill(Color(.systemGray5))
                        .overlay(ProgressView())
                }
            }
            .frame(width: 100, height: 100)
            .clipShape(RoundedRectangle(cornerRadius: 10))
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(item.convertedWebPData != nil ? Color.green : Color.clear, lineWidth: 2)
            )

            // Type badge
            Text(item.displayName)
                .font(.system(size: 9, weight: .bold))
                .padding(3)
                .background(Color.black.opacity(0.6))
                .foregroundColor(.white)
                .cornerRadius(4)
                .padding(4)

            // Delete button
            Button(action: onDelete) {
                Image(systemName: "xmark.circle.fill")
                    .foregroundColor(.red)
                    .background(Color.white.clipShape(Circle()))
            }
            .offset(x: 5, y: -5)

            // Converting overlay
            if item.isConverting {
                RoundedRectangle(cornerRadius: 10)
                    .fill(Color.black.opacity(0.4))
                    .frame(width: 100, height: 100)
                    .overlay(ProgressView().tint(.white))
            }

            // Error overlay
            if item.conversionError != nil {
                RoundedRectangle(cornerRadius: 10)
                    .fill(Color.red.opacity(0.4))
                    .frame(width: 100, height: 100)
                    .overlay(Image(systemName: "exclamationmark.triangle").foregroundColor(.white))
            }
        }
    }
}

// MARK: - Pack Name Sheet

struct PackNameSheet: View {
    @Binding var packName: String
    let onConfirm: () -> Void
    @Environment(\.dismiss) var dismiss

    var body: some View {
        NavigationView {
            Form {
                Section("Nome do pacote") {
                    TextField("Ex: Meus Memes", text: $packName)
                }
                Section {
                    Button("Enviar ao WhatsApp") {
                        dismiss()
                        onConfirm()
                    }
                    .disabled(packName.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .navigationTitle("Configurar Pack")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
            }
        }
    }
}
