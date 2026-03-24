import SwiftUI

@main
struct ScratchClubApp: App {
    #if os(iOS)
    // Initialize @StateObject from AppEnvironment.shared so the CarPlay scene delegate
    // and the SwiftUI tree share the exact same object instances.
    @StateObject private var library: LibraryStore
    @StateObject private var player: AudioPlayer
    @StateObject private var metadata: MetadataStore

    init() {
        _library = StateObject(wrappedValue: AppEnvironment.shared.library)
        _player = StateObject(wrappedValue: AppEnvironment.shared.player)
        _metadata = StateObject(wrappedValue: AppEnvironment.shared.metadata)
    }
    #else
    @StateObject private var library = LibraryStore()
    @StateObject private var player = AudioPlayer()
    @StateObject private var metadata = MetadataStore()
    #endif

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(library)
                .environmentObject(player)
                .environmentObject(metadata)
        }
        #if os(macOS)
        .windowStyle(.titleBar)
        .windowToolbarStyle(.unified(showsTitle: true))
        .defaultSize(width: 1050, height: 700)
        .commands {
            CommandGroup(after: .appInfo) {
                Button("Choose Library Folder…") {
                    library.chooseFolder()
                }
                .keyboardShortcut("o", modifiers: .command)

                Button("Rescan Library") {
                    library.rescan()
                }
                .keyboardShortcut("r", modifiers: .command)
            }

            CommandGroup(replacing: .newItem) {}

            CommandGroup(after: .toolbar) {
                Divider()
                Button(player.isPlaying ? "Pause" : "Play") {
                    player.togglePlayPause()
                }
                .keyboardShortcut(" ", modifiers: [])
                .disabled(player.currentTrack == nil)

                Button("Next Track") {
                    player.nextTrack()
                }
                .keyboardShortcut(.rightArrow, modifiers: .command)
                .disabled(player.currentTrack == nil)

                Button("Previous Track") {
                    player.previousTrack()
                }
                .keyboardShortcut(.leftArrow, modifiers: .command)
                .disabled(player.currentTrack == nil)
            }
        }
        #endif
    }
}
