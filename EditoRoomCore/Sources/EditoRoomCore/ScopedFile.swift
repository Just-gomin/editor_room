import Foundation

/// 보안 범위 URL로 파일을 읽고 써요. 파일 제공자(iCloud 등)와 충돌하지 않게 NSFileCoordinator를 거쳐요.
public enum ScopedFile {
    /// 접근 권한을 잠깐 열고 body를 실행해요. 이미 열린 상위 폴더 안이면 그대로 동작해요.
    public static func withAccess<T>(_ url: URL, _ body: () throws -> T) rethrows -> T {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        return try body()
    }

    public static func read(_ url: URL) throws -> Data {
        try withAccess(url) {
            var result: Result<Data, Error> = .failure(CocoaError(.fileReadUnknown))
            var coordinationError: NSError?
            NSFileCoordinator().coordinate(readingItemAt: url, options: [], error: &coordinationError) { readURL in
                result = Result { try Data(contentsOf: readURL) }
            }
            if let coordinationError { throw coordinationError }
            return try result.get()
        }
    }

    /// 사용자가 저장했을 때(또는 사용자가 켠 자동 저장)만 불러요.
    public static func write(_ data: Data, to url: URL) throws {
        try withAccess(url) {
            var writeError: Error?
            var coordinationError: NSError?
            NSFileCoordinator().coordinate(writingItemAt: url, options: .forReplacing, error: &coordinationError) { writeURL in
                do {
                    try data.write(to: writeURL)
                } catch {
                    writeError = error
                }
            }
            if let coordinationError { throw coordinationError }
            if let writeError { throw writeError }
        }
    }

    public static func bookmark(for url: URL) throws -> Data {
        try withAccess(url) { try url.bookmarkData(options: [], includingResourceValuesForKeys: nil, relativeTo: nil) }
    }

    public static func resolve(_ bookmark: Data) throws -> (url: URL, isStale: Bool) {
        var stale = false
        let url = try URL(resolvingBookmarkData: bookmark, options: [], relativeTo: nil, bookmarkDataIsStale: &stale)
        return (url, stale)
    }

    public struct Attributes: Equatable, Sendable {
        public var size: Int64?
        public var modifiedAt: Date?
        public var createdAt: Date?
        public var isDirectory: Bool
    }

    public static func attributes(of url: URL) -> Attributes {
        withAccess(url) {
            let values = try? url.resourceValues(forKeys: [.fileSizeKey, .contentModificationDateKey, .creationDateKey, .isDirectoryKey])
            return Attributes(size: values?.fileSize.map(Int64.init), modifiedAt: values?.contentModificationDate,
                              createdAt: values?.creationDate, isDirectory: values?.isDirectory ?? false)
        }
    }
}

/// 화면이 떠 있는 동안 접근 권한을 열어 두는 토큰(영상 재생, 폴더 탐색처럼 오래 읽을 때)
public final class ScopedAccess {
    public let url: URL
    private let started: Bool

    public init(_ url: URL) {
        self.url = url
        started = url.startAccessingSecurityScopedResource()
    }

    deinit {
        if started { url.stopAccessingSecurityScopedResource() }
    }
}
