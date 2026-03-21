import SwiftUI

struct TrackRowView: View {
    let track: Track
    let index: Int
    let isPlaying: Bool
    let onPlay: () -> Void

    @EnvironmentObject var metadata: MetadataStore

    @State private var isHovered = false
    @State private var isRenaming = false
    @State private var editName = ""
    @FocusState private var fieldFocused: Bool

    private var displayName: String {
        metadata.displayName(for: track)
    }

    var body: some View {
        HStack(spacing: 12) {
            // Track number / play indicator
            Group {
                if isPlaying {
                    Image(systemName: "waveform")
                        .foregroundStyle(Color.accentColor)
                        .symbolEffect(.variableColor.cumulative)
                } else if isHovered && !isRenaming {
                    Image(systemName: "play.fill")
                        .foregroundStyle(.primary)
                } else {
                    Text("\(index)")
                        .foregroundStyle(.secondary)
                }
            }
            .frame(width: 28, alignment: .trailing)
            .font(.subheadline.monospacedDigit())

            // Name or text field
            if isRenaming {
                TextField("Track name", text: $editName)
                    .textFieldStyle(.plain)
                    .focused($fieldFocused)
                    .onSubmit { commitRename() }
                    #if os(macOS)
                    .onExitCommand { isRenaming = false }
                    #endif
            } else {
                Text(displayName)
                    .fontWeight(isPlaying ? .semibold : .regular)
                    .foregroundStyle(isPlaying ? Color.accentColor : .primary)
                    .lineLimit(1)
            }

            Spacer()

            if let bpm = track.bpm {
                Text("\(Int(bpm)) BPM")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(.secondary.opacity(0.12))
                    .clipShape(Capsule())
            }

            if let duration = track.duration {
                Text(formatDuration(duration))
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
                    .frame(width: 40, alignment: .trailing)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(
            isPlaying
                ? Color.accentColor.opacity(0.07)
                : isHovered ? Color.secondary.opacity(0.06) : Color.clear
        )
        .contentShape(Rectangle())
        .onTapGesture {
            guard !isRenaming else { return }
            onPlay()
        }
        #if os(macOS)
        .onHover { isHovered = $0 }
        #endif
        .contextMenu {
            Button("Rename Track") {
                editName = displayName
                isRenaming = true
            }

            if metadata.customName(for: track) != nil {
                Divider()
                Button("Reset to Original Name") {
                    metadata.setCustomName(nil, for: track)
                }
            }
        }
        .onChange(of: isRenaming) { _, renaming in
            if renaming { fieldFocused = true }
        }
    }

    private func formatDuration(_ seconds: TimeInterval) -> String {
        let m = Int(seconds) / 60
        let s = Int(seconds) % 60
        return String(format: "%d:%02d", m, s)
    }

    private func commitRename() {
        let trimmed = editName.trimmingCharacters(in: .whitespaces)
        metadata.setCustomName(trimmed.isEmpty ? nil : trimmed, for: track)
        isRenaming = false
    }
}
