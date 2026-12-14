import SwiftUI

/// Chooses the front disguise: the calculator (unlock with the code + "=")
/// or a full-screen photo (unlock with a four-finger quadruple tap).
struct EntryGateView: View {
    @EnvironmentObject var app: AppState

    var body: some View {
        switch app.entryMode {
        case .calculator: CalculatorView()
        case .photo: PhotoEntryView()
        case .settings: SettingsDecoyView()
        case .black: BlackEntryView()
        case .spotify: SpotifyEntryView()
        }
    }
}

/// Plain black entry screen. Three-finger triple-tap to open.
struct BlackEntryView: View {
    @EnvironmentObject var app: AppState
    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            GestureCatcher(onExit: { withAnimation { app.route = .home } })
                .ignoresSafeArea()
        }
        .statusBarHidden(true)
        .persistentSystemOverlays(.hidden)
    }
}

/// Functional Spotify entry screen (scrollable). Three-finger triple-tap to open.
struct SpotifyEntryView: View {
    @EnvironmentObject var app: AppState
    var body: some View {
        GestureContainer(onExit: { withAnimation { app.route = .home } }) {
            SpotifyDisguiseView()
        }
        .ignoresSafeArea()
        .statusBarHidden(true)
        .persistentSystemOverlays(.hidden)
    }
}

/// Reusable disguise image: the user's custom photo if set, else the bundled
/// default screenshot. Fills the screen, static.
struct DisguiseImageView: View {
    @EnvironmentObject var app: AppState

    var body: some View {
        GeometryReader { geo in
            Group {
                if let custom = app.customCoverImage() {
                    Image(uiImage: custom).resizable().scaledToFill()
                } else {
                    Image("CoverImage").resizable().scaledToFill()
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .clipped()
        }
        .ignoresSafeArea()
    }
}

/// Photo front disguise. Four-finger quadruple-tap to open the app.
struct PhotoEntryView: View {
    @EnvironmentObject var app: AppState

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            DisguiseImageView()
            GestureCatcher(onExit: unlock)
                .ignoresSafeArea()
        }
        .statusBarHidden(true)
        .persistentSystemOverlays(.hidden)
    }

    private func unlock() {
        withAnimation { app.route = .home }
    }
}
