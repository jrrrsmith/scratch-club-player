import SwiftUI

struct SidebarView: View {
    @EnvironmentObject var library: LibraryStore
    @Binding var selectedVolume: Volume?

    #if os(iOS)
    @StateObject private var coverGenerator = CoverGenerator()
    #endif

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
            #if os(macOS)
            ToolbarItem {
                Button(action: { library.showConversionPanel = true }) {
                    Image(systemName: "waveform.badge.magnifyingglass")
                }
                .help("Convert WAV files to Apple Lossless")
                .disabled(library.rootURL == nil)
            }
            #endif
            #if os(iOS)
            ToolbarItem {
                if coverGenerator.isGenerating {
                    ProgressView(value: coverGenerator.progress)
                        .frame(width: 60)
                } else {
                    Button(action: {
                        let volumes = library.seasons.flatMap { $0.volumes }
                        Task { await coverGenerator.generate(for: volumes) }
                    }) {
                        Image(systemName: "photo.badge.plus")
                    }
                    .disabled(library.seasons.isEmpty)
                }
            }
            #endif
        }
    }
}

struct VolumeRow: View {
    let volume: Volume

    private var coverAlbum: Album? {
        volume.musicAlbum ?? volume.beatsAlbum
    }

    var body: some View {
        HStack(spacing: 10) {
            if let album = coverAlbum {
                CoverArtView(album: album)
                    .frame(width: 40, height: 40)
                    .cornerRadius(6)
            } else {
                Image(systemName: "record.circle")
                    .frame(width: 40, height: 40)
                    .foregroundStyle(.secondary)
            }
            Text(volume.displayName)
        }
    }
}
