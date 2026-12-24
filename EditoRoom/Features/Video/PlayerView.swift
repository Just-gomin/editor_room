import AVKit
import SwiftUI

/// 시스템 플레이어(AVPlayerViewController): 탐색, 속도, 음량, 자막, 전체 화면, PiP가 들어 있어요.
struct PlayerView: UIViewControllerRepresentable {
    let session: PlaybackSession
    /// 오디오는 화면이 비어 있어서 아이콘을 보여 주고 PiP를 꺼요.
    var isAudio = false

    func makeUIViewController(context: Context) -> AVPlayerViewController {
        let controller = AVPlayerViewController()
        controller.player = session.player
        controller.allowsPictureInPicturePlayback = !isAudio
        controller.canStartPictureInPictureAutomaticallyFromInline = !isAudio
        controller.updatesNowPlayingInfoCenter = true
        controller.speeds = [0.5, 0.75, 1, 1.25, 1.5, 2].map { AVPlaybackSpeed(rate: $0, localizedName: Self.speedName($0)) }
        controller.view.backgroundColor = .clear
        controller.delegate = context.coordinator
        if isAudio, let overlay = controller.contentOverlayView {
            // 시스템이 가운데에 그리는 QuickTime 그림을 덮어요. 재생 컨트롤은 이 위에 그려져요.
            overlay.backgroundColor = UIColor(RoomColor.bgMedia)
            let artwork = UIHostingController(rootView: AudioArtwork()).view!
            artwork.backgroundColor = .clear
            artwork.translatesAutoresizingMaskIntoConstraints = false
            overlay.addSubview(artwork)
            NSLayoutConstraint.activate([
                artwork.centerXAnchor.constraint(equalTo: overlay.centerXAnchor),
                artwork.topAnchor.constraint(equalTo: overlay.safeAreaLayoutGuide.topAnchor, constant: RoomSpace.space6 * 4),
            ])
        }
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

/// 오디오를 재생할 때 플레이어 뒤에 보이는 그림. 재생 버튼과 겹치지 않게 위쪽에 둬요.
struct AudioArtwork: View {
    var body: some View {
        RoomIcon(name: "waveform", style: .display)
            .foregroundStyle(RoomColor.wood)
            .frame(width: 96, height: 96)
            .background(RoomColor.bgSubtle, in: RoundedRectangle(cornerRadius: RoomRadius.lg))
            .environment(\.colorScheme, .dark)
            .accessibilityHidden(true)
    }
}

#Preview("오디오 그림") {
    AudioArtwork()
}
