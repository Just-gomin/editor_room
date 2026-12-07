import Foundation
import Observation

/// 화면에 열린 텍스트 파일 하나. 읽기, 편집, 백업, 저장을 맡아요.
/// 원본 파일은 save()에서만 써요(사용자가 저장을 누르거나 자동 저장을 켰을 때).
@MainActor
@Observable
public final class TextFileModel {
    public enum LoadState: Equatable {
        case loading
        case ready
        case notText
        case failed(String)
    }

    public let id: UUID
    public let url: URL
    public let name: String
    public let kind: FileKind
    public private(set) var document = TextDocument()
    public private(set) var state: LoadState = .loading
    public private(set) var attributes = ScopedFile.Attributes(size: nil, modifiedAt: nil, isDirectory: false)
    /// 열 때 지난번 백업을 되살렸으면 그 시각
    public private(set) var restoredBackupAt: Date?
    public private(set) var lastSaveError: String?
    public var autosave = false

    @ObservationIgnored private let backups: BackupStore
    @ObservationIgnored private let bookmark: Data?
    @ObservationIgnored private var backupTask: Task<Void, Never>?
    @ObservationIgnored public var backupDelay: Duration = .seconds(2)

    public init(id: UUID, url: URL, bookmark: Data?, backups: BackupStore) {
        self.id = id
        self.url = url
        self.bookmark = bookmark
        self.backups = backups
        name = url.lastPathComponent
        kind = FileKind.detect(fileName: url.lastPathComponent)
    }

    public var text: String {
        get { document.text }
        set {
            guard newValue != document.text else { return }
            document.text = newValue
            scheduleBackup()
        }
    }

    public var isDirty: Bool { document.isDirty }

    public func load() async {
        guard state != .ready else { return }
        let url = url
        do {
            let decoded = try await Task.detached(priority: .userInitiated) {
                try TextCodec.decode(ScopedFile.read(url))
            }.value
            document = TextDocument(decoded: decoded)
            attributes = ScopedFile.attributes(of: url)
            if let backup = backups.load(id), backup.text != decoded.text {
                document.restore(text: backup.text)
                restoredBackupAt = backup.savedAt
            } else {
                backups.remove(id)
            }
            state = .ready
        } catch TextCodecError.binary {
            state = .notText
        } catch {
            state = .failed(error.localizedDescription)
        }
    }

    /// 되살린 백업을 버리고 원래 저장된 내용으로 돌아가요.
    public func discardRestoredBackup() {
        document.restore(text: document.savedText)
        restoredBackupAt = nil
        backups.remove(id)
    }

    public func dismissRestoreNotice() {
        restoredBackupAt = nil
    }

    @discardableResult
    public func save() -> Bool {
        guard state == .ready else { return false }
        do {
            try ScopedFile.write(document.encoded(), to: url)
            document.markSaved()
            backupTask?.cancel()
            backups.remove(id)
            attributes = ScopedFile.attributes(of: url)
            restoredBackupAt = nil
            lastSaveError = nil
            return true
        } catch {
            lastSaveError = error.localizedDescription
            return false
        }
    }

    public func clearSaveError() {
        lastSaveError = nil
    }

    /// 화면을 떠날 때처럼 바로 백업해요.
    public func flushBackup() {
        backupTask?.cancel()
        writeBackup()
    }

    private func scheduleBackup() {
        backupTask?.cancel()
        let delay = backupDelay
        backupTask = Task { [weak self] in
            try? await Task.sleep(for: delay)
            guard !Task.isCancelled else { return }
            self?.writeBackup()
        }
    }

    private func writeBackup() {
        guard state == .ready else { return }
        guard document.isDirty else {
            backups.remove(id)
            return
        }
        if autosave {
            save()
            return
        }
        let record = BackupRecord(id: id, name: name, text: document.text, encoding: document.encoding,
                                  lineEnding: document.lineEnding, bookmark: bookmark, savedAt: Date())
        try? backups.save(record)
    }
}
