import EditoRoomCore
import SwiftUI
import UIKit

/// PDF 보기와 검색
struct PDFScreen: View {
    let file: OpenedFile

    @State private var reader: PDFReader?
    @State private var asksPassword = false
    @State private var password = ""
    @State private var wrongPassword = false

    private var meta: Text? {
        guard let reader, reader.state == .ready else { return nil }
        return Text("\(reader.page) / \(reader.pageCount)쪽")
    }

    var body: some View {
        Group {
            switch reader?.state ?? .loading {
            case .loading:
                ProgressView().tint(RoomColor.primary)
            case .ready:
                // 홈 인디케이터 아래까지만 채워요. 키보드는 피해야 찾은 글자가 가려지지 않아요.
                if let reader { PDFPages(reader: reader).ignoresSafeArea(.container, edges: .bottom) }
            case .locked:
                VStack(spacing: RoomSpace.space4) {
                    EmptyState(systemName: "lock", title: "비밀번호로 잠긴 PDF예요",
                               message: wrongPassword ? "비밀번호가 맞지 않아요. 다시 입력해 주세요." : nil)
                        .frame(maxHeight: 280)
                    Button("비밀번호 입력") { asksPassword = true }
                        .buttonStyle(PrimaryButtonStyle())
                }
            case .failed:
                EmptyState(systemName: "exclamationmark.triangle", title: "파일을 읽지 못했어요")
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        // 찾기 막대와 키보드 뒤도 같은 바탕으로 채워요.
        .background { RoomColor.bgSunken.ignoresSafeArea() }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                TitleBlock(title: file.name, meta: meta)
            }
            ToolbarItemGroup(placement: .topBarTrailing) {
                if reader?.state == .ready {
                    IconButton(systemName: "magnifyingglass", label: "찾기") { reader?.find() }
                        .keyboardShortcut("f")
                }
                ShareLink(item: file.url) {
                    RoomIcon(name: "square.and.arrow.up")
                        .foregroundStyle(RoomColor.ink)
                        .frame(width: 44, height: 44)
                }
                .accessibilityLabel(Text("공유"))
            }
        }
        .alert(Text("비밀번호 입력"), isPresented: $asksPassword) {
            SecureField("비밀번호", text: $password)
            Button("취소", role: .cancel) { password = "" }
            Button("열기") {
                wrongPassword = !(reader?.unlock(password: password) ?? false)
                password = ""
            }
        }
        .task {
            let reader = self.reader ?? PDFReader(url: file.url)
            self.reader = reader
            await reader.load()
        }
    }
}

#Preview("PDF · 라이트") {
    PDFPreviewHost()
}

#Preview("PDF · 다크") {
    PDFPreviewHost().preferredColorScheme(.dark)
}

#Preview("PDF · iPad", traits: .landscapeLeft) {
    PDFPreviewHost()
}

private struct PDFPreviewHost: View {
    private let file: OpenedFile = {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("guide.pdf")
        let page = CGRect(x: 0, y: 0, width: 595, height: 842)
        try? UIGraphicsPDFRenderer(bounds: page).writePDF(to: url) { context in
            for number in 1...3 {
                context.beginPage()
                ("안내서 \(number)쪽" as NSString).draw(at: CGPoint(x: 48, y: 48))
            }
        }
        return OpenedFile(id: UUID(), url: url, bookmark: nil, kind: .pdf, folder: nil)
    }()

    var body: some View {
        NavigationStack { PDFScreen(file: file) }
    }
}
