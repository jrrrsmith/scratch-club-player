import SwiftUI

struct ContentView: View {
    @EnvironmentObject var library: LibraryStore
    @EnvironmentObject var player: AudioPlayer
    @State private var selectedVolume: Volume?

    var body: some View {
        VStack(spacing: 0) {
            if library.rootURL == nil {
                WelcomeView()
            } else {
                NavigationSplitView {
                    SidebarView(selectedVolume: $selectedVolume)
                } detail: {
                    if let volume = selectedVolume {
                        VolumeDetailView(volume: volume)
                    } else {
                        ContentUnavailableView(
                            "No Volume Selected",
                            systemImage: "record.circle",
                            description: Text("Choose a volume from the sidebar to browse its tracks.")
                        )
                    }
                }
                .navigationSplitViewStyle(.balanced)
            }

            if player.currentTrack != nil {
                PlayerBarView()
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.easeInOut(duration: 0.25), value: player.currentTrack != nil)
        #if os(macOS)
        .frame(minWidth: 860, minHeight: 520)
        .sheet(isPresented: $library.showConversionPanel) {
            ConversionView()
                .environmentObject(library)
        }
        #endif
        #if os(iOS)
        .fileImporter(
            isPresented: $library.showFolderPicker,
            allowedContentTypes: [.folder],
            allowsMultipleSelection: false
        ) { result in
            guard case .success(let urls) = result, let url = urls.first else { return }
            library.handlePickedFolder(url)
        }
        #endif
    }
}
