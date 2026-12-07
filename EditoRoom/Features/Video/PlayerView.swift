import AVKit
import SwiftUI

/// 시스템 플레이어(AVPlayerViewController): 탐색, 속도, 음량, 자막, 전체 화면, PiP가 들어 있어요.
struct PlayerView: UIViewControllerRepresentable {
    let session: PlaybackSession

    func makeUIViewController(context: Context) -> AVPlayerViewController {
        let controller = AVPlayerViewController()
        controller.player = session.player
        controller.allowsPictureInPicturePlayback = true
        controller.canStartPictureInPictureAutomaticallyFromInline = true
        controller.updatesNowPlayingInfoCenter = true
        controller.speeds = [0.5, 0.75, 1, 1.25, 1.5, 2].map { AVPlaybackSpeed(rate: $0, localizedName: Self.speedName($0)) }
        controller.view.backgroundColor = .clear
        controller.delegate = context.coordinator
        return controller
    }

    func updateUIViewController(_ controller: AVPlayerViewController, context: Context) {
        context.coordinator.session = session
        if controller.player !== session.player { controller.player = session.player }
    }

    func makeCoordinator() -> Coordinator { Coordinator(session: session) }

    private static func speedName(_ rate: Float) -> String {
        let text = rate == rate.rounded() ? String(format: "%.0f", rate) : String(format: "%g", rate)
        return text + "×"
    }

    @MainActor
    final class Coordinator: NSObject, AVPlayerViewControllerDelegate {
        var session: PlaybackSession

        init(session: PlaybackSession) {
            self.session = session
        }

        nonisolated func playerViewControllerDidStartPictureInPicture(_: AVPlayerViewController) {
            MainActor.assumeIsolated { session.pictureInPictureDidStart() }
        }

        nonisolated func playerViewControllerDidStopPictureInPicture(_: AVPlayerViewController) {
            MainActor.assumeIsolated { session.pictureInPictureDidStop() }
        }

        /// PiP를 닫을 때 PiP를 연 화면이 아직 떠 있으면 거기로 돌아가요.
        nonisolated func playerViewController(_: AVPlayerViewController,
                                              restoreUserInterfaceForPictureInPictureStopWithCompletionHandler completionHandler: @escaping (Bool) -> Void) {
            MainActor.assumeIsolated { completionHandler(session.isScreenVisible) }
        }

        nonisolated func playerViewControllerShouldAutomaticallyDismissAtPictureInPictureStart(_: AVPlayerViewController) -> Bool {
            false
        }
    }
}
