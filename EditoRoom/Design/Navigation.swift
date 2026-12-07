import EditoRoomCore
import SwiftUI

/// 열린 파일. 화면 사이에 넘기는 값이에요.
struct OpenedFile: Hashable {
    /// 최근 파일 id(백업 키로도 써요)
    let id: UUID
    let url: URL
    let bookmark: Data?
    let kind: FileKind
    /// 폴더에서 열었으면 그 폴더(같은 폴더 사진 넘기기, 상대 경로 미리보기)
    let folder: URL?

    var name: String { url.lastPathComponent }
}

struct OpenedFolder: Hashable {
    let url: URL
    var name: String { url.lastPathComponent }
}

enum Route: Hashable {
    case file(OpenedFile)
    case folder(OpenedFolder)
}

/// 화면이 파일을 열 때 쓰는 동작. 앱 모델이 채워 넣어요.
struct FileNavigator {
    /// 최근 목록의 항목을 열어요(첫 화면이나 iPad 오른쪽 칸에).
    var openRecent: @MainActor (UUID) -> Void = { _ in }
    /// 폴더 안의 항목을 지금 화면 위에 열어요.
    var openInFolder: @MainActor (_ item: URL, _ folder: URL) -> Void = { _, _ in }
    /// 파일 앱에서 고른 파일·폴더를 열어요.
    var openURL: @MainActor (URL) -> Void = { _ in }
    /// 새 문서용 빈 파일을 만들어요(사용자가 위치를 고르기 전 임시 파일).
    var makeBlankDocument: @MainActor () -> URL? = { nil }
    var showSettings: @MainActor () -> Void = {}
}

private struct FileNavigatorKey: EnvironmentKey {
    static let defaultValue = FileNavigator()
}

extension EnvironmentValues {
    var fileNavigator: FileNavigator {
        get { self[FileNavigatorKey.self] }
        set { self[FileNavigatorKey.self] = newValue }
    }
}

private struct BackupStoreKey: EnvironmentKey {
    static let defaultValue = BackupStore(directory: FileManager.default.temporaryDirectory.appendingPathComponent("EditoRoomBackups"))
}

extension EnvironmentValues {
    var backupStore: BackupStore {
        get { self[BackupStoreKey.self] }
        set { self[BackupStoreKey.self] = newValue }
    }
}
