import EditoRoomCore
import UniformTypeIdentifiers
import WebKit

/// 미리보기 안의 글꼴과 상대 경로 파일(이미지, CSS)을 앱이 대신 읽어 줘요.
/// - editoroom://font/Pretendard-Regular.otf → 앱 번들의 글꼴
/// - editoroom://file/<경로> → 허용한 폴더 안의 파일만
final class RoomSchemeHandler: NSObject, WKURLSchemeHandler {
    static let scheme = "editoroom"

    /// 읽어도 되는 폴더(문서가 있는 폴더)
    var allowedRoot: URL?

    static func baseURL(for folder: URL?) -> URL? {
        guard let folder else { return URL(string: "\(scheme)://file/") }
        var components = URLComponents()
        components.scheme = scheme
        components.host = "file"
        components.path = folder.standardizedFileURL.path + "/"
        return components.url
    }

    func webView(_ webView: WKWebView, start task: any WKURLSchemeTask) {
        guard let url = task.request.url else {
            task.didFailWithError(URLError(.badURL))
            return
        }
        let data: Data?
        switch url.host {
        case "font":
            let name = url.lastPathComponent
            data = Bundle.main.url(forResource: name, withExtension: nil).flatMap { try? Data(contentsOf: $0) }
        case "file":
            let fileURL = URL(fileURLWithPath: url.path).standardizedFileURL
            if let root = allowedRoot?.standardizedFileURL, fileURL.path.hasPrefix(root.path + "/") {
                data = try? ScopedFile.withAccess(root) { try Data(contentsOf: fileURL) }
            } else {
                data = nil
            }
        default:
            data = nil
        }
        guard let data else {
            task.didFailWithError(URLError(.fileDoesNotExist))
            return
        }
        let mime = UTType(filenameExtension: url.pathExtension)?.preferredMIMEType ?? "application/octet-stream"
        let response = URLResponse(url: url, mimeType: mime, expectedContentLength: data.count, textEncodingName: nil)
        task.didReceive(response)
        task.didReceive(data)
        task.didFinish()
    }

    func webView(_ webView: WKWebView, stop task: any WKURLSchemeTask) {}
}
