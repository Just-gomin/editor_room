import SwiftUI

struct SpikeHome: View {
    private let items: [(String, String)] = [
        ("1. 파일 열고 저장", "파일 앱·다른 앱에서 받은 파일을 원래 위치에 저장"),
        ("2. 최근 파일", "앱을 다시 켠 뒤 북마크로 다시 열기"),
        ("3. 편집기", "1MB 텍스트 스크롤과 한글 입력"),
        ("4. 마크다운·HTML", "스크립트 끈 렌더링, 300ms 안에 갱신"),
        ("5. 영상", "1080p 재생과 구간 이동"),
        ("6. 결제·광고", "Pro 구매·복원, 구매 후 광고 SDK 시작 안 함"),
        ("7. 글꼴·다크", "Pretendard 4개 굵기와 토큰 색"),
    ]

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(items.indices, id: \.self) { index in
                        NavigationLink {
                            destination(index)
                        } label: {
                            VStack(alignment: .leading, spacing: RoomSpace.space1) {
                                Text(items[index].0)
                                    .roomText(.body)
                                    .foregroundStyle(RoomColor.ink)
                                Text(items[index].1)
                                    .roomText(.caption)
                                    .foregroundStyle(RoomColor.inkMuted)
                            }
                            .frame(minHeight: 44)
                        }
                        .listRowBackground(RoomColor.bgSurface)
                    }
                } footer: {
                    Text("0단계 기술 검증 · iPhone과 iPad 실기기에서 확인해요")
                        .roomText(.caption)
                        .foregroundStyle(RoomColor.inkMuted)
                }
            }
            .scrollContentBackground(.hidden)
            .background(RoomColor.bgSunken)
            .navigationTitle("editoroom")
        }
    }

    @ViewBuilder
    private func destination(_ index: Int) -> some View {
        switch index {
        case 0: FileSpike()
        case 1: RecentSpike()
        case 2: EditorSpike()
        case 3: RenderSpike()
        case 4: VideoSpike()
        case 5: StoreSpike()
        default: FontSpike()
        }
    }
}
