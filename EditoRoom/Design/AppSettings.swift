import EditoRoomCore
import Observation
import SwiftUI

/// 사용자 설정. UserDefaults에 저장해요.
@Observable
final class AppSettings {
    enum Appearance: String, CaseIterable, Identifiable {
        case system, light, dark
        var id: String { rawValue }

        var colorScheme: ColorScheme? {
            switch self {
            case .system: nil
            case .light: .light
            case .dark: .dark
            }
        }

        var label: LocalizedStringKey {
            switch self {
            case .system: "시스템 설정"
            case .light: "라이트"
            case .dark: "다크"
            }
        }
    }

    static let fontSizes = Array(stride(from: 12, through: 20, by: 2))

    @ObservationIgnored private let defaults: UserDefaults

    var appearance: Appearance { didSet { defaults.set(appearance.rawValue, forKey: "appearance") } }
    /// 꺼 두면 저장 버튼을 눌러야만 원본에 써요.
    var autosave: Bool { didSet { defaults.set(autosave, forKey: "autosave") } }
    var documentFontSize: Int { didSet { defaults.set(documentFontSize, forKey: "documentFontSize") } }
    var codeWrapsLines: Bool { didSet { defaults.set(codeWrapsLines, forKey: "codeWrapsLines") } }
    /// 모든 폴더에 같이 쓰는 정렬
    var folderSort: FolderSort {
        didSet {
            defaults.set(folderSort.key.rawValue, forKey: "folderSort")
            defaults.set(folderSort.isReversed, forKey: "folderSortReversed")
        }
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        appearance = Appearance(rawValue: defaults.string(forKey: "appearance") ?? "") ?? .system
        autosave = defaults.bool(forKey: "autosave")
        let size = defaults.integer(forKey: "documentFontSize")
        documentFontSize = Self.fontSizes.contains(size) ? size : 16
        codeWrapsLines = defaults.bool(forKey: "codeWrapsLines")
        // 없어진 기준(예전 '종류')이 저장돼 있으면 이름순으로 돌아가요.
        folderSort = FolderSort.Key(rawValue: defaults.string(forKey: "folderSort") ?? "")
            .map { FolderSort(key: $0, isReversed: defaults.bool(forKey: "folderSortReversed")) } ?? FolderSort()
    }
}
