import SwiftUI
import AVKit

struct SwipeableDetailView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var store = MediaStore.shared

    @State private var items: [MediaItem]
    @State private var index: Int
    @State private var status: String?
    @State private var working = false
    @State private var showDeleteConfirm = false
    @State private var dragOffset: CGFloat = 0

    init(items: [MediaItem], startIndex: Int) {
        _items = State(initialValue: items)
        _index = State(initialValue: min(max(0, startIndex), max(0, items.count - 1)))
    }

    private var current: MediaItem? {
        items.indices.contains(index) ? items[index] : nil
    }

    private var bgOpacity: Double { 1 - min(Double(dragOffset) / 600, 0.5) }

    var body: some View {
        ZStack {
            Color.black.opacity(bgOpacity).ignoresSafeArea()

            if items.isEmpty {
                Text("No items").foregroundColor(.white.opacity(0.5))
            } else {
                TabView(selection: $index) {
                    ForEach(Array(items.enumerated()), id: \.element.id) { i, item in
                        DetailPage(item: item).tag(i)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .offset(y: dragOffset)
                .simultaneousGesture(dismissDrag)
            }

            VStack {
                topBar
                Spacer()
                if current != nil { actionBar }
            }
            .zIndex(2)

            if working {
                ProgressView().scaleEffect(1.4).tint(.white)
                    .frame(width: 90, height: 90)
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
            }
            if let status {
                VStack { Spacer()
                    Text(status).font(.footnote.weight(.semibold))
                        .padding(.horizontal, 16).padding(.vertical, 10)
                        .background(.ultraThinMaterial, in: Capsule())
                        .padding(.bottom, 110)
                }
            }
        }
        .alert("Delete this item?", isPresented: $showDeleteConfirm) {
            Button("Delete", role: .destructive) { deleteCurrent() }
            Button("Cancel", role: .cancel) { }
        } message: {
            Text("This permanently removes it from the app gallery.")
        }
    }

    // Swipe down anywhere (that isn't the video surface) to dismiss.
    private var dismissDrag: some Gesture {
        DragGesture(minimumDistance: 15)
            .onChanged { v in
                if v.translation.height > 0, v.translation.height > abs(v.translation.width) {
                    dragOffset = v.translation.height
                }
            }
            .onEnded { v in
                if dragOffset > 120 { dismiss() }
                else { withAnimation(.spring(response: 0.3)) { dragOffset = 0 } }
            }
    }

    private var topBar: some View {
        HStack {
            Button { dismiss() } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.white)
                    .frame(width: 44, height: 44)
                    .background(Circle().fill(.black.opacity(0.4)))
                    .contentShape(Circle())
            }
            Spacer()
            if let item = current {
                Text(infoLine(item))
                    .font(.system(size: 12)).foregroundColor(.white).opacity(0.85)
                    .padding(.horizontal, 10).padding(.vertical, 6)
                    .background(Capsule().fill(.black.opacity(0.4)))
            }
            Spacer()
            Color.clear.frame(width: 44, height: 44)   // balance
        }
        .padding(.horizontal, 14).padding(.top, 10)
    }

    private func infoLine(_ item: MediaItem) -> String {
        var parts = [store.fileSizeString(item)]
        if item.kind == .video {
            parts.append(MediaStore.timeString(store.durationSeconds(item)))
        }
        return parts.joined(separator: "  ·  ")
    }

    private var actionBar: some View {
        HStack(spacing: 10) {
            actionButton("Delete", "trash", tint: .red) { showDeleteConfirm = true }
            actionButton("Add to Photos", "square.and.arrow.down") {
                run { if let c = current { Exporter.addToPhotos(c, completion: $0) } else { $0(false) } }
            }
            Menu {
                Button("Low") { run { if let c = current { Exporter.compressAndAdd(c, level: .low, completion: $0) } else { $0(false) } } }
                Button("Medium") { run { if let c = current { Exporter.compressAndAdd(c, level: .medium, completion: $0) } else { $0(false) } } }
            } label: {
                actionLabel("Compress", "arrow.down.circle")
            }
        }
        .padding(.horizontal, 12).padding(.bottom, 24)
    }

    private func actionButton(_ t: String, _ icon: String, tint: Color = .white, _ act: @escaping () -> Void) -> some View {
        Button(action: act) { actionLabel(t, icon, tint: tint) }
    }

    private func actionLabel(_ t: String, _ icon: String, tint: Color = .white) -> some View {
        VStack(spacing: 5) {
            Image(systemName: icon).font(.system(size: 19))
            Text(t).font(.system(size: 11))
        }
        .foregroundColor(tint)
        .frame(maxWidth: .infinity).padding(.vertical, 10)
        .background(Color.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 12))
    }

    private func deleteCurrent() {
        guard let c = current else { return }
        store.delete(c)
        items.remove(at: index)
        if items.isEmpty { dismiss() }
        else { index = min(index, items.count - 1) }
    }

    private func run(_ op: @escaping (@escaping (Bool) -> Void) -> Void) {
        working = true
        op { ok in
            working = false
            withAnimation { status = ok ? "Saved to Photos" : "Couldn’t save" }
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) { withAnimation { status = nil } }
        }
    }
}

struct DetailPage: View {
    let item: MediaItem

    var body: some View {
        switch item.kind {
        case .photo:
            if let img = UIImage(contentsOfFile: item.url.path) {
                Image(uiImage: img).resizable().scaledToFit()
            } else {
                Color.black
            }
        case .video:
            VideoPlayerNoAirplay(url: item.url)
        }
    }
}

/// AVPlayerViewController wrapper with external playback (AirPlay) disabled,
/// which removes the AirPlay button from the transport controls.
struct VideoPlayerNoAirplay: UIViewControllerRepresentable {
    let url: URL

    func makeUIViewController(context: Context) -> AVPlayerViewController {
        let vc = AVPlayerViewController()
        let player = AVPlayer(url: url)
        player.allowsExternalPlayback = false
        vc.player = player
        vc.updatesNowPlayingInfoCenter = false
        vc.allowsPictureInPicturePlayback = false
        vc.videoGravity = .resizeAspect
        return vc
    }

    func updateUIViewController(_ uiViewController: AVPlayerViewController, context: Context) {}
}
