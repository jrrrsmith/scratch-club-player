import Foundation

enum AlbumType {
    case music
    case beats

    var displayName: String {
        switch self {
        case .music: return "Music"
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
