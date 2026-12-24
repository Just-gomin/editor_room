import Foundation

/// 소스 코드 언어. 문법 강조와 파일 종류 배지에 써요.
public enum CodeLanguage: String, CaseIterable, Codable, Hashable, Sendable {
    case swift, javascript, typescript, python, json, css, go, rust, java, kotlin
    case c, cpp, csharp, yaml, toml, shell, sql, ruby, php, dart, lua, xml, plain

    public var displayName: String {
        switch self {
        case .swift: "Swift"
        case .javascript: "JavaScript"
        case .typescript: "TypeScript"
        case .python: "Python"
        case .json: "JSON"
        case .css: "CSS"
        case .go: "Go"
        case .rust: "Rust"
        case .java: "Java"
        case .kotlin: "Kotlin"
        case .c: "C"
        case .cpp: "C++"
        case .csharp: "C#"
        case .yaml: "YAML"
        case .toml: "TOML"
        case .shell: "Shell"
        case .sql: "SQL"
        case .ruby: "Ruby"
        case .php: "PHP"
        case .dart: "Dart"
        case .lua: "Lua"
        case .xml: "XML"
        case .plain: "Text"
        }
    }

    static let byExtension: [String: CodeLanguage] = [
        "swift": .swift,
        "js": .javascript, "mjs": .javascript, "cjs": .javascript, "jsx": .javascript,
        "ts": .typescript, "tsx": .typescript, "mts": .typescript,
        "py": .python, "pyw": .python,
        "json": .json, "jsonc": .json,
        "css": .css, "scss": .css,
        "go": .go, "rs": .rust, "java": .java, "kt": .kotlin, "kts": .kotlin,
        "c": .c, "h": .c, "cpp": .cpp, "cc": .cpp, "cxx": .cpp, "hpp": .cpp, "hh": .cpp, "m": .c, "mm": .cpp,
        "cs": .csharp,
        "yml": .yaml, "yaml": .yaml, "toml": .toml,
        "sh": .shell, "bash": .shell, "zsh": .shell, "fish": .shell,
        "sql": .sql, "rb": .ruby, "php": .php, "dart": .dart, "lua": .lua,
        "xml": .xml, "plist": .xml, "svg": .xml,
    ]

    /// 마크다운 코드 블록의 언어 이름(```swift)도 받아요.
    public init?(fenceName: String) {
        let name = fenceName.lowercased()
        let aliases: [String: CodeLanguage] = [
            "javascript": .javascript, "typescript": .typescript, "python": .python, "shell": .shell,
            "console": .shell, "kotlin": .kotlin, "csharp": .csharp, "c++": .cpp, "golang": .go, "html": .xml,
        ]
        if let found = Self.byExtension[name] ?? aliases[name] ?? CodeLanguage(rawValue: name) {
            self = found
        } else {
            return nil
        }
    }
}

/// 파일 종류. 확장자로 정하고, 종류마다 다른 화면이 열려요.
public enum FileKind: Hashable, Codable, Sendable {
    case markdown
    case html
    case code(CodeLanguage)
    case text
    case pdf
    case image
    case video
    case audio
    case unknown

    static let imageExtensions: Set<String> = ["png", "jpg", "jpeg", "heic", "heif", "gif", "webp", "tif", "tiff", "bmp"]
    static let videoExtensions: Set<String> = ["mp4", "mov", "m4v"]
    static let audioExtensions: Set<String> = ["m4a", "mp3", "wav", "aac", "aif", "aiff"]
    static let textExtensions: Set<String> = ["txt", "text", "log", "csv", "tsv", "rtf", "ini", "conf", "cfg", "env", "gitignore"]

    public static func detect(fileName: String) -> FileKind {
        let ext = (fileName as NSString).pathExtension.lowercased()
        switch ext {
        case "md", "markdown", "mdown", "mkd": return .markdown
        case "html", "htm", "xhtml": return .html
        case "pdf": return .pdf
        case _ where imageExtensions.contains(ext): return .image
        case _ where videoExtensions.contains(ext): return .video
        case _ where audioExtensions.contains(ext): return .audio
        case _ where textExtensions.contains(ext): return .text
        default:
            if let language = CodeLanguage.byExtension[ext] { return .code(language) }
            // 확장자 없는 흔한 텍스트 파일
            let base = (fileName as NSString).lastPathComponent.lowercased()
            if ["readme", "license", "makefile", "dockerfile", "changelog"].contains(base) { return .text }
            if base.hasPrefix(".") { return .text }
            return .unknown
        }
    }

    /// 텍스트로 열 수 있는지
    public var isText: Bool {
        switch self {
        case .markdown, .html, .code, .text: true
        case .pdf, .image, .video, .audio, .unknown: false
        }
    }

    public var category: LibraryCategory {
        switch self {
        case .markdown, .html, .text, .pdf: .document
        case .code: .code
        case .image, .video, .audio: .media
        case .unknown: .other
        }
    }

    /// 종류순 정렬에서 앞에 오는 순서
    var sortRank: Int {
        switch self {
        case .markdown: 0
        case .html: 1
        case .text: 2
        case .pdf: 3
        case .code: 4
        case .image: 5
        case .video: 6
        case .audio: 7
        case .unknown: 8
        }
    }

    /// 문법 강조에 쓸 언어
    public var language: CodeLanguage? {
        if case .code(let language) = self { return language }
        return nil
    }

    /// 배지 글자: 확장자를 대문자로, 최대 4글자
    public static func badge(fileName: String) -> String {
        let ext = (fileName as NSString).pathExtension.uppercased()
        if ext.isEmpty { return "TXT" }
        return String(ext.prefix(4))
    }

    /// 배지 색 계열. 화면에서 토큰 색으로 바꿔요.
    public func badgeTone(fileName: String) -> BadgeTone {
        switch self {
        case .markdown: return .tag
        case .html: return .attr
        case .pdf: return .string
        case .image: return .primary
        case .video, .audio: return .keyword
        case .text, .unknown: return .muted
        case .code(let language):
            switch language {
            case .python, .ruby, .shell: return .string
            case .json, .yaml, .toml, .xml, .plain: return .muted
            case .css: return .keyword
            default: return .type
            }
        }
    }
}

public enum BadgeTone: Sendable {
    case tag, attr, type, string, keyword, muted, primary
}

public enum LibraryCategory: Sendable {
    case document, code, media, other
}
