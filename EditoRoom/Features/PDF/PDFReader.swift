import EditoRoomCore
import PDFKit
import SwiftUI

/// 열린 PDF 하나. 쪽을 넘길 때마다 파일에서 읽으므로 화면이 떠 있는 동안 접근 권한을 열어 둬요.
@MainActor
@Observable
final class PDFReader {
    enum State: Equatable {
        case loading, locked, ready, failed
    }

    let url: URL
    private(set) var state: State = .loading
    private(set) var document: PDFDocument?
    var page = 1
    var pageCount: Int { document?.pageCount ?? 0 }

    @ObservationIgnored private let access: ScopedAccess
    @ObservationIgnored weak var view: PDFView?

    init(url: URL) {
        self.url = url
        access = ScopedAccess(url)
    }

    func load() async {
        guard document == nil else { return }
        let url = url
        let loaded = await Task.detached(priority: .userInitiated) { LoadedPDF(document: PDFDocument(url: url)) }.value
        document = loaded.document
        if let document {
            state = document.isLocked ? .locked : .ready
        } else {
            state = .failed
        }
    }

    /// 비밀번호가 맞으면 열어요. 비밀번호는 저장하지 않아요.
    func unlock(password: String) -> Bool {
        guard let document, document.unlock(withPassword: password) else { return false }
        state = .ready
        return true
    }

    /// 시스템 찾기 막대(이전·다음 결과, 강조 표시)
    func find() {
        view?.findInteraction.presentFindNavigator(showingReplace: false)
    }
}

/// 읽는 작업에서 화면으로 한 번만 넘기는 상자
private struct LoadedPDF: @unchecked Sendable {
    let document: PDFDocument?
}

/// PDFKit 보기: 세로로 이어 보기, 확대, 글자 선택, 링크
struct PDFPages: UIViewRepresentable {
    let reader: PDFReader

    func makeUIView(context: Context) -> PDFView {
        let view = PDFView()
        view.displayMode = .singlePageContinuous
        view.autoScales = true
        view.backgroundColor = UIColor(RoomColor.bgSunken)
        view.isFindInteractionEnabled = true
        view.document = reader.document
        reader.view = view
        NotificationCenter.default.addObserver(context.coordinator, selector: #selector(Coordinator.pageChanged(_:)),
                                               name: .PDFViewPageChanged, object: view)
        return view
    }

    func updateUIView(_ view: PDFView, context: Context) {
        if view.document !== reader.document { view.document = reader.document }
    }

    static func dismantleUIView(_ view: PDFView, coordinator: Coordinator) {
        NotificationCenter.default.removeObserver(coordinator)
    }

    func makeCoordinator() -> Coordinator { Coordinator(reader: reader) }

    @MainActor
    final class Coordinator: NSObject {
        private let reader: PDFReader

        init(reader: PDFReader) {
            self.reader = reader
        }

        @objc func pageChanged(_ notification: Notification) {
            guard let view = notification.object as? PDFView, let page = view.currentPage,
                  let index = view.document?.index(for: page) else { return }
            reader.page = index + 1
        }
    }
}
