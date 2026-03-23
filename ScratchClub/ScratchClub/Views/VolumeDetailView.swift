import SwiftUI

struct VolumeDetailView: View {
    let volume: Volume

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                ForEach(volume.albums) { album in
                    AlbumSectionView(album: album, volume: volume)
                }
            }
            .padding(24)
        }
        .navigationTitle("Season \(volume.season) · Volume \(volume.number)")
        #if os(macOS)
        .navigationSubtitle(volume.displayName)
        #endif
    }
}
