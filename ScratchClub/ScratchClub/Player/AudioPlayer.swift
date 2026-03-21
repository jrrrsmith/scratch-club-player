import AVFoundation
import Foundation
#if os(iOS)
import AVFAudio
#endif

class AudioPlayer: NSObject, ObservableObject, AVAudioPlayerDelegate {

    @Published var currentTrack: Track?
    @Published var currentAlbum: Album?
    @Published var isPlaying = false
    @Published var currentTime: TimeInterval = 0
    @Published var duration: TimeInterval = 0
    @Published var volume: Float = 0.8 {
        didSet { player?.volume = volume }
    }
    @Published var isShuffled = false

    private var player: AVAudioPlayer?
    private var queue: [Track] = []
    private var queueIndex: Int = 0
    private var progressTimer: Timer?

    // MARK: - Public API

    func play(track: Track, in album: Album) {
        let albumTracks = album.tracks
        guard let startIndex = albumTracks.firstIndex(where: { $0.id == track.id }) else { return }

        currentAlbum = album

        if isShuffled {
            var shuffled = albumTracks.filter { $0.id != track.id }.shuffled()
            shuffled.insert(track, at: 0)
            queue = shuffled
            queueIndex = 0
        } else {
            queue = albumTracks
            queueIndex = startIndex
        }

        playCurrentQueueItem()
    }

    func togglePlayPause() {
        guard let p = player else { return }
        if p.isPlaying {
            p.pause()
            isPlaying = false
            stopTimer()
        } else {
            p.play()
            isPlaying = true
            startTimer()
        }
    }

    func nextTrack() {
        guard !queue.isEmpty else { return }
        queueIndex = (queueIndex + 1) % queue.count
        playCurrentQueueItem()
    }

    func previousTrack() {
        // If more than 3 seconds in, restart; otherwise go to previous track
        if currentTime > 3 {
            seek(to: 0)
        } else {
            queueIndex = max(0, queueIndex - 1)
            playCurrentQueueItem()
        }
    }

    func seek(to time: TimeInterval) {
        player?.currentTime = time
        currentTime = time
    }

    func toggleShuffle() {
        isShuffled.toggle()
        guard let current = currentTrack, let album = currentAlbum else { return }
        let allTracks = album.tracks
        if isShuffled {
            var shuffled = allTracks.filter { $0.id != current.id }.shuffled()
            shuffled.insert(current, at: 0)
            queue = shuffled
            queueIndex = 0
        } else {
            queue = allTracks
            queueIndex = allTracks.firstIndex(where: { $0.id == current.id }) ?? 0
        }
    }

    // MARK: - Private

    private func playCurrentQueueItem() {
        guard queueIndex < queue.count else { return }
        let track = queue[queueIndex]
        currentTrack = track

        #if os(iOS)
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .default)
        try? AVAudioSession.sharedInstance().setActive(true)
        #endif

        do {
            player = try AVAudioPlayer(contentsOf: track.url)
            player?.delegate = self
            player?.volume = volume
            player?.prepareToPlay()
            player?.play()
            isPlaying = true
            duration = player?.duration ?? 0
            currentTime = 0
            startTimer()
        } catch {
            print("AudioPlayer error: \(error.localizedDescription) — \(track.url.lastPathComponent)")
        }
    }

    private func startTimer() {
        stopTimer()
        progressTimer = Timer.scheduledTimer(withTimeInterval: 0.25, repeats: true) { [weak self] _ in
            self?.currentTime = self?.player?.currentTime ?? 0
        }
    }

    private func stopTimer() {
        progressTimer?.invalidate()
        progressTimer = nil
    }

    // MARK: - AVAudioPlayerDelegate

    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        guard flag else { return }
        let next = queueIndex + 1
        if next < queue.count {
            queueIndex = next
            playCurrentQueueItem()
        } else {
            isPlaying = false
            stopTimer()
        }
    }
}
