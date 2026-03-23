#if os(iOS)
import Foundation

/// Holds the canonical app-wide singletons so the CarPlay scene delegate can access
/// the player and library without needing SwiftUI environment injection.
/// ScratchClubApp initializes its @StateObject wrappers from these instances.
class AppEnvironment {
    static let shared = AppEnvironment()
    let player = AudioPlayer()
    let library = LibraryStore()
    let metadata = MetadataStore()
    private init() {}
}
#endif
