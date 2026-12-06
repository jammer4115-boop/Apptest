import SwiftUI

struct PhotoBankView: View {
    @EnvironmentObject var app: AppState
    @Environment(\.dismiss) private var dismiss
    @StateObject private var store = MediaStore.shared

    @State private var unlocked = false

    private let columns = [GridItem(.flexible(), spacing: 3),
                           GridItem(.flexible(), spacing: 3),
                           GridItem(.flexible(), spacing: 3)]

    var body: some View {
        if !unlocked {
            PasscodeView(correct: app.bankPasscode,
                         onSuccess: { unlocked = true },
                         onCancel: { dismiss() })
        } else {
            NavigationStack {
                ZStack {
                    Color.black.ignoresSafeArea()
                    if store.items.isEmpty {
                        Text("No captures yet")
                            .foregroundColor(.white.opacity(0.5))
                    } else {
                        ScrollView {
                            LazyVGrid(columns: columns, spacing: 3) {
                                ForEach(store.items) { item in
                                    NavigationLink {
                                        MediaDetailView(item: item)
                                    } label: {
                                        ThumbCell(item: item)
                                    }
                                }
                            }
                            .padding(3)
                        }
                    }
                }
                .navigationTitle("Gallery")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Close") { dismiss() }
                    }
                }
                .toolbarBackground(.black, for: .navigationBar)
                .toolbarColorScheme(.dark, for: .navigationBar)
            }
            .onAppear { store.reload() }
        }
    }
}

struct ThumbCell: View {
    let item: MediaItem
    @State private var image: UIImage?

    var body: some View {
        ZStack {
            Rectangle().fill(Color.white.opacity(0.06))
            if let image {
                Image(uiImage: image).resizable().scaledToFill()
            } else {
                ProgressView().tint(.white.opacity(0.4))
            }
            if item.kind == .video {
                VStack {
                    Spacer()
                    HStack {
                        Image(systemName: "video.fill")
                            .font(.system(size: 11))
                            .foregroundColor(.white)
                            .padding(4)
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
        }
    }
}
