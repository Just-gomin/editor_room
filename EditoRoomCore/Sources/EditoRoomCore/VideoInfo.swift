import Foundation

/// 영상·오디오 파일에서 읽은 값. 읽기(AVFoundation)는 앱이 하고, 여기서는 보여 줄 글자로 정리만 해요.
public struct VideoInfo: Equatable, Sendable {
    public var duration: Double?
    /// 트랙의 원래 크기(회전 전).
    public var naturalWidth: Int?
    public var naturalHeight: Int?
    /// 90°나 270° 회전이면 가로·세로를 바꿔서 보여 줘요.
    public var isRotatedQuarter: Bool
    public var frameRate: Double?
    public var videoCodec: String?
    public var audioCodec: String?
    public var fileSize: Int64?
    public var createdAt: Date?
    public var subtitleLanguages: [String]
    public var chapters: [Chapter]

    public struct Chapter: Equatable, Sendable, Identifiable {
        public var title: String
        public var start: Double
        public var id: Double { start }

        public init(title: String, start: Double) {
            self.title = title
            self.start = start
        }
    }

    public init(duration: Double? = nil, naturalWidth: Int? = nil, naturalHeight: Int? = nil, isRotatedQuarter: Bool = false,
                frameRate: Double? = nil, videoCodec: String? = nil, audioCodec: String? = nil, fileSize: Int64? = nil,
                createdAt: Date? = nil, subtitleLanguages: [String] = [], chapters: [Chapter] = []) {
        self.duration = duration
        self.naturalWidth = naturalWidth
        self.naturalHeight = naturalHeight
        self.isRotatedQuarter = isRotatedQuarter
        self.frameRate = frameRate
        self.videoCodec = videoCodec
        self.audioCodec = audioCodec
        self.fileSize = fileSize
        self.createdAt = createdAt
        self.subtitleLanguages = subtitleLanguages
        self.chapters = chapters
    }

    /// 보이는 방향 그대로의 해상도: `1920 × 1080`, 세로 영상이면 `1080 × 1920`.
    public var resolution: String? {
        guard let w = naturalWidth, let h = naturalHeight, w > 0, h > 0 else { return nil }
        return isRotatedQuarter ? "\(h) × \(w)" : "\(w) × \(h)"
    }

    /// `30fps`, `29.97fps`. 소수 둘째 자리까지, 끝의 0은 지워요.
    public var frameRateText: String? {
        guard let rate = frameRate, rate.isFinite, rate > 0 else { return nil }
        return Self.trimmed(rate) + "fps"
    }

    /// `H.264 / AAC`. 한쪽만 있으면 그것만.
    public var codecText: String? {
        let parts = [videoCodec.map(Self.codecName), audioCodec.map(Self.codecName)].compactMap { $0 }
        return parts.isEmpty ? nil : parts.joined(separator: " / ")
    }

    /// FourCC를 사람이 아는 이름으로. 모르는 코드는 그대로 둬요.
    public static func codecName(_ fourCC: String) -> String {
        let code = fourCC.trimmingCharacters(in: .whitespaces)
        switch code.lowercased() {
        case "avc1", "avc3": return "H.264"
        case "hvc1", "hev1": return "HEVC"
        case "dvh1", "dvhe": return "Dolby Vision"
        case "av01": return "AV1"
        case "vp09": return "VP9"
        case "mp4v": return "MPEG-4"
        case "jpeg": return "Motion JPEG"
        case "ap4h", "ap4x", "apch", "apcn", "apcs", "apco": return "ProRes"
        case "mp4a", "aac": return "AAC"
        case "ac-3": return "AC-3"
        case "ec-3": return "E-AC-3"
        case "alac": return "ALAC"
        case "lpcm", "sowt", "twos": return "PCM"
        case ".mp3", "mp3": return "MP3"
        case "opus": return "Opus"
        case "flac": return "FLAC"
        default: return code
        }
    }

    /// 32비트 FourCC 값을 글자로: 0x61766331 → "avc1"
    public static func fourCC(_ value: UInt32) -> String {
        let bytes = [24, 16, 8, 0].map { UInt8((value >> $0) & 0xFF) }
        let printable = bytes.allSatisfy { $0 >= 0x20 && $0 < 0x7F }
        return printable ? String(decoding: bytes, as: UTF8.self) : String(value)
    }

    static func trimmed(_ value: Double) -> String {
        var text = String(format: "%.2f", value)
        while text.hasSuffix("0") { text.removeLast() }
        if text.hasSuffix(".") { text.removeLast() }
        return text
    }

    /// 정보 표의 행. 이름은 화면에서 번역할 키예요.
    public enum Field: String, CaseIterable, Sendable {
        case duration, resolution, frameRate, codec, size, created, subtitles
    }

    /// 보여 줄 행. 값이 없는 행은 빼요. 자막은 없으면 `nil` 대신 빈 문자열로 남겨 '없음'을 보이게 해요.
    /// 오디오는 자막이 없으니 `includesSubtitles`를 꺼요.
    public func rows(includesSubtitles: Bool = true, dateText: (Date) -> String) -> [(field: Field, value: String)] {
        var rows: [(Field, String?)] = [
            (.duration, duration.map(MetaFormat.duration)),
            (.resolution, resolution),
            (.frameRate, frameRateText),
            (.codec, codecText),
            (.size, fileSize.map(MetaFormat.size)),
            (.created, createdAt.map(dateText)),
        ]
        if includesSubtitles { rows.append((.subtitles, subtitleLanguages.joined(separator: ", "))) }
        return rows.compactMap { field, value in value.map { (field, $0) } }
    }

    /// 지금 재생 위치가 속한 구간.
    public func chapter(at time: Double) -> Chapter? {
        chapters.last { $0.start <= time + 0.01 }
    }
}
