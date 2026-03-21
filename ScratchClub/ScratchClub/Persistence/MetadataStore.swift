import Foundation

class MetadataStore: ObservableObject {

    private struct TrackMetadata: Codable {
        var customName: String?
    }

    @Published private var store: [String: TrackMetadata] = [:]

    private let saveURL: URL

    init() {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let dir = appSupport.appendingPathComponent("ScratchClub")
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        saveURL = dir.appendingPathComponent("metadata.json")
        load()
    }

    // MARK: - Public

    func displayName(for track: Track) -> String {
        store[track.url.path]?.customName ?? track.displayName
    }

    func customName(for track: Track) -> String? {
        store[track.url.path]?.customName
    }

    func setCustomName(_ name: String?, for track: Track) {
        let key = track.url.path
        let trimmed = name?.trimmingCharacters(in: .whitespaces)
        let value = (trimmed?.isEmpty == false) ? trimmed : nil

        if let value {
            store[key] = TrackMetadata(customName: value)
        } else {
            store[key] = nil
        }
        save()
    }

    // MARK: - Persistence

    private func load() {
        guard let data = try? Data(contentsOf: saveURL),
              let decoded = try? JSONDecoder().decode([String: TrackMetadata].self, from: data)
        else { return }
        store = decoded
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(store) else { return }
        try? data.write(to: saveURL)
    }
}
