import SwiftUI
import PhotosUI
import CoreTransferable
import UniformTypeIdentifiers

struct PickedMovie: Transferable {
    let url: URL
    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(contentType: .movie) { movie in
            SentTransferredFile(movie.url)
        } importing: { received in
            let copy = FileManager.default.temporaryDirectory
                .appendingPathComponent(UUID().uuidString)
                .appendingPathExtension(received.file.pathExtension.isEmpty ? "mov" : received.file.pathExtension)
            try? FileManager.default.removeItem(at: copy)
            try FileManager.default.copyItem(at: received.file, to: copy)
            return PickedMovie(url: copy)
        }
    }
}

struct CompressorView: View {
    @Environment(\.dismiss) private var dismiss

    @State private var pickerItem: PhotosPickerItem?
    @State private var sourceURL: URL?
    @State private var loading = false
    @State private var working = false
    @State private var reduceTo30 = true
    @State private var status: String?

    var body: some View {
        NavigationStack {
            Form {
                Section("Source") {
                    PhotosPicker(selection: $pickerItem, matching: .videos) {
                        Label(sourceURL == nil ? "Choose Video" : "Choose a Different Video",
                              systemImage: "film")
                    }
                    if loading { HStack { ProgressView(); Text("Loading…").foregroundStyle(.secondary) } }
                    if let sourceURL {
                        Text(sourceURL.lastPathComponent)
                            .font(.footnote).foregroundStyle(.secondary).lineLimit(1)
                    }
                }

                Section("Options") {
                    Toggle("Reduce frame rate to 30 fps", isOn: $reduceTo30)
                    Text("Resolution is always kept the same. Only frame rate and bitrate change.")
                        .font(.footnote).foregroundStyle(.secondary)
                }

                Section("Compress & save to Photos") {
                    levelButton(.high)
                    levelButton(.medium)
                    Text("Savings are rough estimates — actual size depends on the video.")
                        .font(.footnote).foregroundStyle(.secondary)
                }

                if working {
                    HStack { ProgressView(); Text("Compressing…").foregroundStyle(.secondary) }
                }
                if let status {
                    Text(status).font(.callout.weight(.semibold))
                }
            }
            .navigationTitle("Video Compressor")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
            .onChange(of: pickerItem) { _, item in
                guard let item else { return }
                loading = true; status = nil
                Task {
                    let movie = try? await item.loadTransferable(type: PickedMovie.self)
                    await MainActor.run {
                        loading = false
                        sourceURL = movie?.url
                        if movie == nil { status = "Couldn’t load that video." }
                    }
                }
            }
        }
    }

    private func levelButton(_ level: VideoCompressLevel) -> some View {
        Button {
            compress(level)
        } label: {
            HStack {
                Text(level.title)
                Spacer()
                Text(level.savingsLabel).foregroundStyle(.secondary)
            }
        }
        .disabled(sourceURL == nil || working || loading)
    }

    private func compress(_ level: VideoCompressLevel) {
        guard let sourceURL else { return }
        working = true; status = nil
        VideoCompressor.compress(sourceURL, level: level, reduceTo30: reduceTo30) { out in
            guard let out else {
                working = false; status = "Compression failed."; return
            }
            Exporter.addVideoFile(out) { ok in
                working = false
                status = ok ? "Saved to Photos." : "Compressed, but couldn’t save to Photos."
                try? FileManager.default.removeItem(at: out)
            }
        }
    }
}
