import AVFoundation
import AVKit
import EditoRoomCore
import Observation

/// 영상·오디오 하나의 재생 상태. PiP로 화면을 떠나도 재생이 이어지도록 화면보다 오래 살 수 있어요.
@MainActor
@Observable
final class PlaybackSession {
    let url: URL
    let player: AVPlayer
    private(set) var currentTime: Double = 0
    private(set) var isPictureInPictureActive = false
    /// 영상 화면이 떠 있는지. PiP를 끝낼 때 화면으로 돌아갈 수 있는지 판단해요.
    var isScreenVisible = false

    @ObservationIgnored private let access: ScopedAccess
    @ObservationIgnored private var timeObserver: Any?

    /// PiP 중에 화면이 닫히면 여기서 붙잡아 둬요. PiP가 끝나면 놓아요.
    private static var detached: PlaybackSession?

    init(url: URL) {
        self.url = url
        access = ScopedAccess(url)
        player = AVPlayer(playerItem: AVPlayerItem(asset: AVURLAsset(url: url)))
        timeObserver = player.addPeriodicTimeObserver(forInterval: CMTime(value: 1, timescale: 2), queue: .main) { [weak self] time in
            MainActor.assumeIsolated { self?.currentTime = time.seconds.isFinite ? time.seconds : 0 }
        }
    }

    deinit {
        if let timeObserver { player.removeTimeObserver(timeObserver) }
    }

    /// 무음 스위치가 켜져 있어도 소리가 나고, PiP가 되도록 재생용 오디오 세션을 써요.
    static func activateAudioSession(isAudio: Bool) {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: isAudio ? .default : .moviePlayback)
        try? session.setActive(true)
    }

    func seek(to seconds: Double) {
        player.seek(to: CMTime(seconds: seconds, preferredTimescale: 600), toleranceBefore: .zero, toleranceAfter: .zero)
        currentTime = seconds
    }

    func screenDidAppear() {
        isScreenVisible = true
        if Self.detached === self { Self.detached = nil }
    }

    /// 화면을 떠날 때: PiP 중이면 계속 재생, 아니면 멈춰요.
    func screenDidDisappear() {
        isScreenVisible = false
        if isPictureInPictureActive {
            Self.detached = self
        } else {
            player.pause()
        }
    }

    func pictureInPictureDidStart() {
        isPictureInPictureActive = true
    }

    func pictureInPictureDidStop() {
        isPictureInPictureActive = false
        if !isScreenVisible {
            player.pause()
            if Self.detached === self { Self.detached = nil }
        }
    }
}
