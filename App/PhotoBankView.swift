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

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 2), count: 3)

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
                        LazyVGrid(columns: columns, spacing: 2) {
                            ForEach(Array(store.items.enumerated()), id: \.element.id) { idx, item in
                                ThumbCell(item: item,
                                          selecting: selecting,
                                          isSelected: selected.contains(item.id))
                                    .onTapGesture { tap(item, idx) }
                            }
                        }
                        .padding(2)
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
                    store.delete(selectionItems)
                    selecting = false; selected.removeAll()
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

    var body: some View {
        ZStack {
            Rectangle().fill(Color.white.opacity(0.06))
            if let image {
                Image(uiImage: image).resizable().scaledToFill()
            } else {
                ProgressView().tint(.white.opacity(0.4))
            }

            if item.kind == .video, let duration {
                VStack {
                    Spacer()
                    HStack {
                        Image(systemName: "video.fill").font(.system(size: 9))
                        Spacer()
                        Text(duration).font(.system(size: 11, weight: .semibold))
                    }
                    .foregroundColor(.white)
                    .shadow(radius: 2)
                    .padding(5)
                }
            }

            if selecting {
                ZStack {
                    if isSelected { Color.black.opacity(0.35) }
                    VStack {
                        HStack {
                            Spacer()
                            Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                                .font(.system(size: 20))
                                .foregroundStyle(isSelected ? Color.accentColor : .white)
                                .background(Circle().fill(.black.opacity(0.25)))
                                .padding(5)
                        }
                        Spacer()
                    }
                }
            }
        }
        .aspectRatio(1, contentMode: .fill)
        .clipped()
        .task {
            if image == nil {
                let img = await Task.detached { MediaStore.shared.thumbnail(for: item) }.value
                await MainActor.run { image = img }
            }
            if item.kind == .video, duration == nil {
                let secs = await Task.detached { MediaStore.shared.durationSeconds(item) }.value
                await MainActor.run { duration = MediaStore.timeString(secs) }
            }
        }
    }
}
