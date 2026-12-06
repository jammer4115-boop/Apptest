import SwiftUI
import AVKit

struct MediaDetailView: View {
    let item: MediaItem
    @Environment(\.dismiss) private var dismiss
    @StateObject private var store = MediaStore.shared

    @State private var status: String?
    @State private var working = false
    @State private var showDeleteConfirm = false

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            VStack(spacing: 0) {
                Spacer()
                content
                Spacer()
                actionBar
            }

            if working {
                ProgressView().scaleEffect(1.4).tint(.white)
                    .frame(width: 90, height: 90)
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
            }

            if let status {
                VStack {
                    Spacer()
                    Text(status)
                        .font(.footnote.weight(.semibold))
                        .padding(.horizontal, 16).padding(.vertical, 10)
                        .background(.ultraThinMaterial, in: Capsule())
                        .padding(.bottom, 120)
                }
                .transition(.opacity)
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.black, for: .navigationBar)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .alert("Delete this item?", isPresented: $showDeleteConfirm) {
            Button("Delete", role: .destructive) {
                store.delete(item)
                dismiss()
            }
            Button("Cancel", role: .cancel) { }
        } message: {
            Text("This permanently removes it from the app gallery.")
        }
    }

    @ViewBuilder private var content: some View {
        switch item.kind {
        case .photo:
            if let img = UIImage(contentsOfFile: item.url.path) {
                Image(uiImage: img).resizable().scaledToFit()
            } else {
                Text("Unavailable").foregroundColor(.white.opacity(0.5))
            }
        case .video:
            VideoPlayer(player: AVPlayer(url: item.url))
                .aspectRatio(9/16, contentMode: .fit)
        }
    }

    private var actionBar: some View {
        HStack(spacing: 10) {
            actionButton("Delete", systemImage: "trash", tint: .red) {
                showDeleteConfirm = true
            }
            actionButton("Add to Photos", systemImage: "square.and.arrow.down") {
                run { Exporter.addToPhotos(item, completion: $0) }
            }
            Menu {
                Button("Low") { run { Exporter.compressAndAdd(item, level: .low, completion: $0) } }
                Button("Medium") { run { Exporter.compressAndAdd(item, level: .medium, completion: $0) } }
            } label: {
                actionLabel("Compress", systemImage: "arrow.down.circle")
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 16)
        .background(Color.black)
    }

    private func actionButton(_ title: String, systemImage: String, tint: Color = .white, _ act: @escaping () -> Void) -> some View {
        Button(action: act) { actionLabel(title, systemImage: systemImage, tint: tint) }
    }

    private func actionLabel(_ title: String, systemImage: String, tint: Color = .white) -> some View {
        VStack(spacing: 5) {
            Image(systemName: systemImage).font(.system(size: 19))
            Text(title).font(.system(size: 11))
        }
        .foregroundColor(tint)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 12))
    }

    private func run(_ op: @escaping (@escaping (Bool) -> Void) -> Void) {
        working = true
        op { ok in
            working = false
            flash(ok ? "Saved to Photos" : "Couldn’t save")
        }
    }

    private func flash(_ msg: String) {
        withAnimation { status = msg }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) {
            withAnimation { status = nil }
        }
    }
}
