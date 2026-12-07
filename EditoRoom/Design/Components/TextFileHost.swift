import EditoRoomCore
import SwiftUI

/// 텍스트 파일 화면의 공통 틀: 읽기, 백업 복구 안내, 저장 오류, 떠날 때 백업
struct TextFileHost<Content: View>: View {
    let file: OpenedFile
    @ViewBuilder let content: (TextFileModel) -> Content

    @Environment(\.backupStore) private var backups
    @Environment(LibraryStore.self) private var library
    @Environment(AppSettings.self) private var settings
    @Environment(\.scenePhase) private var scenePhase
    @State private var model: TextFileModel?

    var body: some View {
        Group {
            if let model {
                switch model.state {
                case .loading:
                    loading
                case .ready:
                    VStack(spacing: 0) {
                        if let restored = model.restoredBackupAt {
                            RestoreBanner(date: restored, model: model)
                        }
                        content(model)
                    }
                    .alert(Text("저장하지 못했어요"), isPresented: Binding(
                        get: { model.lastSaveError != nil },
                        set: { if !$0 { model.clearSaveError() } }
                    )) {
                        Button("확인", role: .cancel) {}
                    } message: {
                        Text("편집 내용은 앱 안에 백업해 두었어요. \(model.lastSaveError ?? "")")
                    }
                case .notText:
                    EmptyState(systemName: "doc.questionmark", title: "텍스트 파일이 아니에요",
                               message: "이 파일은 글자로 읽을 수 없어요. 다른 앱으로 열어 보세요.")
                case .failed(let message):
                    EmptyState(systemName: "exclamationmark.triangle", title: "파일을 읽지 못했어요")
                        .overlay(alignment: .bottom) {
                            Text(verbatim: message).roomText(.caption).foregroundStyle(RoomColor.inkMuted).padding()
                        }
                }
            } else {
                loading
            }
        }
        .background(RoomColor.bgApp)
        .task {
            guard model == nil else { return }
            let created = TextFileModel(id: file.id, url: file.url, bookmark: file.bookmark, backups: backups)
            created.autosave = settings.autosave
            model = created
            await created.load()
            if created.state == .ready {
                library.setSnippet(file.id, created.document.savedText)
            }
        }
        .onChange(of: model?.attributes.modifiedAt) { old, new in
            // 저장(직접 또는 자동)으로 파일이 바뀌면 최근 목록 정보도 맞춰요.
            guard let model, old != nil, new != nil, old != new else { return }
            library.didSave(file.id, size: model.attributes.size, text: model.document.savedText)
        }
        .onChange(of: settings.autosave) { _, new in model?.autosave = new }
        .onChange(of: scenePhase) { _, phase in
            if phase != .active { model?.flushBackup() }
        }
        .onDisappear { model?.flushBackup() }
    }

    private var loading: some View {
        ProgressView()
            .tint(RoomColor.primary)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

/// '지난번 편집 내용을 되살렸어요' 띠
struct RestoreBanner: View {
    let date: Date
    let model: TextFileModel

    var body: some View {
        NoticeBanner(systemName: "clock.arrow.circlepath",
                     message: Text("저장하지 않은 편집 내용을 되살렸어요 · \(MetaFormat.time(date))")) {
            HStack(spacing: RoomSpace.space2) {
                Button("버리기") { model.discardRestoredBackup() }
                    .frame(minHeight: 44)
                Button("유지") { model.dismissRestoreNotice() }
                    .fontWeight(.semibold)
                    .frame(minHeight: 44)
            }
        }
    }
}

/// 제목 아래 메타 줄: 저장 안 됨이면 바뀐 줄 수를, 아니면 폴더·시각·크기
@MainActor
enum FileMeta {
    static func text(for model: TextFileModel, extra: String? = nil) -> (Text, Color) {
        if model.isDirty {
            if let count = model.document.changedLineCount {
                return (Text("저장하지 않은 변경 사항 \(count)개"), RoomColor.edited)
            }
            return (Text("저장하지 않은 변경 사항이 있어요"), RoomColor.edited)
        }
        let line = MetaFormat.join([
            model.url.deletingLastPathComponent().lastPathComponent,
            extra,
            model.attributes.modifiedAt.map { MetaFormat.time($0) },
            model.attributes.size.map(MetaFormat.size),
        ])
        return (Text(verbatim: line), RoomColor.inkMuted)
    }
}

/// 저장 버튼(주 색, 36pt). Cmd+S.
struct SaveButton: View {
    let model: TextFileModel

    var body: some View {
        Button {
            model.save()
        } label: {
            Text("저장")
        }
        .buttonStyle(PrimaryButtonStyle(height: 36))
        .fixedSize()
        .disabled(!model.isDirty)
        .opacity(model.isDirty ? 1 : 0.5)
        .keyboardShortcut("s")
    }
}
