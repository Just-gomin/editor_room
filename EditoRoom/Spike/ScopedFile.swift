import Foundation

/// 보안 범위 URL로 파일을 읽고 써요. 파일 제공자와 충돌하지 않게 NSFileCoordinator를 거쳐요.
enum ScopedFile {
    static func read(_ url: URL) throws -> String {
        try withAccess(url) {
            var result: Result<String, Error> = .failure(CocoaError(.fileReadUnknown))
            var coordinationError: NSError?
            NSFileCoordinator().coordinate(readingItemAt: url, options: [], error: &coordinationError) { readURL in
                result = Result {
                    let data = try Data(contentsOf: readURL)
                    guard let text = String(data: data, encoding: .utf8) else {
                        throw CocoaError(.fileReadInapplicableStringEncoding)
                    }
                    return text
                }
            }
            if let coordinationError { throw coordinationError }
            return try result.get()
        }
    }

    /// 사용자가 저장을 눌렀을 때만 불러요.
    static func write(_ text: String, to url: URL) throws {
        try withAccess(url) {
            var writeError: Error?
            var coordinationError: NSError?
            NSFileCoordinator().coordinate(writingItemAt: url, options: .forReplacing, error: &coordinationError) { writeURL in
                do {
                    try Data(text.utf8).write(to: writeURL)
                } catch {
                    writeError = error
                }
            }
            if let coordinationError { throw coordinationError }
            if let writeError { throw writeError }
        }
    }

    static func withAccess<T>(_ url: URL, _ body: () throws -> T) throws -> T {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        return try body()
    }

    /// '다른 앱으로 열기'가 원본 대신 Inbox 복사본을 줬는지 알려 줘요.
    static func isInboxCopy(_ url: URL) -> Bool {
        url.path.contains("/Documents/Inbox/") || url.path.contains("/tmp/")
    }
}
