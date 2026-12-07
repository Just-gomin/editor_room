import SwiftUI

struct FileSpike: View {
    @Environment(OpenInbox.self) private var inbox
    @Environment(BookmarkStore.self) private var recent
    @State private var url: URL?
    @State private var text = ""
    @State private var original = ""
    @State private var message = ""
    @State private var importing = false
    @State private var savedOK: Bool?

    var body: some View {
        SpikeScreen("1. 파일 열고 저장", note: "파일 앱에서 고르거나, 다른 앱의 '다른 앱으로 열기'로 이 앱을 골라요. 고친 뒤 저장하고, 원래 앱에서 다시 열어 바뀌었는지 확인해요.") {
            HStack(spacing: RoomSpace.space2) {
                SpikeButton("파일 열기") { importing = true }
                SpikeButton("저장") { save() }
                    .disabled(url == nil || text == original)
            }
            if let url {
                MetricRow(label: "파일", value: url.lastPathComponent)
                MetricRow(label: "받은 위치", value: ScopedFile.isInboxCopy(url) ? "복사본(Inbox)" : "원래 위치",
                          ok: !ScopedFile.isInboxCopy(url))
                MetricRow(label: "저장 안 됨", value: text == original ? "없음" : "있음")
            }
            if let savedOK {
                MetricRow(label: "원래 위치에 저장", value: savedOK ? "성공" : "실패", ok: savedOK)
            }
            SpikeMessage(text: message)
            TextEditor(text: $text)
                .roomText(.code)
                .foregroundStyle(RoomColor.ink)
                .scrollContentBackground(.hidden)
                .padding(RoomSpace.space2)
                .frame(minHeight: 280)
                .background(RoomColor.bgSurface, in: RoundedRectangle(cornerRadius: RoomRadius.md))
                .overlay(RoundedRectangle(cornerRadius: RoomRadius.md).stroke(RoomColor.border, lineWidth: RoomStroke.hair))
        }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.item]) { result in
            switch result {
            case .success(let picked): open(picked)
            case .failure(let error): message = "열지 못했어요: \(error.localizedDescription)"
            }
        }
        .onChange(of: inbox.lastURL) { _, received in
            if let received { open(received) }
        }
        .onAppear {
            if url == nil, let received = inbox.lastURL { open(received) }
        }
    }

    private func open(_ target: URL) {
        do {
            let content = try ScopedFile.read(target)
            url = target
            text = content
            original = content
            savedOK = nil
            try? recent.add(target)
            message = "열었어요. 최근 파일에도 넣었어요."
        } catch {
            message = "열지 못했어요: \(error.localizedDescription)"
        }
    }

    private func save() {
        guard let url else { return }
        do {
            try ScopedFile.write(text, to: url)
            // 다시 읽어서 실제로 바뀌었는지 확인해요.
            let reread = try ScopedFile.read(url)
            savedOK = reread == text
            original = text
            message = "저장했어요. 원래 앱에서 다시 열어 바뀌었는지 확인해 주세요."
        } catch {
            savedOK = false
            message = "저장하지 못했어요: \(error.localizedDescription)"
        }
    }
}
