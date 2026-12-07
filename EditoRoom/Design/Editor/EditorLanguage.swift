import EditoRoomCore
import Runestone
import TreeSitterBashRunestone
import TreeSitterCPPRunestone
import TreeSitterCRunestone
import TreeSitterCSharpRunestone
import TreeSitterCSSRunestone
import TreeSitterGoRunestone
import TreeSitterHTMLRunestone
import TreeSitterJavaRunestone
import TreeSitterJavaScriptRunestone
import TreeSitterJSONRunestone
import TreeSitterMarkdownInlineRunestone
import TreeSitterMarkdownRunestone
import TreeSitterPHPRunestone
import TreeSitterPythonRunestone
import TreeSitterRubyRunestone
import TreeSitterRustRunestone
import TreeSitterSwiftRunestone
import TreeSitterTOMLRunestone
import TreeSitterTypeScriptRunestone
import TreeSitterYAMLRunestone

/// 편집기에서 쓸 문법. 파일 종류에서 정해요.
enum EditorSyntax: Hashable {
    case markdown
    case html
    case code(CodeLanguage)
    case plain

    init(kind: FileKind) {
        switch kind {
        case .markdown: self = .markdown
        case .html: self = .html
        case .code(let language): self = .code(language)
        default: self = .plain
        }
    }

    /// Tree-sitter 문법이 없으면 nil(강조 없이 보여요)
    var treeSitter: TreeSitterLanguage? {
        switch self {
        case .markdown: return .markdown
        case .html: return .html
        case .plain: return nil
        case .code(let language):
            switch language {
            case .swift: return .swift
            case .javascript: return .javaScript
            case .typescript: return .typeScript
            case .python: return .python
            case .json: return .json
            case .css: return .css
            case .go: return .go
            case .rust: return .rust
            case .java: return .java
            case .c: return .c
            case .cpp: return .cpp
            case .csharp: return .cSharp
            case .yaml: return .yaml
            case .toml: return .toml
            case .shell: return .bash
            case .ruby: return .ruby
            case .php: return .php
            case .xml: return .html
            case .kotlin, .sql, .dart, .lua, .plain: return nil
            }
        }
    }
}

/// 마크다운 안의 인라인 문법, HTML 안의 CSS·JS처럼 다른 문법을 넣어 줘요.
final class RoomLanguageProvider: TreeSitterLanguageProvider {
    static let shared = RoomLanguageProvider()

    func treeSitterLanguage(named languageName: String) -> TreeSitterLanguage? {
        switch languageName.lowercased() {
        case "markdown_inline": return .markdownInline
        case "javascript", "js": return .javaScript
        case "css": return .css
        case "html": return .html
        case "json": return .json
        case "swift": return .swift
        case "python", "py": return .python
        case "typescript", "ts": return .typeScript
        case "bash", "sh", "shell": return .bash
        case "yaml", "yml": return .yaml
        default:
            if let language = CodeLanguage(fenceName: languageName) {
                return EditorSyntax.code(language).treeSitter
            }
            return nil
        }
    }
}
