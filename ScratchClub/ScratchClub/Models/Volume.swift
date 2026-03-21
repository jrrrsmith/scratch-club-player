import Foundation

class Volume: ObservableObject, Identifiable, Hashable {
    let id: UUID
    let season: Int
    let number: Int
    let musicAlbum: Album?
    let beatsAlbum: Album?

    init(season: Int, number: Int, musicAlbum: Album?, beatsAlbum: Album?) {
        self.id = UUID()
        self.season = season
        self.number = number
        self.musicAlbum = musicAlbum
        self.beatsAlbum = beatsAlbum
    }

    var displayName: String { "Volume \(number)" }

    var albums: [Album] {
        [musicAlbum, beatsAlbum].compactMap { $0 }
    }

    static func == (lhs: Volume, rhs: Volume) -> Bool { lhs.id == rhs.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
}
