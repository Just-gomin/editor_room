import EditoRoomCore
import SwiftUI

/// 앱 전체 상태: 최근 파일, 백업, 설정, 화면 이동
@MainActor
@Observable
final class AppModel {
    let library: LibraryStore
    let backups: BackupStore
    let settings = AppSettings()
    let pro = ProStore()
    let ads = AdsController()

    /// iPhone(좁은 화면) 이동 경로
    var path: [Route] = []
    /// iPad 오른쪽 칸
    var selection: Route?
    var detailPath: [Route] = []
    var isSplit = false
    var errorMessage: String?
    var isShowingSettings = false

    /// 이번 실행 동안 연 파일·폴더의 접근 권한을 열어 둬요(영상 재생, 폴더 탐색, 같은 폴더 사진).
    @ObservationIgnored private var access: [String: ScopedAccess] = [:]

    init() {
        let support = (try? FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask,
                                                     appropriateFor: nil, create: true))
            ?? FileManager.default.temporaryDirectory
        let root = support.appendingPathComponent("EditoRoom", isDirectory: true)
        library = LibraryStore(fileURL: root.appendingPathComponent("recent.json"))
        backups = BackupStore(directory: root.appendingPathComponent("Backups", isDirectory: true))
    }

    var navigator: FileNavigator {
        FileNavigator(
            openRecent: { [weak self] id in self?.openRecent(id) },
            openInFolder: { [weak self] item, folder in self?.open(item, inFolder: folder) },
            openURL: { [weak self] url in self?.open(url) },
            makeBlankDocument: { [weak self] in self?.makeBlankDocument() },
            showSettings: { [weak self] in self?.isShowingSettings = true }
        )
    }

    // MARK: 열기

    /// 파일 앱, 다른 앱으로 열기, 드래그 앤 드롭으로 받은 파일·폴더
    func open(_ url: URL) {
        keepAccess(url)
        do {
            let entry = try library.record(url: url)
            show(route(for: entry, url: url, folder: nil), pushing: false)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func openRecent(_ id: UUID) {
        do {
            let url = try library.resolve(id)
            keepAccess(url)
            let entry = try library.record(url: url)
            show(route(for: entry, url: url, folder: nil), pushing: false)
        } catch {
            errorMessage = String(localized: "파일을 찾을 수 없어요. 옮겨졌거나 지워졌을 수 있어요.")
        }
    }

    /// 폴더 화면 안에서 고른 항목은 그 위에 쌓아요.
    func open(_ item: URL, inFolder folder: URL) {
        let isFolder = FolderListing.isDirectory(item)
        if isFolder {
            show(.folder(OpenedFolder(url: item)), pushing: true)
            return
        }
        do {
            let entry = try library.record(url: item)
            show(route(for: entry, url: item, folder: folder), pushing: true)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// 새 문서: 사용자가 고른 위치로 옮긴 빈 파일을 열어요.
    func makeBlankDocument() -> URL? {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        let url = folder.appendingPathComponent(String(localized: "새 문서") + ".md")
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            try Data().write(to: url)
            return url
        } catch {
            errorMessage = error.localizedDescription
            return nil
        }
    }

    private func route(for entry: RecentFile, url: URL, folder: URL?) -> Route {
        if entry.isFolder { return .folder(OpenedFolder(url: url)) }
        return .file(OpenedFile(id: entry.id, url: url, bookmark: entry.bookmark, kind: entry.kind, folder: folder))
    }

    private func show(_ route: Route, pushing: Bool) {
        if isSplit {
            if pushing, selection != nil {
                detailPath.append(route)
            } else {
                selection = route
                detailPath = []
            }
        } else {
            if pushing {
                path.append(route)
            } else {
                path = [route]
            }
        }
    }

    /// 좁은 화면 ↔ 넓은 화면이 바뀌면 지금 연 화면을 옮겨 줘요.
    func setSplit(_ split: Bool) {
        guard split != isSplit else { return }
        isSplit = split
        if split {
            if let first = path.first {
                selection = first
                detailPath = Array(path.dropFirst())
            }
            path = []
        } else {
            if let selection {
                path = [selection] + detailPath
            }
            selection = nil
            detailPath = []
        }
    }

    private func keepAccess(_ url: URL) {
        let key = url.standardizedFileURL.path
        if access[key] == nil {
            access[key] = ScopedAccess(url)
        }
    }

    // MARK: 드래그 앤 드롭

    func handleDrop(_ providers: [NSItemProvider]) -> Bool {
        guard let provider = providers.first else { return false }
        _ = provider.loadInPlaceFileRepresentation(forTypeIdentifier: "public.item") { url, inPlace, _ in
            guard let url else { return }
            // 제자리에서 못 열면 임시 복사본이 와요. 사라지기 전에 앱 안으로 옮겨 둬요.
            let target: URL
            if inPlace {
                target = url
            } else {
                let folder = FileManager.default.temporaryDirectory
                    .appendingPathComponent("Dropped-\(UUID().uuidString)", isDirectory: true)
                target = folder.appendingPathComponent(url.lastPathComponent)
                try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
                try? FileManager.default.copyItem(at: url, to: target)
            }
            Task { @MainActor in self.open(target) }
        }
        return true
    }
}
