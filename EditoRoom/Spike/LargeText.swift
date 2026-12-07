import Foundation

enum LargeText {
    /// 1MB가 넘는 소스 코드 모양 텍스트. 한글 주석을 섞어요.
    static func make(minBytes: Int = 1_048_576) -> String {
        var lines: [String] = []
        var bytes = 0
        var n = 0
        while bytes < minBytes {
            let line: String
            switch n % 4 {
            case 0: line = "// \(n)번째 줄: 편집실에서 큰 파일을 스크롤하고 한글을 입력해 봐요."
            case 1: line = "func render\(n)(_ value: Int) -> String { return \"값은 \\(value * \(n))이에요\" }"
            case 2: line = "let items\(n) = [\"마크다운\", \"HTML\", \"소스 코드\", \"사진\", \"영상\"]"
            default: line = ""
            }
            lines.append(line)
            bytes += line.utf8.count + 1
            n += 1
        }
        return lines.joined(separator: "\n")
    }
}
