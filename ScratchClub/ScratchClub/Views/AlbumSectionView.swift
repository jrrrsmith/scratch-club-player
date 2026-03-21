import SwiftUI

#if os(macOS)
import UniformTypeIdentifiers
#else
import PhotosUI
#endif

struct AlbumSectionView: View {
    @ObservedObject var album: Album
    let volume: Volume
    @EnvironmentObject var player: AudioPlayer

    #if os(macOS)
    @State private var isDropTargeted = false
    #else
    @State private var selectedPhotoItem: PhotosPickerItem?
    #endif

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            albumHeader
            Divider()
            trackList
        }
        .background(.background)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .shadow(color: .black.opacity(0.08), radius: 4, x: 0, y: 2)
    }

    // MARK: - Header

    private var albumHeader: some View {
        HStack(spacing: 16) {
            coverArtSection

            VStack(alignment: .leading, spacing: 6) {
                Text(album.type.displayName)
                    .font(.title2.bold())
                Text("Season \(volume.season) · Volume \(volume.number)")
                    .foregroundStyle(.secondary)
                Text("\(album.tracks.count) track\(album.tracks.count == 1 ? "" : "s")")
                    .foregroundStyle(.secondary)
                    .font(.caption)

                Button(action: playAlbum) {
                    Label("Play", systemImage: "play.fill")
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
                .disabled(album.tracks.isEmpty)
            }

            Spacer()
        }
        .padding(16)
    }

    @ViewBuilder
    private var coverArtSection: some View {
        #if os(macOS)
        CoverArtView(album: album)
            .frame(width: 100, height: 100)
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(isDropTargeted ? Color.accentColor : Color.clear, lineWidth: 2)
            )
            .onDrop(of: [.image], isTargeted: $isDropTargeted, perform: handleDrop)
            .help("Drag an image here to set cover art")
        #else
        PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
            CoverArtView(album: album)
                .frame(width: 100, height: 100)
        }
        .onChange(of: selectedPhotoItem) { _, item in
            guard let item else { return }
            Task {
                if let data = try? await item.loadTransferable(type: Data.self),
                   let image = UIImage(data: data) {
                    album.saveCoverArt(image)
                }
            }
        }
        #endif
    }

    // MARK: - Track List

    private var trackList: some View {
        ForEach(Array(album.tracks.enumerated()), id: \.element.id) { index, track in
            TrackRowView(
                track: track,
                index: index + 1,
                isPlaying: player.currentTrack?.id == track.id,
                onPlay: { player.play(track: track, in: album) }
            )

            if index < album.tracks.count - 1 {
                Divider().padding(.leading, 56)
            }
        }
    }

    // MARK: - Actions

    private func playAlbum() {
        guard let first = album.tracks.first else { return }
        player.play(track: first, in: album)
    }

    #if os(macOS)
    private func handleDrop(providers: [NSItemProvider]) -> Bool {
        guard let provider = providers.first else { return false }
        provider.loadObject(ofClass: NSImage.self) { object, _ in
            if let image = object as? NSImage {
                album.saveCoverArt(image)
            }
        }
        return true
    }
    #endif
}
