import Foundation

public enum CodeTokenKind: String, Sendable {
    case keyword, type, string, comment, number, attribute, tag
}

public struct CodeToken: Equatable, Sendable {
    public let range: NSRange
    public let kind: CodeTokenKind
}

/// 가벼운 정규식 문법 강조. 마크다운 코드 블록처럼 짧은 코드에 써요.
/// (편집기의 강조는 Tree-sitter가 맡아요.)
public enum CodeHighlighter {
    public static func tokens(_ code: String, language: CodeLanguage) -> [CodeToken] {
        let rules = Self.rules(for: language)
        let ns = code as NSString
        var tokens: [CodeToken] = []
        var taken = IndexSet()
        for (regex, kind) in rules {
            regex.enumerateMatches(in: code, range: NSRange(location: 0, length: ns.length)) { match, _, _ in
                guard let match else { return }
                let range = match.numberOfRanges > 1 && match.range(at: 1).location != NSNotFound ? match.range(at: 1) : match.range
                guard range.length > 0 else { return }
                let indexes = IndexSet(integersIn: range.location ..< range.location + range.length)
                guard taken.intersection(indexes).isEmpty else { return }
                taken.formUnion(indexes)
                tokens.append(CodeToken(range: range, kind: kind))
            }
        }
        return tokens.sorted { $0.range.location < $1.range.location }
    }

    /// 코드를 강조 span을 넣은 HTML 조각으로 바꿔요. 글자는 모두 이스케이프해요.
    public static func html(_ code: String, language: CodeLanguage) -> String {
        let ns = code as NSString
        var output = ""
        var cursor = 0
        for token in tokens(code, language: language) {
            if token.range.location > cursor {
                output += escape(ns.substring(with: NSRange(location: cursor, length: token.range.location - cursor)))
            }
            output += "<span class=\"tok-\(token.kind.rawValue)\">\(escape(ns.substring(with: token.range)))</span>"
            cursor = token.range.location + token.range.length
        }
        if cursor < ns.length { output += escape(ns.substring(from: cursor)) }
        return output
    }

    public static func escape(_ text: String) -> String {
        text.replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
            .replacingOccurrences(of: "\"", with: "&quot;")
    }

    // MARK: - 규칙

    private static var cache: [CodeLanguage: [(NSRegularExpression, CodeTokenKind)]] = [:]
    private static let lock = NSLock()

    static func rules(for language: CodeLanguage) -> [(NSRegularExpression, CodeTokenKind)] {
        lock.lock()
        defer { lock.unlock() }
        if let cached = cache[language] { return cached }
        let built = build(language)
        cache[language] = built
        return built
    }

    private static func build(_ language: CodeLanguage) -> [(NSRegularExpression, CodeTokenKind)] {
        func re(_ pattern: String, _ options: NSRegularExpression.Options = []) -> NSRegularExpression {
            // 패턴은 코드에 고정된 값이라 실패하지 않아요.
            try! NSRegularExpression(pattern: pattern, options: options)
        }
        var rules: [(NSRegularExpression, CodeTokenKind)] = []
        let hashComments: Set<CodeLanguage> = [.python, .ruby, .shell, .yaml, .toml]
        let slashComments: Set<CodeLanguage> = [.swift, .javascript, .typescript, .json, .css, .go, .rust, .java, .kotlin, .c, .cpp, .csharp, .php, .dart]
        if language == .xml {
            rules.append((re("<!--[\\s\\S]*?-->"), .comment))
            rules.append((re("\"[^\"]*\"|'[^']*'"), .string))
            rules.append((re("</?[A-Za-z][\\w:.-]*|/?>"), .tag))
            rules.append((re("\\b([A-Za-z_:][\\w:.-]*)(?==)"), .attribute))
            return rules
        }
        if slashComments.contains(language) || language == .css {
            rules.append((re("/\\*[\\s\\S]*?\\*/"), .comment))
            if language != .css { rules.append((re("//[^\\n]*"), .comment)) }
        }
        if hashComments.contains(language) || language == .php { rules.append((re("#[^\\n]*"), .comment)) }
        if language == .sql || language == .lua { rules.append((re("--[^\\n]*"), .comment)) }
        if language == .python { rules.append((re("\"\"\"[\\s\\S]*?\"\"\"|'''[\\s\\S]*?'''"), .string)) }
        rules.append((re("\"(?:\\\\.|[^\"\\\\\\n])*\"|'(?:\\\\.|[^'\\\\\\n])*'"), .string))
        if [.javascript, .typescript, .go, .shell, .dart, .kotlin].contains(language) {
            rules.append((re("`(?:\\\\.|[^`\\\\])*`"), .string))
        }
        if language == .json {
            rules.append((re("\\b(true|false|null)\\b"), .keyword))
        } else if let words = keywords[language] {
            rules.append((re("\\b(" + words.joined(separator: "|") + ")\\b", language == .sql ? [.caseInsensitive] : []), .keyword))
        }
        if language == .css {
            rules.append((re("([a-zA-Z-]+)(?=\\s*:)"), .attribute))
        }
        rules.append((re("\\b(?:0x[0-9A-Fa-f]+|\\d+(?:\\.\\d+)?)\\b"), .number))
        if language != .json, language != .css, language != .shell, language != .sql {
            rules.append((re("\\b[A-Z][A-Za-z0-9_]*\\b"), .type))
        }
        if [.swift, .java, .kotlin, .python, .dart, .typescript].contains(language) {
            rules.append((re("@[A-Za-z_]\\w*"), .attribute))
        }
        return rules
    }

    private static let keywords: [CodeLanguage: [String]] = {
        let cLike = ["if", "else", "for", "while", "do", "switch", "case", "default", "break", "continue", "return", "goto", "sizeof", "struct", "union", "enum", "typedef", "const", "static", "extern", "void", "int", "char", "float", "double", "long", "short", "unsigned", "signed", "bool", "true", "false", "NULL"]
        return [
            .swift: ["import", "func", "let", "var", "if", "else", "guard", "return", "for", "in", "while", "repeat", "switch", "case", "default", "break", "continue", "struct", "class", "enum", "protocol", "extension", "init", "deinit", "self", "Self", "super", "true", "false", "nil", "throw", "throws", "try", "catch", "do", "async", "await", "public", "private", "internal", "fileprivate", "open", "static", "final", "override", "mutating", "some", "any", "where", "as", "is", "typealias", "defer", "inout", "lazy", "weak"],
            .javascript: ["import", "export", "from", "default", "function", "return", "const", "let", "var", "if", "else", "for", "while", "do", "switch", "case", "break", "continue", "new", "this", "class", "extends", "super", "true", "false", "null", "undefined", "typeof", "instanceof", "in", "of", "try", "catch", "finally", "throw", "async", "await", "yield", "delete", "void"],
            .typescript: ["import", "export", "from", "default", "function", "return", "const", "let", "var", "if", "else", "for", "while", "do", "switch", "case", "break", "continue", "new", "this", "class", "extends", "implements", "interface", "type", "enum", "super", "true", "false", "null", "undefined", "typeof", "instanceof", "in", "of", "try", "catch", "finally", "throw", "async", "await", "public", "private", "protected", "readonly", "as", "keyof", "declare", "namespace", "abstract", "string", "number", "boolean", "void", "any", "unknown", "never"],
            .python: ["def", "class", "return", "if", "elif", "else", "for", "while", "in", "not", "and", "or", "is", "import", "from", "as", "with", "try", "except", "finally", "raise", "pass", "break", "continue", "lambda", "yield", "global", "nonlocal", "True", "False", "None", "async", "await", "self"],
            .go: ["package", "import", "func", "return", "var", "const", "type", "struct", "interface", "map", "chan", "if", "else", "for", "range", "switch", "case", "default", "break", "continue", "go", "defer", "select", "true", "false", "nil", "fallthrough", "goto"],
            .rust: ["fn", "let", "mut", "const", "static", "if", "else", "match", "for", "in", "while", "loop", "return", "break", "continue", "struct", "enum", "impl", "trait", "pub", "use", "mod", "crate", "self", "Self", "super", "true", "false", "as", "where", "async", "await", "move", "ref", "unsafe", "dyn", "type"],
            .java: ["package", "import", "class", "interface", "enum", "extends", "implements", "public", "private", "protected", "static", "final", "abstract", "void", "int", "long", "double", "float", "boolean", "char", "byte", "short", "new", "return", "if", "else", "for", "while", "do", "switch", "case", "default", "break", "continue", "try", "catch", "finally", "throw", "throws", "this", "super", "true", "false", "null", "var", "record"],
            .kotlin: ["package", "import", "class", "interface", "object", "fun", "val", "var", "if", "else", "when", "for", "while", "do", "return", "break", "continue", "is", "in", "as", "this", "super", "true", "false", "null", "data", "sealed", "override", "open", "private", "public", "internal", "protected", "companion", "suspend", "try", "catch", "finally", "throw"],
            .c: cLike + ["#include", "#define"],
            .cpp: cLike + ["class", "public", "private", "protected", "namespace", "using", "template", "typename", "new", "delete", "this", "virtual", "override", "auto", "nullptr", "constexpr"],
            .csharp: ["using", "namespace", "class", "struct", "interface", "enum", "public", "private", "protected", "internal", "static", "readonly", "void", "int", "string", "bool", "var", "new", "return", "if", "else", "for", "foreach", "in", "while", "switch", "case", "break", "continue", "try", "catch", "finally", "throw", "this", "base", "true", "false", "null", "async", "await"],
            .dart: ["import", "library", "class", "extends", "implements", "with", "mixin", "void", "final", "const", "var", "late", "required", "return", "if", "else", "for", "while", "do", "switch", "case", "default", "break", "continue", "new", "this", "super", "true", "false", "null", "async", "await", "try", "catch", "finally", "throw", "static", "override"],
            .php: ["function", "return", "if", "else", "elseif", "foreach", "for", "while", "as", "class", "public", "private", "protected", "static", "new", "echo", "true", "false", "null", "use", "namespace", "array"],
            .ruby: ["def", "end", "class", "module", "if", "elsif", "else", "unless", "while", "until", "for", "in", "do", "return", "yield", "self", "true", "false", "nil", "require", "attr_accessor", "begin", "rescue", "ensure"],
            .shell: ["if", "then", "else", "elif", "fi", "for", "in", "do", "done", "while", "case", "esac", "function", "return", "export", "local", "echo"],
            .sql: ["select", "from", "where", "insert", "into", "values", "update", "set", "delete", "create", "table", "drop", "alter", "join", "left", "right", "inner", "outer", "on", "group", "by", "order", "having", "limit", "as", "and", "or", "not", "null", "primary", "key"],
            .lua: ["function", "local", "return", "if", "then", "else", "elseif", "end", "for", "in", "do", "while", "repeat", "until", "nil", "true", "false", "and", "or", "not"],
            .yaml: ["true", "false", "null", "yes", "no"],
            .toml: ["true", "false"],
            .css: ["important"],
        ]
    }()
}
