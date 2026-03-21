import SwiftUI

struct SidebarView: View {
    @EnvironmentObject var library: LibraryStore
    @Binding var selectedVolume: Volume?

    var body: some View {
        List(selection: $selectedVolume) {
            if library.isLoading {
                HStack {
                    ProgressView()
                    Text("Scanning…")
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 8)
            } else {
                ForEach(library.seasons) { season in
                    Section(season.displayName) {
                        ForEach(season.volumes) { volume in
                            VolumeRow(volume: volume)
                                .tag(volume)
                        }
                    }
                }
            }
        }
        .listStyle(.sidebar)
        .navigationTitle("Scratch Club")
        .toolbar {
            ToolbarItem {
                Button(action: { library.chooseFolder() }) {
                    Image(systemName: "folder")
                }
                .help("Change Library Folder")
            }
            ToolbarItem {
                Button(action: { library.rescan() }) {
                    Image(systemName: "arrow.clockwise")
                }
                .help("Rescan Library")
            }
        }
    }
}

struct VolumeRow: View {
    let volume: Volume

    var body: some View {
        Label(volume.displayName, systemImage: "record.circle")
    }
}
