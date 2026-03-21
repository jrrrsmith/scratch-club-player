import Foundation

#if os(macOS)
import AppKit
typealias PlatformImage = NSImage
#else
import UIKit
typealias PlatformImage = UIImage
#endif

class Album: ObservableObject, Identifiable {
    let id: UUID
    let type: AlbumType
    let folderURL: URL
    let tracks: [Track]
    @Published var coverArtImage: PlatformImage?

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

    static func loadCoverArt(from url: URL) -> PlatformImage? {
        let names = ["cover.jpg", "cover.jpeg", "cover.png", "artwork.jpg", "artwork.png", "folder.jpg"]
        for name in names {
            let fileURL = url.appendingPathComponent(name)
            #if os(macOS)
            if let image = NSImage(contentsOf: fileURL) { return image }
            #else
            if let data = try? Data(contentsOf: fileURL), let image = UIImage(data: data) { return image }
            #endif
        }
        return nil
    }

    func saveCoverArt(_ image: PlatformImage) {
        #if os(macOS)
        guard let tiffData = image.tiffRepresentation,
              let bitmap = NSBitmapImageRep(data: tiffData),
              let jpegData = bitmap.representation(using: .jpeg, properties: [.compressionFactor: 0.9])
        else { return }
        #else
        guard let jpegData = image.jpegData(compressionQuality: 0.9) else { return }
        #endif
        try? jpegData.write(to: coverArtURL)
        DispatchQueue.main.async { self.coverArtImage = image }
    }
}
