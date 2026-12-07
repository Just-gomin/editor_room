// 0단계 검증 화면 공통 부품. 1단계에서 Spike 폴더째 지워요.
import SwiftUI

/// '다른 앱으로 열기'와 공유로 들어온 파일 URL을 화면에 넘겨요.
@Observable
final class OpenInbox {
    var lastURL: URL?
    func receive(_ url: URL) { lastURL = url }
}

struct SpikeScreen<Content: View>: View {
    let title: String
    let note: String
    @ViewBuilder var content: Content

    init(_ title: String, note: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.note = note
        self.content = content()
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: RoomSpace.space3) {
                Text(note)
                    .roomText(.callout)
                    .foregroundStyle(RoomColor.inkMuted)
                content
            }
            .padding(RoomSpace.space4)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(RoomColor.bgApp)
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// 측정값 한 줄. ok가 있으면 통과·실패를 붙여요.
struct MetricRow: View {
    let label: String
    let value: String
    var ok: Bool?

    var body: some View {
        HStack(spacing: RoomSpace.space2) {
            Text(label)
                .roomText(.callout)
                .foregroundStyle(RoomColor.inkMuted)
            Spacer(minLength: RoomSpace.space2)
            Text(value)
                .roomText(.code)
                .foregroundStyle(RoomColor.ink)
                .lineLimit(2)
                .multilineTextAlignment(.trailing)
            if let ok {
                Text(ok ? "통과" : "실패")
                    .roomText(.caption)
                    .foregroundStyle(ok ? RoomColor.primaryStrong : RoomColor.danger)
                    .padding(.horizontal, RoomSpace.space2)
                    .padding(.vertical, RoomSpace.space1)
                    .background(ok ? RoomColor.primarySoft : RoomColor.bgSubtle,
                                in: RoundedRectangle(cornerRadius: RoomRadius.sm))
            }
        }
        .frame(minHeight: 44)
    }
}

struct SpikeButton: View {
    let title: String
    let action: () -> Void

    init(_ title: String, action: @escaping () -> Void) {
        self.title = title
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            Text(title)
                .roomText(.callout)
                .padding(.horizontal, RoomSpace.space4)
                .frame(minWidth: 44, minHeight: 44)
        }
        .buttonStyle(SpikeButtonStyle())
    }
}

private struct SpikeButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(isEnabled ? RoomColor.onPrimary : RoomColor.inkFaint)
            .background(isEnabled ? RoomColor.primary : RoomColor.bgSubtle,
                        in: RoundedRectangle(cornerRadius: RoomRadius.md))
            .opacity(configuration.isPressed ? 0.8 : 1)
    }
}

struct SpikeMessage: View {
    let text: String
    var body: some View {
        if !text.isEmpty {
            Text(text)
                .roomText(.callout)
                .foregroundStyle(RoomColor.ink)
                .padding(RoomSpace.space3)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoomColor.bgSunken, in: RoundedRectangle(cornerRadius: RoomRadius.md))
        }
    }
}

extension Duration {
    var milliseconds: Double {
        Double(components.seconds) * 1000 + Double(components.attoseconds) / 1e15
    }
}
