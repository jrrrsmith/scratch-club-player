#if os(macOS)
import AVFoundation
import CoreMedia
import Foundation

@MainActor
class ConversionManager: ObservableObject {

    @Published var isConverting = false
    @Published var progress: Double = 0
    @Published var currentFile = ""
    @Published var completedCount = 0
    @Published var totalCount = 0
    @Published var errors: [String] = []

    func convert(rootURL: URL) async {
        isConverting = true
        progress = 0
        completedCount = 0
        errors = []

        let wavFiles = findWAVFiles(in: rootURL)
        totalCount = wavFiles.count

        guard totalCount > 0 else {
            isConverting = false
            return
        }

        for url in wavFiles {
            currentFile = url.lastPathComponent
            await convertToALAC(url: url)
            completedCount += 1
            progress = Double(completedCount) / Double(totalCount)
        }

        isConverting = false
    }

    // MARK: - Private

    private func findWAVFiles(in url: URL) -> [URL] {
        guard let enumerator = FileManager.default.enumerator(
            at: url, includingPropertiesForKeys: nil
        ) else { return [] }

        var result: [URL] = []
        for case let fileURL as URL in enumerator {
            guard fileURL.pathExtension.lowercased() == "wav" else { continue }
            let alacURL = fileURL.deletingPathExtension().appendingPathExtension("m4a")
            if !FileManager.default.fileExists(atPath: alacURL.path) {
                result.append(fileURL)
            }
        }
        return result
    }

    private func convertToALAC(url: URL) async {
        let outputURL = url.deletingPathExtension().appendingPathExtension("m4a")
        try? FileManager.default.removeItem(at: outputURL)

        let asset = AVURLAsset(url: url)

        do {
            let audioTracks = try await asset.loadTracks(withMediaType: .audio)
            guard let audioTrack = audioTracks.first else { return }

            // Read source format to preserve sample rate and channel count
            let descriptions = try await audioTrack.load(.formatDescriptions)
            let asbd = (descriptions.first).flatMap {
                CMAudioFormatDescriptionGetStreamBasicDescription($0)?.pointee
            }
            let sampleRate = asbd?.mSampleRate ?? 44100
            let channels = asbd.map { Int($0.mChannelsPerFrame) } ?? 2

            let reader = try AVAssetReader(asset: asset)
            let readerOutput = AVAssetReaderTrackOutput(track: audioTrack, outputSettings: [
                AVFormatIDKey: kAudioFormatLinearPCM,
                AVLinearPCMIsBigEndianKey: false,
                AVLinearPCMIsFloatKey: false,
                AVLinearPCMBitDepthKey: 16
            ])
            reader.add(readerOutput)

            let writer = try AVAssetWriter(outputURL: outputURL, fileType: .m4a)
            let writerInput = AVAssetWriterInput(mediaType: .audio, outputSettings: [
                AVFormatIDKey: kAudioFormatAppleLossless,
                AVEncoderBitDepthHintKey: 16,
                AVSampleRateKey: sampleRate,
                AVNumberOfChannelsKey: channels
            ])
            writer.add(writerInput)

            guard reader.startReading() else {
                errors.append("\(url.lastPathComponent): could not start reading")
                return
            }
            writer.startWriting()
            writer.startSession(atSourceTime: .zero)

            await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
                let queue = DispatchQueue(label: "alac-convert", qos: .utility)
                writerInput.requestMediaDataWhenReady(on: queue) {
                    while writerInput.isReadyForMoreMediaData {
                        if let sample = readerOutput.copyNextSampleBuffer() {
                            writerInput.append(sample)
                        } else {
                            writerInput.markAsFinished()
                            writer.finishWriting { continuation.resume() }
                            return
                        }
                    }
                }
            }

            if let err = writer.error {
                errors.append("\(url.lastPathComponent): \(err.localizedDescription)")
                try? FileManager.default.removeItem(at: outputURL)
            }

        } catch {
            errors.append("\(url.lastPathComponent): \(error.localizedDescription)")
        }
    }
}
#endif
