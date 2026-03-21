import Foundation

struct Track: Identifiable, Hashable {
    let id: UUID
    let url: URL
    let displayName: String
    let bpm: Double?
    let trackNumber: Int?
    let duration: TimeInterval?

    static func == (lhs: Track, rhs: Track) -> Bool { lhs.id == rhs.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
}
