import SwiftUI

/// A functional-looking Spotify playlist disguise. Only scrolling works; every
/// row/button is inert. Status-bar time and battery are live. Used for both the
/// entry screen and the capture disguise. Exit/unlock is a three-finger triple-
/// tap handled by the surrounding GestureContainer.
struct SpotifyDisguiseView: View {
    private struct Song: Identifiable { let id = UUID(); let title: String; let artist: String }

    private let songs: [Song] = [
        .init(title: "All I Need (feat. Beth Hirsch)", artist: "Air, Beth Hirsch"),
        .init(title: "The Air That I Breathe - 2008 Remaster", artist: "The Hollies"),
        .init(title: "Major Tom (Völlig losgelöst) - Single", artist: "Peter Schilling"),
        .init(title: "moody", artist: "Royel Otis"),
        .init(title: "More Than a Feeling", artist: "Boston"),
        .init(title: "Strawberry Fields Forever - Remastered", artist: "The Beatles"),
        .init(title: "Wouldn't It Be Nice", artist: "The Beach Boys"),
        .init(title: "Let It Be - Remastered 2009", artist: "The Beatles"),
        .init(title: "places to be", artist: "Fred again.., Anderson .Paak, CHIKA"),
        .init(title: "Red Red Wine", artist: "UB40"),
        .init(title: "Nothin' on You (feat. Bruno Mars)", artist: "B.o.B, Bruno Mars"),
        .init(title: "Cranekiss", artist: "Tamaryn"),
        .init(title: "I Wanted You to Feel the Same", artist: "The Radio Dept."),
        .init(title: "Tides", artist: "Men I Trust"),
        .init(title: "Perfect", artist: "The Smashing Pumpkins"),
        .init(title: "A Place in My Heart", artist: "Club 8"),
        .init(title: "Face to Face", artist: "Daft Punk"),
        .init(title: "Endors Toi", artist: "Tame Impala"),
        .init(title: "Comfortably Numb", artist: "Pink Floyd"),
        .init(title: "Paranoid - 2012 - Remaster", artist: "Black Sabbath"),
        .init(title: "Burrow", artist: "Men I Trust"),
        .init(title: "Somebody That I Used To Know", artist: "Gotye, Kimbra"),
        .init(title: "Leaving on a Jet Plane", artist: "Peter, Paul and Mary"),
        .init(title: "Eminence Front", artist: "The Who"),
        .init(title: "Some Other Time", artist: "The Alan Parsons Project"),
        .init(title: "The Fez - 2025 Remaster", artist: "Steely Dan")
    ]

    private let artColors: [[Color]] = [
        [.pink, .orange], [.blue, .teal], [.green, .mint], [.purple, .indigo],
        [.red, .orange], [.cyan, .blue], [.yellow, .orange], [.indigo, .purple],
        [.teal, .green], [.gray, .black]
    ]

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            VStack(spacing: 0) {
                LiveStatusBar(showIsland: true)
                header

                ScrollViewReader { proxy in
                    ScrollView(showsIndicators: true) {
                        LazyVStack(spacing: 0) {
                            ForEach(Array(songs.enumerated()), id: \.element.id) { i, song in
                                row(song, index: i).id(i)
                            }
                        }
                        .padding(.top, 4)
                        .padding(.bottom, 8)
                    }
                    .onAppear {
                        // Open roughly where the original screenshot sat.
                        proxy.scrollTo(9, anchor: .top)
                    }
                }

                nowPlaying
                tabBar
            }
            .ignoresSafeArea(edges: .top)
        }
        .onAppear { Battery.enableMonitoring() }
    }

    private var header: some View {
        HStack(spacing: 10) {
            Image(systemName: "chevron.left")
                .font(.system(size: 20, weight: .semibold))
                .foregroundColor(.white)
            Image(systemName: "star.fill").foregroundColor(.yellow)
            Text("List of songs for playing")
                .font(.system(size: 20, weight: .bold))
                .foregroundColor(.white)
                .lineLimit(1)
            Spacer()
            Image(systemName: "pause.circle.fill")
                .font(.system(size: 46))
                .foregroundStyle(.black, .green)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
    }

    private func row(_ song: Song, index: Int) -> some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 4)
                .fill(LinearGradient(colors: artColors[index % artColors.count],
                                     startPoint: .topLeading, endPoint: .bottomTrailing))
                .frame(width: 52, height: 52)
            VStack(alignment: .leading, spacing: 3) {
                Text(song.title)
                    .font(.system(size: 17))
                    .foregroundColor(.white)
                    .lineLimit(1)
                HStack(spacing: 5) {
                    Image(systemName: "arrow.down.circle.fill")
                        .font(.system(size: 13)).foregroundColor(.green)
                    Text(song.artist)
                        .font(.system(size: 14)).foregroundColor(.gray)
                        .lineLimit(1)
                }
            }
            Spacer()
            Image(systemName: "ellipsis").foregroundColor(.gray)
        }
        .padding(.horizontal, 16)
        .frame(height: 64)
    }

    private var nowPlaying: some View {
        HStack(spacing: 10) {
            RoundedRectangle(cornerRadius: 4)
                .fill(LinearGradient(colors: [.gray, .black], startPoint: .top, endPoint: .bottom))
                .frame(width: 40, height: 40)
            VStack(alignment: .leading, spacing: 2) {
                Text("Eminence Front").font(.system(size: 14, weight: .semibold)).foregroundColor(.white)
                HStack(spacing: 4) {
                    Text("The Who").foregroundColor(.white.opacity(0.7))
                    Text("•").foregroundColor(.green)
                    Text("Lossless").foregroundColor(.green)
                }
                .font(.system(size: 12))
            }
            Spacer()
            Image(systemName: "hifispeaker.and.homepod").foregroundColor(.white.opacity(0.8))
            Image(systemName: "pause.fill").foregroundColor(.white)
        }
        .padding(.horizontal, 12).padding(.vertical, 8)
        .background(Color(red: 0.12, green: 0.18, blue: 0.28))
        .cornerRadius(8)
        .padding(.horizontal, 8)
        .padding(.bottom, 6)
    }

    private var tabBar: some View {
        HStack {
            tab("house.fill", "Home", active: true)
            tab("magnifyingglass", "Search", active: false)
            tab("books.vertical.fill", "Your Library", active: false)
            tab("plus", "Create", active: false)
        }
        .padding(.horizontal, 8)
        .padding(.top, 4)
    }

    private func tab(_ icon: String, _ label: String, active: Bool) -> some View {
        VStack(spacing: 4) {
            Image(systemName: icon).font(.system(size: 20))
            Text(label).font(.system(size: 10))
        }
        .foregroundColor(active ? .white : .gray)
        .frame(maxWidth: .infinity)
    }
}
