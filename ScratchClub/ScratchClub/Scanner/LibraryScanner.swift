import AVFoundation
import Foundation

enum LibraryScanner {

    static func scan(rootURL: URL) -> [Season] {
        let fm = FileManager.default

        guard let volumeFolders = try? fm.contentsOfDirectory(
            at: rootURL,
            includingPropertiesForKeys: [.isDirectoryKey],
            options: .skipsHiddenFiles
        ) else { return [] }

        // Build map: season → volume number → Volume
        var volumeMap: [Int: [Int: Volume]] = [:]

        for folderURL in volumeFolders {
            guard isDirectory(folderURL) else { continue }
            let folderName = folderURL.lastPathComponent
            guard let parsed = FolderNameParser.parseVolume(from: folderName) else { continue }

            let albums = scanAlbums(in: folderURL)
            let musicAlbum = albums.first(where: { $0.type == .music })
            let beatsAlbum = albums.first(where: { $0.type == .beats })

            // Skip volumes with no recognisable albums
            guard musicAlbum != nil || beatsAlbum != nil else { continue }

            let volume = Volume(
                season: parsed.season,
                number: parsed.volume,
                musicAlbum: musicAlbum,
                beatsAlbum: beatsAlbum
            )

            if volumeMap[parsed.season] == nil { volumeMap[parsed.season] = [:] }
            volumeMap[parsed.season]![parsed.volume] = volume
        }

        return volumeMap
            .sorted { $0.key < $1.key }
            .map { (seasonNum, volumes) in
                let sorted = volumes.sorted { $0.key < $1.key }.map { $0.value }
                return Season(number: seasonNum, volumes: sorted)
            }
    }

    // MARK: - Private

    private static func scanAlbums(in volumeURL: URL) -> [Album] {
        let fm = FileManager.default

        guard let subfolders = try? fm.contentsOfDirectory(
            at: volumeURL,
            includingPropertiesForKeys: [.isDirectoryKey],
            options: .skipsHiddenFiles
        ) else { return [] }

        var albums: [Album] = []

        for subURL in subfolders {
            guard isDirectory(subURL) else { continue }
            let name = subURL.lastPathComponent
            guard let albumType = FolderNameParser.albumType(from: name) else { continue }
            // Take the first folder of each type
            guard !albums.contains(where: { $0.type == albumType }) else { continue }

            let tracks = scanTracks(in: subURL)
            guard !tracks.isEmpty else { continue }

            albums.append(Album(type: albumType, folderURL: subURL, tracks: tracks))
        }

        return albums
    }

    private static func scanTracks(in albumURL: URL) -> [Track] {
        let fm = FileManager.default
        let audioExtensions = Set(["wav", "mp3", "aiff", "aif", "m4a", "flac"])

        guard let contents = try? fm.contentsOfDirectory(
            at: albumURL,
            includingPropertiesForKeys: [.isDirectoryKey],
            options: .skipsHiddenFiles
        ) else { return [] }

        var tracks: [Track] = []

        for fileURL in contents {
            // Only files, not subdirectories (ignores STEMS, DRUM KITS, etc.)
            guard !isDirectory(fileURL) else { continue }
            let ext = fileURL.pathExtension.lowercased()
            guard audioExtensions.contains(ext) else { continue }

            let filename = fileURL.deletingPathExtension().lastPathComponent
            let (displayName, bpm, trackNumber) = FolderNameParser.parseTrackName(filename)
            let duration: TimeInterval? = {
                guard let f = try? AVAudioFile(forReading: fileURL) else { return nil }
                let secs = Double(f.length) / f.fileFormat.sampleRate
                return secs.isFinite && secs > 0 ? secs : nil
            }()

            tracks.append(Track(
                id: UUID(),
                url: fileURL,
                displayName: displayName,
                bpm: bpm,
                trackNumber: trackNumber,
                duration: duration
            ))
        }

        // Natural sort by filename preserves track numbering
        return tracks.sorted {
            $0.url.lastPathComponent.localizedStandardCompare($1.url.lastPathComponent) == .orderedAscending
        }
    }

    private static func isDirectory(_ url: URL) -> Bool {
        (try? url.resourceValues(forKeys: [.isDirectoryKey]))?.isDirectory == true
    }
}
