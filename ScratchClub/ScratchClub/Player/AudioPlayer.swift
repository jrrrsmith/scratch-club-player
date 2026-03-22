import AVFoundation
import Foundation
#if os(iOS)
import AVFAudio
import MediaPlayer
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

    override init() {
        super.init()
        #if os(iOS)
        setupRemoteCommands()
        #endif
    }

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
            #if os(iOS)
            updateNowPlayingInfo()
            #endif
        } catch {
            print("AudioPlayer error: \(error.localizedDescription) — \(track.url.lastPathComponent)")
        }
    }

    #if os(iOS)
    private func setupRemoteCommands() {
        let center = MPRemoteCommandCenter.shared()

        center.playCommand.addTarget { [weak self] _ in
            guard let self, let p = self.player, !p.isPlaying else { return .commandFailed }
            p.play(); self.isPlaying = true; self.startTimer()
            self.updateNowPlayingInfo()
            return .success
        }
        center.pauseCommand.addTarget { [weak self] _ in
            guard let self, let p = self.player, p.isPlaying else { return .commandFailed }
            p.pause(); self.isPlaying = false; self.stopTimer()
            self.updateNowPlayingInfo()
            return .success
        }
        center.nextTrackCommand.addTarget { [weak self] _ in
            self?.nextTrack(); return .success
        }
        center.previousTrackCommand.addTarget { [weak self] _ in
            self?.previousTrack(); return .success
        }
        center.changePlaybackPositionCommand.addTarget { [weak self] event in
            guard let self, let e = event as? MPChangePlaybackPositionCommandEvent else { return .commandFailed }
            self.seek(to: e.positionTime)
            self.updateNowPlayingInfo()
            return .success
        }
    }

    private func updateNowPlayingInfo() {
        var info: [String: Any] = [:]
        info[MPMediaItemPropertyTitle] = currentTrack?.displayName ?? ""
        info[MPMediaItemPropertyAlbumTitle] = currentAlbum?.type.displayName ?? ""
        info[MPNowPlayingInfoPropertyElapsedPlaybackTime] = player?.currentTime ?? 0
        info[MPMediaItemPropertyPlaybackDuration] = player?.duration ?? 0
        info[MPNowPlayingInfoPropertyPlaybackRate] = player?.isPlaying == true ? 1.0 : 0.0

        if let image = currentAlbum?.coverArtImage {
            let artwork = MPMediaItemArtwork(boundsSize: image.size) { _ in image }
            info[MPMediaItemPropertyArtwork] = artwork
        }

        MPNowPlayingInfoCenter.default().nowPlayingInfo = info
    }
    #endif

    private func startTimer() {
        stopTimer()
        progressTimer = Timer.scheduledTimer(withTimeInterval: 0.25, repeats: true) { [weak self] _ in
            guard let self else { return }
            self.currentTime = self.player?.currentTime ?? 0
            #if os(iOS)
            self.updateNowPlayingInfo()
            #endif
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
