import AVKit
import EditoRoomCore
import SwiftUI

/// 영상 재생(기본 컨트롤). 속도·PiP·정보는 v0.3에서 더해요.
struct VideoScreen: View {
    let file: OpenedFile
    @State private var player: AVPlayer?
    @State private var access: ScopedAccess?
    @State private var duration: String?

    var body: some View {
        VStack(spacing: 0) {
            if let player {
                VideoPlayer(player: player)
            } else {
                ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .background(RoomColor.bgMedia)
        .environment(\.colorScheme, .dark)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(RoomColor.bgMedia, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .principal) {
                TitleBlock(title: file.name, meta: Text(verbatim: MetaFormat.join([
                    file.url.deletingLastPathComponent().lastPathComponent, duration,
                ])))
            }
            ToolbarItem(placement: .topBarTrailing) {
                ShareLink(item: file.url) {
                    RoomIcon(name: "square.and.arrow.up").frame(width: 44, height: 44)
                }
                .accessibilityLabel(Text("공유"))
            }
        }
        .task {
            // 재생하는 동안 파일 접근 권한을 열어 둬요.
            access = ScopedAccess(file.url)
            let asset = AVURLAsset(url: file.url)
            player = AVPlayer(playerItem: AVPlayerItem(asset: asset))
            if let seconds = try? await asset.load(.duration).seconds, seconds.isFinite {
                duration = MetaFormat.duration(seconds)
            }
        }
        .onDisappear { player?.pause() }
    }
}
