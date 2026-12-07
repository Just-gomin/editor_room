import AVKit
import SwiftUI

struct VideoSpike: View {
    @State private var player: AVPlayer?
    @State private var url: URL?
    @State private var importing = false
    @State private var resolution: CGSize?
    @State private var seekMs: Double?
    @State private var message = ""

    var body: some View {
        SpikeScreen("5. 영상", note: "1080p MP4를 골라 재생하고, ±10초로 구간을 이동해 봐요.") {
            SpikeButton("영상 열기") { importing = true }
            if let resolution {
                let ok = max(resolution.width, resolution.height) >= 1920
                MetricRow(label: "해상도", value: "\(Int(resolution.width))×\(Int(resolution.height))", ok: ok)
            }
            MetricRow(label: "구간 이동", value: seekMs.map { String(format: "%.0fms", $0) } ?? "-")
            SpikeMessage(text: message)
            if let player {
                VideoPlayer(player: player)
                    .aspectRatio(16 / 9, contentMode: .fit)
                    .background(RoomColor.bgMedia)
                    .clipShape(RoundedRectangle(cornerRadius: RoomRadius.lg))
                HStack(spacing: RoomSpace.space2) {
                    SpikeButton("-10초") { seek(by: -10) }
                    SpikeButton("재생·멈춤") { player.timeControlStatus == .playing ? player.pause() : player.play() }
                    SpikeButton("+10초") { seek(by: 10) }
                }
            }
        }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.movie]) { result in
            switch result {
            case .success(let picked): Task { await open(picked) }
            case .failure(let error): message = "열지 못했어요: \(error.localizedDescription)"
            }
        }
        .onDisappear(perform: close)
    }

    private func open(_ picked: URL) async {
        close()
        // 재생하는 동안 보안 범위 접근을 유지해요.
        _ = picked.startAccessingSecurityScopedResource()
        url = picked
        let asset = AVURLAsset(url: picked)
        do {
            if let track = try await asset.loadTracks(withMediaType: .video).first {
                let (size, transform) = try await track.load(.naturalSize, .preferredTransform)
                let rect = CGRect(origin: .zero, size: size).applying(transform)
                resolution = CGSize(width: abs(rect.width), height: abs(rect.height))
            }
            player = AVPlayer(playerItem: AVPlayerItem(asset: asset))
            message = ""
        } catch {
            message = "영상을 읽지 못했어요: \(error.localizedDescription)"
        }
    }

    private func seek(by seconds: Double) {
        guard let player else { return }
        let target = max(0, player.currentTime().seconds + seconds)
        let start = Date()
        player.seek(to: CMTime(seconds: target, preferredTimescale: 600), toleranceBefore: .zero, toleranceAfter: .zero) { done in
            guard done else { return }
            DispatchQueue.main.async { seekMs = Date().timeIntervalSince(start) * 1000 }
        }
    }

    private func close() {
        player?.pause()
        player = nil
        url?.stopAccessingSecurityScopedResource()
        url = nil
    }
}
