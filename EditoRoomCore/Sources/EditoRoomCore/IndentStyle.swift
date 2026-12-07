import Foundation

/// 문서가 쓰는 들여쓰기. 새 줄을 넣을 때 문서와 같은 방식으로 들여쓰려고 감지해요.
public enum IndentStyle: Equatable, Sendable {
    case tab
    case spaces(Int)

    /// 앞쪽 최대 `sampleLines`줄을 보고 탭과 공백 중 많은 쪽을 골라요.
    /// 공백이면 들여쓴 줄 사이의 가장 흔한 차이(2, 4, 8)를 폭으로 써요. 단서가 없으면 공백 4칸.
    public static func detect(_ text: String, sampleLines: Int = 500) -> IndentStyle {
        var tabLines = 0
        var spaceLines = 0
        var widthVotes: [Int: Int] = [:]
        var previous = 0
        var count = 0
        text.enumerateLines { line, stop in
            count += 1
            if count > sampleLines { stop = true; return }
            guard line.contains(where: { !$0.isWhitespace }) else { return }
            if line.hasPrefix("\t") {
                tabLines += 1
                return
            }
            let spaces = line.prefix(while: { $0 == " " }).count
            if spaces > 0 { spaceLines += 1 }
            let delta = abs(spaces - previous)
            if delta >= 2, delta <= 8 { widthVotes[delta, default: 0] += 1 }
            previous = spaces
        }
        if tabLines > spaceLines { return .tab }
        let candidates = [2, 4, 8]
        let best = candidates.max { (widthVotes[$0] ?? 0) < (widthVotes[$1] ?? 0) } ?? 4
        return (widthVotes[best] ?? 0) == 0 ? .spaces(4) : .spaces(best)
    }
}
