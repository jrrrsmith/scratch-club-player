import Foundation
import AppKit

enum AlbumType: String {
    case music
    case beats

    var displayName: String {
        switch self {
        case .music: return "Scratch Music"
        case .beats: return "Beats"
        }
    }

    var icon: String {
        switch self {
        case .music: return "music.note"
        case .beats: return "waveform"
        }
    }
}

class Album: ObservableObject, Identifiable {
    let id: UUID
    let type: AlbumType
    let folderURL: URL
    let tracks: [Track]
    @Published var coverArtImage: NSImage?

    var coverArtURL: URL {
        folderURL.appendingPathComponent("cover.jpg")
    }

    init(id: UUID = UUID(), type: AlbumType, folderURL: URL, tracks: [Track]) {
        self.id = id
        self.type = type
        self.folderURL = folderURL
        self.tracks = tracks
        self.coverArtImage = Self.loadCoverArt(from: folderURL)
    }

    static func loadCoverArt(from url: URL) -> NSImage? {
        let names = ["cover.jpg", "cover.jpeg", "cover.png", "artwork.jpg", "artwork.png", "folder.jpg"]
        for name in names {
            let fileURL = url.appendingPathComponent(name)
            if let image = NSImage(contentsOf: fileURL) {
                return image
            }
        }
        return nil
    }

    func saveCoverArt(_ image: NSImage) {
        guard let tiffData = image.tiffRepresentation,
              let bitmap = NSBitmapImageRep(data: tiffData),
              let jpegData = bitmap.representation(using: .jpeg, properties: [.compressionFactor: 0.9])
        else { return }
        try? jpegData.write(to: coverArtURL)
        DispatchQueue.main.async { self.coverArtImage = image }
    }
}
