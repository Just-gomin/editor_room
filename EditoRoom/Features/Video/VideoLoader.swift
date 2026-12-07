import AVFoundation
import EditoRoomCore
import Foundation

/// AVFoundation으로 영상 정보를 읽어 `VideoInfo`로 넘겨요.
enum VideoLoader {
    static func info(for asset: AVURLAsset) async -> VideoInfo {
        var info = VideoInfo()
        let url = asset.url

        if let duration = try? await asset.load(.duration).seconds, duration.isFinite {
            info.duration = duration
        }

        if let track = try? await asset.loadTracks(withMediaType: .video).first {
            if let (size, transform, rate, formats) = try? await track.load(.naturalSize, .preferredTransform, .nominalFrameRate, .formatDescriptions) {
                info.naturalWidth = Int(abs(size.width).rounded())
                info.naturalHeight = Int(abs(size.height).rounded())
                // 90°·270° 회전은 b·c 성분만 남아요.
                info.isRotatedQuarter = abs(transform.b) == 1 && abs(transform.c) == 1
                info.frameRate = rate > 0 ? Double(rate) : nil
                if let format = formats.first {
                    info.videoCodec = VideoInfo.fourCC(CMFormatDescriptionGetMediaSubType(format))
                }
            }
        }

        if let track = try? await asset.loadTracks(withMediaType: .audio).first,
           let format = try? await track.load(.formatDescriptions).first {
            info.audioCodec = VideoInfo.fourCC(CMFormatDescriptionGetMediaSubType(format))
        }

        if let group = try? await asset.loadMediaSelectionGroup(for: .legible) {
            info.subtitleLanguages = group.options
                .filter { !$0.hasMediaCharacteristic(.containsOnlyForcedSubtitles) }
                .map(\.displayName)
        }

        info.chapters = await chapters(of: asset)

        let values = ScopedFile.withAccess(url) {
            try? url.resourceValues(forKeys: [.fileSizeKey, .creationDateKey])
        }
        info.fileSize = values?.fileSize.map(Int64.init)
        if let created = try? await asset.load(.creationDate)?.load(.dateValue) {
            info.createdAt = created
        } else {
            info.createdAt = values?.creationDate
        }
        return info
    }

    private static func chapters(of asset: AVURLAsset) async -> [VideoInfo.Chapter] {
        guard let locales = try? await asset.load(.availableChapterLocales), !locales.isEmpty else { return [] }
        let preferred = Locale.preferredLanguages.map { Locale(identifier: $0).language.languageCode?.identifier ?? $0 }
        guard let groups = try? await asset.loadChapterMetadataGroups(bestMatchingPreferredLanguages: preferred) else { return [] }
        var chapters: [VideoInfo.Chapter] = []
        for (index, group) in groups.enumerated() {
            let titleItem = AVMetadataItem.metadataItems(from: group.items, filteredByIdentifier: .commonIdentifierTitle).first
            let title = (try? await titleItem?.load(.stringValue)) ?? nil
            let start = group.timeRange.start.seconds
            guard start.isFinite else { continue }
            chapters.append(.init(title: title ?? String(index + 1), start: start))
        }
        return chapters
    }
}
