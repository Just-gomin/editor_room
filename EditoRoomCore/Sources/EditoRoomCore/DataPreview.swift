import Foundation

/// 텍스트 편집 화면에서 원문 말고도 보여 줄 수 있는 보기
public enum DataPreview: Equatable, Sendable {
    /// csv·tsv 표
    case table
    /// json 트리
    case tree
    /// rtf 서식
    case richText

    public init?(fileName: String) {
        switch (fileName as NSString).pathExtension.lowercased() {
        case "csv", "tsv": self = .table
        case "json": self = .tree
        case "rtf": self = .richText
        default: return nil
        }
    }
}
