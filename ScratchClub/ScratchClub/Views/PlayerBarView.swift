import SwiftUI

struct PlayerBarView: View {
    @EnvironmentObject var player: AudioPlayer
    @EnvironmentObject var metadata: MetadataStore

    var body: some View {
        VStack(spacing: 0) {
            Divider()

            #if os(iOS)
            VStack(spacing: 6) {
                nowPlayingInfo
                    .frame(maxWidth: .infinity, alignment: .leading)

                controls
            }
            .padding(.horizontal)
            .padding(.vertical, 10)
            #else
            HStack(spacing: 0) {
                nowPlayingInfo
                    .frame(minWidth: 180, maxWidth: 220, alignment: .leading)
                    .padding(.leading, 16)

                Spacer()

                controls
                    .frame(maxWidth: 400)

                Spacer()

                volumeControl
                    .padding(.trailing, 16)
            }
            .padding(.vertical, 10)
            #endif
        }
        .background(.bar)
    }

    // MARK: - Now Playing

    private var nowPlayingInfo: some View {
        HStack(spacing: 10) {
            if let album = player.currentAlbum {
                CoverArtView(album: album)
                    .frame(width: 40, height: 40)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(player.currentTrack.map { metadata.displayName(for: $0) } ?? "Not Playing")
                    .font(.subheadline.weight(.medium))
                    .lineLimit(1)

                if let album = player.currentAlbum {
                    Text(album.type.displayName)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    // MARK: - Transport Controls

    private var controls: some View {
        VStack(spacing: 6) {
            HStack(spacing: 20) {
                Button(action: { player.toggleShuffle() }) {
                    Image(systemName: "shuffle")
                        .foregroundStyle(player.isShuffled ? Color.accentColor : .secondary)
                }
                .buttonStyle(.plain)
                .help("Shuffle")

                Button(action: { player.previousTrack() }) {
                    Image(systemName: "backward.fill")
                }
                .buttonStyle(.plain)
                .help("Previous")

                Button(action: { player.togglePlayPause() }) {
                    Image(systemName: player.isPlaying ? "pause.circle.fill" : "play.circle.fill")
                        .font(.system(size: 32))
                }
                .buttonStyle(.plain)
                .help(player.isPlaying ? "Pause" : "Play")

                Button(action: { player.nextTrack() }) {
                    Image(systemName: "forward.fill")
                }
                .buttonStyle(.plain)
                .help("Next")

                // Spacer to balance shuffle button width
                Color.clear.frame(width: 16, height: 16)
            }

            seekBar
        }
    }

    private var seekBar: some View {
        HStack(spacing: 8) {
            Text(formatTime(player.currentTime))
                .font(.caption.monospacedDigit())
                .foregroundStyle(.secondary)
                .frame(width: 36, alignment: .trailing)

            Slider(
                value: Binding(
                    get: { player.duration > 0 ? player.currentTime / player.duration : 0 },
                    set: { player.seek(to: $0 * player.duration) }
                )
            )
            .controlSize(.mini)

            Text(formatTime(player.duration))
                .font(.caption.monospacedDigit())
                .foregroundStyle(.secondary)
                .frame(width: 36, alignment: .leading)
        }
    }

    // MARK: - Volume

    private var volumeControl: some View {
        HStack(spacing: 6) {
            Image(systemName: player.volume < 0.01 ? "speaker.slash.fill" : "speaker.wave.2.fill")
                .foregroundStyle(.secondary)
                .font(.caption)

            Slider(value: $player.volume, in: 0...1)
                .frame(width: 80)
                .controlSize(.mini)
        }
    }

    // MARK: - Helpers

    private func formatTime(_ time: TimeInterval) -> String {
        guard time.isFinite, !time.isNaN, time >= 0 else { return "0:00" }
        let minutes = Int(time) / 60
        let seconds = Int(time) % 60
        return String(format: "%d:%02d", minutes, seconds)
    }
}
