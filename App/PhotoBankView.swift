import SwiftUI

private struct IndexWrap: Identifiable { let id: Int }

struct PhotoBankView: View {
    @EnvironmentObject var app: AppState
    @Environment(\.dismiss) private var dismiss
    @StateObject private var store = MediaStore.shared

    @State private var unlocked = false
    @State private var selecting = false
    @State private var selected: Set<String> = []
    @State private var detail: IndexWrap?
    @State private var showBatchDelete = false

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 1), count: 3)

    var body: some View {
        if app.requireGalleryPasscode && !unlocked {
            PasscodeView(correct: app.bankPasscode,
                         onSuccess: { unlocked = true },
                         onCancel: { dismiss() })
        } else {
            gallery
        }
    }

    private var gallery: some View {
        NavigationStack {
            ZStack {
                Color.black.ignoresSafeArea()
                if store.items.isEmpty {
                    Text("No captures yet").foregroundColor(.white.opacity(0.5))
                } else {
                    ScrollView {
                        LazyVGrid(columns: columns, spacing: 1) {
                            ForEach(Array(store.items.enumerated()), id: \.element.id) { idx, item in
                                ThumbCell(item: item,
                                          selecting: selecting,
                                          isSelected: selected.contains(item.id))
                                    .onTapGesture { tap(item, idx) }
                            }
                        }
                        .padding(1)
                        .background(Color.white.opacity(0.12))   // shows through 1px gaps as grid lines
                    }
                }

                if selecting { selectionBar }
            }
            .navigationTitle(selecting ? "\(selected.count) selected" : "Gallery")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    if selecting {
                        Button("Cancel") { selecting = false; selected.removeAll() }
                    } else {
                        Button("Close") { dismiss() }
                    }
                }
                ToolbarItem(placement: .primaryAction) {
                    if !store.items.isEmpty {
                        Button(selecting ? "Done" : "Select") {
                            selecting.toggle(); selected.removeAll()
                        }
                    }
                }
            }
            .toolbarBackground(.black, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .fullScreenCover(item: $detail) { wrap in
                SwipeableDetailView(items: store.items, startIndex: wrap.id)
                    .environmentObject(app)
            }
        }
        .onAppear { store.reload() }
        .alert("Delete \(selected.count) item\(selected.count == 1 ? "" : "s")?", isPresented: $showBatchDelete) {
            Button("Delete", role: .destructive) {
                store.delete(selectionItems)
                selecting = false; selected.removeAll()
            }
            Button("Cancel", role: .cancel) { }
        } message: {
            Text("This permanently removes them from the app gallery.")
        }
    }

    private func tap(_ item: MediaItem, _ idx: Int) {
        if selecting {
            if selected.contains(item.id) { selected.remove(item.id) } else { selected.insert(item.id) }
        } else {
            detail = IndexWrap(id: idx)
        }
    }

    private var selectionItems: [MediaItem] {
        store.items.filter { selected.contains($0.id) }
    }

    private var selectionBar: some View {
        VStack {
            Spacer()
            HStack(spacing: 24) {
                Button {
                    for it in selectionItems { Exporter.addToPhotos(it) { _ in } }
                    selecting = false; selected.removeAll()
                } label: {
                    Label("Add to Photos", systemImage: "square.and.arrow.down")
                }
                Button(role: .destructive) {
                    showBatchDelete = true
                } label: {
                    Label("Delete", systemImage: "trash")
                }
            }
            .font(.system(size: 13, weight: .medium))
            .padding(.vertical, 14)
            .frame(maxWidth: .infinity)
            .background(.ultraThinMaterial)
            .disabled(selected.isEmpty)
            .opacity(selected.isEmpty ? 0.5 : 1)
        }
        .ignoresSafeArea(edges: .bottom)
    }
}

struct ThumbCell: View {
    let item: MediaItem
    var selecting: Bool
    var isSelected: Bool
    @State private var image: UIImage?
    @State private var duration: String?
    @State private var size: String?

    var body: some View {
        Color.clear
            .aspectRatio(1, contentMode: .fit)        // every cell is an equal square
            .overlay {
                ZStack {
                    if let image {
                        Image(uiImage: image).resizable().scaledToFill()
                    } else {
                        Color.white.opacity(0.06)
                        ProgressView().tint(.white.opacity(0.4))
                    }
                    if selecting && isSelected { Color.black.opacity(0.35) }
                }
            }
            .clipped()
            .overlay(alignment: .bottomLeading) {
                if let size { badge { Text(size) } }
            }
            .overlay(alignment: .bottomTrailing) {
                if item.kind == .video, let duration {
                    badge {
                        HStack(spacing: 3) {
                            Image(systemName: "video.fill").font(.system(size: 9))
                            Text(duration)
                        }
                    }
                }
            }
            .overlay(alignment: .topTrailing) {
                if selecting {
                    Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 20))
                        .symbolRenderingMode(.palette)
                        .foregroundStyle(.white, isSelected ? Color.accentColor : .clear)
                        .background(Circle().fill(.black.opacity(0.3)).padding(1))
                        .padding(4)
                }
            }
            .contentShape(Rectangle())
            .task {
                if image == nil {
                    let img = await Task.detached { MediaStore.shared.thumbnail(for: item) }.value
                    await MainActor.run { image = img }
                }
                if size == nil {
                    let s = await Task.detached { MediaStore.shared.fileSizeString(item) }.value
                    await MainActor.run { size = s }
                }
                if item.kind == .video, duration == nil {
                    let secs = await Task.detached { MediaStore.shared.durationSeconds(item) }.value
                    await MainActor.run { duration = MediaStore.timeString(secs) }
                }
            }
    }

    private func badge<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        content()
            .font(.system(size: 10, weight: .semibold))
            .foregroundColor(.white)
            .shadow(color: .black.opacity(0.7), radius: 2)
            .padding(5)
    }
}
