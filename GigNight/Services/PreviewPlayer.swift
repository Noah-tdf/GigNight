import AVFoundation
import Observation

/// Plays 30-second iTunes previews. One shared player so only one song plays at a time.
@MainActor
@Observable
final class PreviewPlayer {
    static let shared = PreviewPlayer()

    private(set) var currentTrackID: Int?
    private(set) var isPlaying = false

    @ObservationIgnored private var player: AVPlayer?
    @ObservationIgnored private var endObserver: NSObjectProtocol?

    func toggle(_ track: ITunesTrack) {
        if currentTrackID == track.id {
            isPlaying ? pause() : resume()
            return
        }
        guard let url = track.previewUrl else { return }

        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .default)
        try? AVAudioSession.sharedInstance().setActive(true)

        let item = AVPlayerItem(url: url)
        if let endObserver { NotificationCenter.default.removeObserver(endObserver) }
        endObserver = NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime, object: item, queue: .main
        ) { [weak self] _ in
            Task { @MainActor in self?.stop() }
        }

        if let player {
            player.replaceCurrentItem(with: item)
        } else {
            player = AVPlayer(playerItem: item)
        }
        player?.play()
        currentTrackID = track.id
        isPlaying = true
    }

    func isPlaying(_ track: ITunesTrack) -> Bool {
        currentTrackID == track.id && isPlaying
    }

    func pause() {
        player?.pause()
        isPlaying = false
    }

    func resume() {
        player?.play()
        isPlaying = true
    }

    func stop() {
        player?.pause()
        player?.replaceCurrentItem(with: nil)
        currentTrackID = nil
        isPlaying = false
    }
}
