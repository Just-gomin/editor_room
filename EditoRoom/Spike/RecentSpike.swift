import SwiftUI

struct RecentSpike: View {
    @Environment(BookmarkStore.self) private var recent
    @State private var opened: [UUID: (ok: Bool, detail: String)] = [:]

    var body: some View {
        SpikeScreen("2. 최근 파일", note: "1번 화면에서 파일을 연 뒤 앱을 완전히 종료하고 다시 켜요. 여기서 각 파일을 눌러 다시 열리는지 확인해요.") {
            if recent.entries.isEmpty {
                SpikeMessage(text: "아직 최근 파일이 없어요. 1번 화면에서 파일을 열어 주세요.")
            }
            ForEach(recent.entries) { entry in
                Button {
                    reopen(entry)
                } label: {
                    VStack(alignment: .leading, spacing: RoomSpace.space1) {
                        Text(entry.name)
                            .roomText(.body)
                            .foregroundStyle(RoomColor.ink)
                        Text("추가 \(entry.addedAt.formatted(date: .omitted, time: .shortened)) · 북마크 \(entry.bookmark.count)B")
                            .roomText(.caption)
                            .foregroundStyle(RoomColor.inkMuted)
                    }
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                }
                if let result = opened[entry.id] {
                    MetricRow(label: "다시 열기", value: result.detail, ok: result.ok)
                }
            }
            if !recent.entries.isEmpty {
                SpikeButton("목록 비우기") {
                    recent.clear()
                    opened = [:]
                }
            }
        }
    }

    private func reopen(_ entry: RecentEntry) {
        do {
            let (url, stale) = try recent.resolve(entry)
            let text = try ScopedFile.read(url)
            opened[entry.id] = (true, "\(text.utf8.count)B\(stale ? " · 북마크 갱신" : "")")
        } catch {
            opened[entry.id] = (false, error.localizedDescription)
        }
    }
}
