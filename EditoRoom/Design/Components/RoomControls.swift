import SwiftUI

/// SF Symbol 아이콘. 굵기는 .medium으로 맞춰요.
struct RoomIcon: View {
    let name: String
    var style: RoomTextStyle = .title

    var body: some View {
        Image(systemName: name)
            .font(style.font)
            .fontWeight(.medium)
    }
}

/// 44×44 아이콘 버튼
struct IconButton: View {
    let systemName: String
    let label: LocalizedStringKey
    var tint: Color = RoomColor.ink
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            RoomIcon(name: systemName)
                .foregroundStyle(tint)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(label))
    }
}

/// 꽉 찬 주 버튼(파일 열기, 저장)
struct PrimaryButtonStyle: ButtonStyle {
    var height: CGFloat = 44
    var expands = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .roomText(.callout)
            .fontWeight(.semibold)
            .foregroundStyle(RoomColor.onPrimary)
            .padding(.horizontal, RoomSpace.space4)
            .frame(maxWidth: expands ? .infinity : nil, minHeight: height)
            .background(RoomColor.primary, in: RoundedRectangle(cornerRadius: RoomRadius.md))
            .opacity(configuration.isPressed ? 0.8 : 1)
            .frame(minHeight: 44)
            .contentShape(Rectangle())
    }
}

/// 테두리만 있는 44×44 버튼(폴더 열기)
struct OutlineIconButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(RoomColor.ink)
            .frame(width: 44, height: 44)
            .overlay(RoundedRectangle(cornerRadius: RoomRadius.md).strokeBorder(RoomColor.borderStrong, lineWidth: RoomStroke.hair))
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

/// 필터·상태 칩. 선택되면 잉크 바탕에 흰 글자.
struct RoomChip<Leading: View>: View {
    let title: Text
    var isSelected = false
    @ViewBuilder var leading: Leading

    var body: some View {
        HStack(spacing: RoomSpace.space1 + 2) {
            leading
            title
        }
        .roomText(.caption)
        .foregroundStyle(isSelected ? RoomColor.bgApp : RoomColor.ink)
        .padding(.horizontal, RoomSpace.space3)
        .frame(minHeight: 30)
        .background(isSelected ? RoomColor.ink : RoomColor.bgSubtle, in: Capsule())
        .frame(minHeight: 44)
        .contentShape(Rectangle())
    }
}

extension RoomChip where Leading == EmptyView {
    init(title: Text, isSelected: Bool = false) {
        self.init(title: title, isSelected: isSelected) { EmptyView() }
    }
}

/// 저장 안 됨 표시: edited 색 6pt 점
struct EditedDot: View {
    var body: some View {
        Circle()
            .fill(RoomColor.edited)
            .frame(width: 6, height: 6)
            .accessibilityLabel(Text("저장 안 됨"))
    }
}

/// 보기/편집처럼 두세 개 중 하나를 고르는 조절기
struct RoomSegmented<Value: Hashable>: View {
    let options: [(Value, LocalizedStringKey)]
    @Binding var selection: Value

    var body: some View {
        HStack(spacing: 2) {
            ForEach(options.indices, id: \.self) { index in
                let (value, label) = options[index]
                let selected = value == selection
                Button {
                    selection = value
                } label: {
                    Text(label)
                        .roomText(.caption)
                        .foregroundStyle(selected ? RoomColor.ink : RoomColor.inkMuted)
                        .padding(.horizontal, RoomSpace.space3)
                        .frame(minHeight: 28)
                        .background {
                            if selected {
                                RoundedRectangle(cornerRadius: RoomRadius.sm)
                                    .fill(RoomColor.bgSurface)
                                    .roomShadow(RoomShadow.page)
                            }
                        }
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
        .padding(.horizontal, 2)
        .background(RoomColor.bgSubtle, in: RoundedRectangle(cornerRadius: RoomRadius.md).inset(by: 6))
    }
}

/// 제목과 메타 정보 두 줄(내비게이션 바 가운데)
struct TitleBlock: View {
    let title: String
    var meta: Text?
    var metaColor: Color = RoomColor.inkMuted
    var isEdited = false
    var titleColor: Color = RoomColor.ink

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: RoomSpace.space1 + 2) {
                Text(verbatim: title)
                    .roomText(.title)
                    .foregroundStyle(titleColor)
                    .lineLimit(1)
                    .truncationMode(.middle)
                if isEdited { EditedDot() }
            }
            if let meta {
                meta
                    .roomText(.caption)
                    .foregroundStyle(metaColor)
                    .lineLimit(1)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

/// 화면 아래 도구 막대의 버튼(아이콘 + 작은 글자)
struct BarButton: View {
    let systemName: String
    let label: LocalizedStringKey
    var tint: Color = RoomColor.ink
    var isOn = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            BarButtonLabel(systemName: systemName, label: label, tint: isOn ? RoomColor.wood : tint)
        }
        .buttonStyle(.plain)
    }
}

struct BarButtonLabel: View {
    let systemName: String
    let label: LocalizedStringKey
    var tint: Color = RoomColor.ink

    var body: some View {
        VStack(spacing: 2) {
            RoomIcon(name: systemName, style: .body)
                .frame(height: 24)
            Text(label).roomText(.caption)
        }
        .foregroundStyle(tint)
        .frame(maxWidth: .infinity, minHeight: 44)
        .contentShape(Rectangle())
    }
}

/// 안내 띠(백업 복구, 오류)
struct NoticeBanner<Actions: View>: View {
    let systemName: String
    let message: Text
    var tint: Color = RoomColor.edited
    @ViewBuilder var actions: Actions

    var body: some View {
        HStack(spacing: RoomSpace.space3) {
            RoomIcon(name: systemName, style: .callout)
                .foregroundStyle(tint)
            message
                .roomText(.callout)
                .foregroundStyle(RoomColor.ink)
                .frame(maxWidth: .infinity, alignment: .leading)
            actions
                .roomText(.callout)
                .foregroundStyle(RoomColor.primaryStrong)
        }
        .padding(.horizontal, RoomSpace.space4)
        .padding(.vertical, RoomSpace.space2)
        .background(RoomColor.bgSunken)
        .overlay(alignment: .bottom) {
            Rectangle().fill(RoomColor.border).frame(height: RoomStroke.hair)
        }
    }
}

/// 빈 화면 안내
struct EmptyState: View {
    let systemName: String
    let title: LocalizedStringKey
    var message: LocalizedStringKey?

    var body: some View {
        VStack(spacing: RoomSpace.space3) {
            RoomIcon(name: systemName, style: .display)
                .foregroundStyle(RoomColor.inkFaint)
            Text(title)
                .roomText(.title)
                .foregroundStyle(RoomColor.ink)
            if let message {
                Text(message)
                    .roomText(.callout)
                    .foregroundStyle(RoomColor.inkMuted)
                    .multilineTextAlignment(.center)
            }
        }
        .padding(RoomSpace.space6)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

/// 위·아래 2pt 구분선이 있는 막대 바탕
extension View {
    func roomBar(edge: VerticalEdge) -> some View {
        background(RoomColor.bgApp)
            .overlay(alignment: edge == .top ? .bottom : .top) {
                Rectangle().fill(RoomColor.border).frame(height: RoomStroke.hair)
            }
    }
}

#Preview("컨트롤 · 라이트") {
    ControlsPreview()
}

#Preview("컨트롤 · 다크") {
    ControlsPreview().preferredColorScheme(.dark)
}

private struct ControlsPreview: View {
    @State private var mode = 0
    var body: some View {
        VStack(spacing: RoomSpace.space4) {
            TitleBlock(title: "README.md", meta: Text(verbatim: "todo-app · 오후 2:02 · 2.4KB"), isEdited: true)
            RoomSegmented(options: [(0, "보기"), (1, "편집")], selection: $mode)
            HStack {
                RoomChip(title: Text("전체"), isSelected: true)
                RoomChip(title: Text("문서"))
            }
            Button("파일 열기") {}.buttonStyle(PrimaryButtonStyle(expands: true))
            FileBadge(name: "notes.md", kind: .markdown)
        }
        .padding()
        .background(RoomColor.bgApp)
    }
}
