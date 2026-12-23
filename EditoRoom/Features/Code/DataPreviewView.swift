import EditoRoomCore
import SwiftUI
import UIKit

/// csv 표, json 트리, rtf 서식 보기. 보기 전용이고 고칠 때는 소스로 넘어가요.
struct DataPreviewView: View {
    let preview: DataPreview
    let model: TextFileModel

    var body: some View {
        switch preview {
        case .table: CSVTableView(text: model.text)
        case .tree: JSONTreeView(text: model.text)
        case .richText: RichTextPreview(model: model)
        }
    }
}

// MARK: csv

private struct CSVTableView: View {
    let text: String

    @State private var table: CSVTable?
    @State private var widths: [Int] = []
    /// 글자 하나의 대략적인 너비. 글자 크기 설정을 따라가요.
    @ScaledMetric(relativeTo: .callout) private var unit: CGFloat = 8

    var body: some View {
        Group {
            if let table {
                if table.rows.isEmpty {
                    EmptyState(systemName: "tablecells", title: "빈 표예요")
                } else {
                    VStack(spacing: 0) {
                        if table.isTruncated {
                            NoticeBanner(systemName: "tablecells",
                                         message: Text("표가 커서 앞부분만 보여요. 전체 내용은 소스에서 볼 수 있어요.")) { EmptyView() }
                        }
                        grid(table)
                    }
                }
            } else {
                ProgressView().tint(RoomColor.primary).frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .background(RoomColor.bgApp)
        .task(id: text) {
            let text = text
            let loaded = await Task.detached(priority: .userInitiated) {
                let table = CSVTable(text: text)
                return (table, table.columnWidths())
            }.value
            guard !Task.isCancelled else { return }
            (table, widths) = loaded
        }
    }

    private func grid(_ table: CSVTable) -> some View {
        GeometryReader { proxy in
            ScrollView([.horizontal, .vertical]) {
                LazyVStack(alignment: .leading, spacing: 0, pinnedViews: .sectionHeaders) {
                    Section {
                        ForEach(1..<max(1, table.rows.count), id: \.self) { index in
                            row(table.rows[index], isHeader: false)
                        }
                    } header: {
                        row(table.rows[0], isHeader: true)
                    }
                }
                .frame(minWidth: proxy.size.width, minHeight: proxy.size.height, alignment: .topLeading)
            }
        }
    }

    private func row(_ cells: [String], isHeader: Bool) -> some View {
        HStack(alignment: .top, spacing: 0) {
            ForEach(widths.indices, id: \.self) { column in
                Text(verbatim: column < cells.count ? cells[column] : "")
                    .roomText(.callout)
                    .fontWeight(isHeader ? .semibold : .regular)
                    .foregroundStyle(RoomColor.ink)
                    .lineLimit(4)
                    .frame(width: CGFloat(widths[column]) * unit, alignment: .leading)
                    .padding(.horizontal, RoomSpace.space3)
                    .padding(.vertical, RoomSpace.space2)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(isHeader ? RoomColor.bgSunken : RoomColor.bgApp)
        .overlay(alignment: .bottom) { Rectangle().fill(RoomColor.border).frame(height: RoomStroke.hair) }
        .textSelection(.enabled)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isHeader ? .isHeader : [])
    }
}

// MARK: json

private struct JSONTreeView: View {
    let text: String

    @State private var result: Result<JSONTree, JSONTree.ParseError>?
    @State private var collapsed: Set<Int> = []
    @State private var visible: [Int] = []

    /// 큰 파일은 처음에 두 단계까지만 펼쳐요.
    private static let expandedLimit = 200

    var body: some View {
        Group {
            switch result {
            case .success(let tree):
                VStack(spacing: 0) {
                    foldButtons(tree)
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 0) {
                            ForEach(visible, id: \.self) { row(tree.nodes[$0], in: tree) }
                        }
                        .padding(.vertical, RoomSpace.space2)
                    }
                }
            case .failure(let error):
                if error.isTooLarge {
                    EmptyState(systemName: "exclamationmark.triangle", title: "json이 너무 커요", message: "소스에서 볼 수 있어요.")
                } else {
                    EmptyState(systemName: "exclamationmark.triangle", title: "json 형식이 맞지 않아요",
                               message: "\(error.line)번째 줄 근처를 소스에서 확인해 주세요.")
                }
            case nil:
                ProgressView().tint(RoomColor.primary).frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .background(RoomColor.bgApp)
        .task(id: text) {
            let text = text
            let loaded = await Task.detached(priority: .userInitiated) { () -> Result<JSONTree, JSONTree.ParseError> in
                do {
                    return .success(try JSONTree(text: text))
                } catch {
                    return .failure(error as? JSONTree.ParseError ?? .init(line: 1))
                }
            }.value
            guard !Task.isCancelled else { return }
            if case .success(let tree) = loaded {
                fold(tree, tree.nodes.count > Self.expandedLimit ? tree.expandable(fromDepth: 2) : [])
            }
            result = loaded
        }
    }

    private func fold(_ tree: JSONTree, _ new: Set<Int>) {
        collapsed = new
        visible = tree.visibleIndices(collapsed: new)
    }

    private func foldButtons(_ tree: JSONTree) -> some View {
        HStack(spacing: RoomSpace.space4) {
            Spacer(minLength: 0)
            Button("모두 펼치기") { fold(tree, []) }
                .frame(minHeight: 44)
            Button("모두 접기") { fold(tree, tree.expandable(fromDepth: 1)) }
                .frame(minHeight: 44)
        }
        .roomText(.callout)
        .foregroundStyle(RoomColor.primaryStrong)
        .padding(.horizontal, RoomSpace.space4)
        .background(RoomColor.bgSunken)
    }

    @ViewBuilder
    private func row(_ node: JSONTree.Node, in tree: JSONTree) -> some View {
        if node.isExpandable {
            let isCollapsed = collapsed.contains(node.id)
            Button {
                fold(tree, isCollapsed ? collapsed.subtracting([node.id]) : collapsed.union([node.id]))
            } label: {
                rowContent(node, isCollapsed: isCollapsed)
            }
            .buttonStyle(.plain)
            .accessibilityValue(Text(isCollapsed ? "접힘" : "펼침"))
        } else {
            rowContent(node, isCollapsed: nil)
                .textSelection(.enabled)
                .accessibilityElement(children: .combine)
        }
    }

    private func rowContent(_ node: JSONTree.Node, isCollapsed: Bool?) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: RoomSpace.space2) {
            Group {
                if let isCollapsed {
                    RoomIcon(name: isCollapsed ? "chevron.right" : "chevron.down", style: .caption)
                }
            }
            .foregroundStyle(RoomColor.inkMuted)
            .frame(width: 16)
            if let label = node.label {
                Text(verbatim: label).foregroundStyle(RoomColor.synType)
            }
            value(node.value)
                .lineLimit(4)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .roomText(.code)
        .frame(minHeight: 44)
        // 깊은 값도 화면 밖으로 밀리지 않게 들여쓰기는 10단계까지만 해요.
        .padding(.leading, CGFloat(min(node.depth, 10)) * RoomSpace.space4)
        .padding(.horizontal, RoomSpace.space4)
        .contentShape(Rectangle())
    }

    private func value(_ value: JSONTree.Value) -> Text {
        switch value {
        case .object(let count): Text(verbatim: "{ \(count) }").foregroundStyle(RoomColor.inkMuted)
        case .array(let count): Text(verbatim: "[ \(count) ]").foregroundStyle(RoomColor.inkMuted)
        case .string(let text): Text(verbatim: "\"\(text)\"").foregroundStyle(RoomColor.synString)
        case .number(let text): Text(verbatim: text).foregroundStyle(RoomColor.synAttr)
        case .bool(let flag): Text(verbatim: flag ? "true" : "false").foregroundStyle(RoomColor.synKeyword)
        case .null: Text(verbatim: "null").foregroundStyle(RoomColor.synKeyword)
        }
    }
}

// MARK: rtf

private struct RichTextPreview: View {
    let model: TextFileModel

    @State private var content: NSAttributedString?
    @State private var failed = false

    var body: some View {
        Group {
            if let content {
                RichTextView(content: content)
            } else if failed {
                EmptyState(systemName: "exclamationmark.triangle", title: "파일을 읽지 못했어요")
            } else {
                ProgressView().tint(RoomColor.primary).frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .task(id: model.text) {
            // 서식은 파일에 저장될 글자 그대로에서 읽어요.
            guard let data = try? model.document.encoded(),
                  let text = try? NSAttributedString(data: data, options: [.documentType: NSAttributedString.DocumentType.rtf],
                                                     documentAttributes: nil) else {
                failed = true
                return
            }
            content = text
        }
    }
}

private struct RichTextView: UIViewRepresentable {
    let content: NSAttributedString

    func makeUIView(context: Context) -> UITextView {
        let view = UITextView()
        view.isEditable = false
        view.isFindInteractionEnabled = true
        view.alwaysBounceVertical = true
        view.textContainerInset = UIEdgeInsets(top: RoomSpace.space4, left: RoomSpace.space3, bottom: RoomSpace.space4, right: RoomSpace.space3)
        // 문서에 정해진 글자 색(대개 검정)이 보이도록 다크 모드에서도 밝은 종이로 보여 줘요.
        view.overrideUserInterfaceStyle = .light
        view.backgroundColor = UIColor(RoomColor.bgApp)
        view.attributedText = content
        return view
    }

    func updateUIView(_ view: UITextView, context: Context) {
        if view.attributedText != content { view.attributedText = content }
    }
}

#Preview("csv 표 · 라이트") {
    CSVTableView(text: "이름,역할,메모\n민,디자인,\"첫 줄\n둘째 줄\"\n준,개발,\n")
}

#Preview("csv 표 · 다크") {
    CSVTableView(text: "이름,역할\n민,디자인\n").preferredColorScheme(.dark)
}

#Preview("json 트리 · 라이트") {
    JSONTreeView(text: #"{"name": "todo-app", "version": 2, "tags": ["a", "b"], "owner": {"id": null, "active": true}}"#)
}

#Preview("json 트리 · 다크 · iPad", traits: .landscapeLeft) {
    JSONTreeView(text: #"{"name": "todo-app", "tags": ["a", "b"]}"#).preferredColorScheme(.dark)
}
