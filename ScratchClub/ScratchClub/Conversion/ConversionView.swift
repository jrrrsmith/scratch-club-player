#if os(macOS)
import SwiftUI

struct ConversionView: View {
    @EnvironmentObject var library: LibraryStore
    @StateObject private var manager = ConversionManager()
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("Convert to Apple Lossless")
                .font(.title2.bold())

            Text("Converts WAV files to ALAC (.m4a), reducing file size by ~50% while preserving full audio quality. Already-converted files are skipped.")
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            Divider()

            if manager.isConverting {
                VStack(alignment: .leading, spacing: 12) {
                    ProgressView(value: manager.progress)
                    HStack {
                        Text(manager.currentFile)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .truncationMode(.middle)
                        Spacer()
                        Text("\(manager.completedCount) / \(manager.totalCount)")
                            .foregroundStyle(.secondary)
                            .monospacedDigit()
                    }
                    .font(.caption)
                }
            } else if manager.completedCount > 0 {
                Label(
                    "\(manager.completedCount) file\(manager.completedCount == 1 ? "" : "s") converted",
                    systemImage: "checkmark.circle.fill"
                )
                .foregroundStyle(.green)
            }

            if !manager.errors.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Errors (\(manager.errors.count))")
                        .font(.caption.bold())
                        .foregroundStyle(.red)
                    ScrollView {
                        VStack(alignment: .leading, spacing: 4) {
                            ForEach(manager.errors, id: \.self) { error in
                                Text(error)
                                    .font(.caption.monospaced())
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .frame(maxHeight: 100)
                    .padding(8)
                    .background(.red.opacity(0.05))
                    .clipShape(RoundedRectangle(cornerRadius: 6))
                }
            }

            Spacer()

            HStack {
                Button("Done") { dismiss() }
                    .disabled(manager.isConverting)

                Spacer()

                Button(action: startConversion) {
                    Label(
                        manager.isConverting ? "Converting…" : "Start Conversion",
                        systemImage: "arrow.triangle.2.circlepath"
                    )
                }
                .buttonStyle(.borderedProminent)
                .disabled(manager.isConverting || library.rootURL == nil)
            }
        }
        .padding(24)
        .frame(width: 480, height: 300)
    }

    private func startConversion() {
        guard let rootURL = library.rootURL else { return }
        Task { await manager.convert(rootURL: rootURL) }
    }
}
#endif
