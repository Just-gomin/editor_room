import SwiftUI
import EditoRoomCore

/// 파일 종류 배지(MD, HTML, PY…). 40×22, 고정폭 글꼴.
struct FileBadge: View {
    let name: String
    let kind: FileKind
    var isFolder = false

    var body: some View {
        Group {
            if isFolder {
                RoomIcon(name: "folder", style: .callout)
                    .foregroundStyle(RoomColor.wood)
            } else {
                Text(verbatim: FileKind.badge(fileName: name))
                    .font(.custom("JetBrainsMono-SemiBold", size: RoomTextStyle.caption.size - 2, relativeTo: .caption2))
                    .foregroundStyle(Self.color(kind.badgeTone(fileName: name)))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
        }
        .frame(width: 40, height: 22)
        .background(RoomColor.bgSunken, in: RoundedRectangle(cornerRadius: RoomRadius.sm))
        .accessibilityHidden(true)
    }

    static func color(_ tone: BadgeTone) -> Color {
        switch tone {
        case .tag: RoomColor.synTag
        case .attr: RoomColor.synAttr
        case .type: RoomColor.synType
        case .string: RoomColor.synString
        case .keyword: RoomColor.synKeyword
        case .muted: RoomColor.inkMuted
        case .primary: RoomColor.primaryStrong
        }
    }
}
