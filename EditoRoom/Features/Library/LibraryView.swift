import EditoRoomCore
import SwiftUI
import UniformTypeIdentifiers

/// 첫 화면: 최근 파일, 필터, 검색, 파일 열기
/// `accessory`는 아래 막대 위에 붙는 자리예요(앱이 광고 배너를 넣어요).
struct LibraryView<Accessory: View>: View {
    private let accessory: Accessory

    init(@ViewBuilder accessory: () -> Accessory) {
        self.accessory = accessory()
    }

    @Environment(LibraryStore.self) private var library
    @Environment(\.fileNavigator) private var navigator
    @Environment(\.backupStore) private var backups

    @State private var filter: LibraryFilter = .all
    @State private var query = ""
    @State private var isImportingFile = false
    @State private var isImportingFolder = false
    @State private var newDocument: URL?
    @State private var backedUp: Set<UUID> = []

    private var items: [RecentFile] { library.recent.filtered(filter, query: query) }

    var body: some View {
        // 파일 앱·메일처럼 시스템 목록(plain)에 행을 펼쳐요. 제목·검색·필터도 목록 안의 줄이라 함께 스크롤돼요.
        List {
            Group {
                header
                SearchField(text: $query)
                filters
                if items.isEmpty {
                    emptyState
                } else {
                    Text(filter == .favorites ? "즐겨찾기" : "최근")
                        .roomText(.caption)
                        .foregroundStyle(RoomColor.inkMuted)
                        .padding(.top, RoomSpace.space2)
                        .accessibilityAddTraits(.isHeader)
                }
            }
            .listRowSeparator(.hidden)
            .listRowBackground(RoomColor.bgApp)
            .listRowInsets(EdgeInsets(top: RoomSpace.space3, leading: RoomSpace.space4, bottom: 0, trailing: RoomSpace.space4))
            rows
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .environment(\.defaultMinListRowHeight, 0)
        .scrollDismissesKeyboard(.immediately)
        .background(RoomColor.bgApp)
        .toolbar(.hidden, for: .navigationBar)
        .safeAreaInset(edge: .bottom) { bottomBar }
        .onAppear { refreshBackups() }
        .fileMover(isPresented: Binding(get: { newDocument != nil }, set: { if !$0 { newDocument = nil } }),
                   file: newDocument) { result in
            if case .success(let url) = result { navigator.openURL(url) }
        }
    }

    // MARK: 머리

    private var header: some View {
        HStack(spacing: 0) {
            (Text(verbatim: "editor") + Text(verbatim: "·").foregroundStyle(RoomColor.wood) + Text(verbatim: "room"))
                .roomText(.display)
                .foregroundStyle(RoomColor.ink)
                .accessibilityLabel(Text(verbatim: "editoroom"))
                .accessibilityAddTraits(.isHeader)
            Spacer()
            IconButton(systemName: "square.and.pencil", label: "새 파일") {
                newDocument = navigator.makeBlankDocument()
            }
            .keyboardShortcut("n")
            IconButton(systemName: "gearshape", label: "설정") { navigator.showSettings() }
                .keyboardShortcut(",")
        }
        .padding(.top, RoomSpace.space2)
    }

    private var filters: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: RoomSpace.space2) {
                ForEach(LibraryFilter.allCases) { option in
                    Button {
                        filter = option
                    } label: {
                        RoomChip(title: Text(option.label), isSelected: filter == option)
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(filter == option ? .isSelected : [])
                }
            }
        }
        .scrollClipDisabled()
    }

    private var rows: some View {
        ForEach(items) { file in
            Button {
                navigator.openRecent(file.id)
            } label: {
                LibraryRow(name: file.name, kind: file.kind, isFolder: file.isFolder,
                           meta: meta(for: file), isEdited: backedUp.contains(file.id), isFavorite: file.isFavorite)
            }
            .listRowInsets(EdgeInsets())
            .listRowBackground(RoomColor.bgApp)
            .listRowSeparatorTint(RoomColor.border)
            .swipeActions(edge: .leading) {
                Button {
                    library.toggleFavorite(file.id)
                } label: {
                    Label(file.isFavorite ? "즐겨찾기 해제" : "즐겨찾기", systemImage: file.isFavorite ? "star.slash" : "star")
                }
                .tint(RoomColor.wood)
            }
            .swipeActions(edge: .trailing) {
                Button(role: .destructive) {
                    library.remove(file.id)
                } label: {
                    Label("목록에서 지우기", systemImage: "minus.circle")
                }
                .tint(RoomColor.danger)
            }
            .contextMenu {
                Button {
                    library.toggleFavorite(file.id)
                } label: {
                    Label(file.isFavorite ? "즐겨찾기 해제" : "즐겨찾기", systemImage: file.isFavorite ? "star.slash" : "star")
                }
                Button(role: .destructive) {
                    library.remove(file.id)
                } label: {
                    Label("목록에서 지우기", systemImage: "minus.circle")
                }
            }
        }
    }

    @ViewBuilder
    private var emptyState: some View {
        if !query.isEmpty {
            EmptyState(systemName: "magnifyingglass", title: "찾는 파일이 없어요", message: "다른 이름이나 내용으로 찾아 보세요.")
        } else if library.entries.isEmpty {
            EmptyState(systemName: "tray", title: "아직 연 파일이 없어요",
                       message: "아래 '파일 열기'로 마크다운, 코드, 사진을 열어 보세요. 연 파일은 여기에 모여요.")
        } else {
            EmptyState(systemName: "line.3.horizontal.decrease", title: "이 분류에는 파일이 없어요")
        }
    }

    // MARK: 아래 막대

    private var bottomBar: some View {
        VStack(spacing: 0) {
            accessory
            bottomButtons
                .padding(.horizontal, RoomSpace.space4)
        }
        .padding(.vertical, RoomSpace.space2)
        .roomBar(edge: .bottom)
    }

    private var bottomButtons: some View {
        HStack(spacing: RoomSpace.space2) {
            Button {
                isImportingFile = true
            } label: {
                HStack(spacing: RoomSpace.space2) {
                    RoomIcon(name: "doc.badge.plus", style: .callout)
                    Text("파일 열기")
                }
            }
            .buttonStyle(PrimaryButtonStyle(expands: true))
            .keyboardShortcut("o")
            .fileImporter(isPresented: $isImportingFile, allowedContentTypes: [.item]) { result in
                if case .success(let url) = result { navigator.openURL(url) }
            }

            Button {
                isImportingFolder = true
            } label: {
                RoomIcon(name: "folder", style: .body)
            }
            .buttonStyle(OutlineIconButtonStyle())
            .accessibilityLabel(Text("폴더 열기"))
            .keyboardShortcut("o", modifiers: [.command, .shift])
            .fileImporter(isPresented: $isImportingFolder, allowedContentTypes: [.folder]) { result in
                if case .success(let url) = result { navigator.openURL(url) }
            }
        }
    }

    private func meta(for file: RecentFile) -> String {
        MetaFormat.join([
            file.isFolder ? String(localized: "폴더") : file.folder,
            MetaFormat.time(file.openedAt),
            file.size.map(MetaFormat.size),
        ])
    }

    private func refreshBackups() {
        backedUp = Set(backups.all().map(\.id))
    }
}

extension LibraryFilter {
    var label: LocalizedStringKey {
        switch self {
        case .all: "전체"
        case .documents: "문서"
        case .code: "코드"
        case .media: "사진·영상"
        case .favorites: "즐겨찾기"
        }
    }
}

/// 검색 칸(회색 바탕, 40pt)
struct SearchField: View {
    @Binding var text: String

    var body: some View {
        HStack(spacing: RoomSpace.space2) {
            RoomIcon(name: "magnifyingglass", style: .callout)
                .foregroundStyle(RoomColor.inkMuted)
            TextField(text: $text) {
                Text("파일 이름, 내용 검색").foregroundStyle(RoomColor.inkMuted)
            }
            .roomText(.body)
            .foregroundStyle(RoomColor.ink)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
            .submitLabel(.search)
            if !text.isEmpty {
                Button {
                    text = ""
                } label: {
                    RoomIcon(name: "xmark.circle.fill", style: .callout)
                        .foregroundStyle(RoomColor.inkFaint)
                        .frame(width: 32, height: 40)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text("검색어 지우기"))
            }
        }
        .padding(.horizontal, RoomSpace.space3)
        .frame(minHeight: 40)
        .background(RoomColor.bgSubtle, in: RoundedRectangle(cornerRadius: RoomRadius.md))
        .frame(minHeight: 44)
    }
}

/// 목록 한 줄: 배지, 이름, 메타, 저장 안 됨 점
struct LibraryRow: View {
    let name: String
    let kind: FileKind
    var isFolder = false
    let meta: String
    var isEdited = false
    var isFavorite = false

    var body: some View {
        HStack(spacing: RoomSpace.space3) {
            FileBadge(name: name, kind: kind, isFolder: isFolder)
            VStack(alignment: .leading, spacing: 0) {
                Text(verbatim: name)
                    .roomText(.body)
                    .foregroundStyle(RoomColor.ink)
                    .lineLimit(1)
                    .truncationMode(.middle)
                Text(verbatim: meta)
                    .roomText(.caption)
                    .foregroundStyle(RoomColor.inkMuted)
                    .lineLimit(1)
            }
            // 목록 구분선을 이름이 시작하는 곳에 맞춰요.
            .alignmentGuide(.listRowSeparatorLeading) { $0[.leading] }
            Spacer(minLength: 0)
            if isFavorite {
                RoomIcon(name: "star.fill", style: .caption)
                    .foregroundStyle(RoomColor.wood)
                    .accessibilityLabel(Text("즐겨찾기"))
            }
            if isEdited { EditedDot() }
        }
        .padding(.horizontal, RoomSpace.space4)
        .frame(minHeight: 52)
        // 구분선은 파일 앱·메일처럼 오른쪽 끝까지 그어요.
        .alignmentGuide(.listRowSeparatorTrailing) { $0[.trailing] }
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}

extension LibraryView where Accessory == EmptyView {
    init() { self.init { EmptyView() } }
}

#Preview("파일 목록 · 라이트") {
    LibraryPreview()
}

#Preview("파일 목록 · 다크") {
    LibraryPreview().preferredColorScheme(.dark)
}

#Preview("파일 목록 · iPad", traits: .landscapeLeft) {
    NavigationSplitView {
        LibraryPreview()
    } detail: {
        EmptyState(systemName: "doc", title: "파일을 골라 주세요")
    }
}

private struct LibraryPreview: View {
    @State private var store: LibraryStore = {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("preview-library")
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let store = LibraryStore(fileURL: dir.appendingPathComponent("recent.json"))
        for name in ["README.md", "index.html", "main.py", "IMG_2041.png", "clip.mp4", "package.json"] {
            let url = dir.appendingPathComponent(name)
            try? Data("sample".utf8).write(to: url)
            _ = try? store.record(url: url)
        }
        return store
    }()

    var body: some View {
        NavigationStack { LibraryView() }
            .environment(store)
    }
}
