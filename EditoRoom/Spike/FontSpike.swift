import SwiftUI
import UIKit

struct FontSpike: View {
    static let faces = [
        "Pretendard-Regular", "Pretendard-Medium", "Pretendard-SemiBold", "Pretendard-Bold",
        "JetBrainsMono-Regular", "JetBrainsMono-Medium", "JetBrainsMono-SemiBold", "JetBrainsMono-Bold",
    ]

    private let swatches: [(String, Color)] = [
        ("bgApp", RoomColor.bgApp), ("bgSurface", RoomColor.bgSurface), ("bgSunken", RoomColor.bgSunken),
        ("bgSubtle", RoomColor.bgSubtle), ("ink", RoomColor.ink), ("inkMuted", RoomColor.inkMuted),
        ("primary", RoomColor.primary), ("primaryStrong", RoomColor.primaryStrong), ("wood", RoomColor.wood),
        ("edited", RoomColor.edited), ("danger", RoomColor.danger), ("border", RoomColor.border),
    ]

    var body: some View {
        SpikeScreen("7. 글꼴·다크", note: "굵기 4단계가 서로 달라 보이는지, 다크 모드에서 색이 토큰대로 바뀌는지 봐요.") {
            ForEach(Self.faces, id: \.self) { face in
                MetricRow(label: face, value: UIFont(name: face, size: 16) == nil ? "없음" : "등록됨",
                          ok: UIFont(name: face, size: 16) != nil)
            }
            ForEach(Self.faces, id: \.self) { face in
                Text(face.hasPrefix("Pretendard") ? "편집실에서 파일을 열어요 \(face)" : "let room = \"편집실\" // \(face)")
                    .font(.custom(face, size: RoomTextStyle.body.size, relativeTo: .body))
                    .foregroundStyle(RoomColor.ink)
            }
            HStack(alignment: .top, spacing: RoomSpace.space2) {
                palette.environment(\.colorScheme, .light)
                palette.environment(\.colorScheme, .dark)
            }
        }
    }

    private var palette: some View {
        VStack(alignment: .leading, spacing: RoomSpace.space1) {
            ForEach(swatches, id: \.0) { name, color in
                HStack(spacing: RoomSpace.space2) {
                    RoundedRectangle(cornerRadius: RoomRadius.sm)
                        .fill(color)
                        .frame(width: 24, height: 24)
                        .overlay(RoundedRectangle(cornerRadius: RoomRadius.sm).stroke(RoomColor.border, lineWidth: RoomStroke.hair))
                    Text(name)
                        .roomText(.caption)
                        .foregroundStyle(RoomColor.ink)
                }
            }
        }
        .padding(RoomSpace.space3)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoomColor.bgSurface, in: RoundedRectangle(cornerRadius: RoomRadius.md))
    }
}
