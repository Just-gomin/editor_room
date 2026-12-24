import AVKit
import EditoRoomCore
import SwiftUI

/// 영상·오디오 재생: 시스템 플레이어(탐색, 속도, 음량, 자막, 전체 화면, PiP)와 정보·구간.
/// iPad 넓은 화면은 오른쪽에 정보 패널, iPhone은 정보 시트예요.
struct VideoScreen: View {
    let file: OpenedFile

    @Environment(LibraryStore.self) private var library
    @Environment(\.horizontalSizeClass) private var sizeClass
    @State private var session: PlaybackSession?
    @State private var info: VideoInfo?
    @State private var showsInfo = false

    private var isAudio: Bool { file.kind == .audio }
    private var isWide: Bool { sizeClass == .regular }
    private var isFavorite: Bool { library.entry(forPath: file.url)?.isFavorite ?? false }

    var body: some View {
        HStack(spacing: 0) {
            Group {
                if let session {
                    PlayerView(session: session, isAudio: isAudio)
                } else {
                    ProgressView().tint(RoomColor.inkMuted)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            if isWide {
                Rectangle().fill(RoomColor.border).frame(width: RoomStroke.hair)
                VideoInfoList(info: info, isAudio: isAudio, currentTime: session?.currentTime ?? 0) { session?.seek(to: $0) }
                    .frame(width: 260)
            }
        }
        .background(RoomColor.bgMedia)
        .environment(\.colorScheme, .dark)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(RoomColor.bgMedia, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .principal) {
                TitleBlock(title: file.name, meta: Text(verbatim: MetaFormat.join([
                    file.url.deletingLastPathComponent().lastPathComponent,
                    info?.duration.map(MetaFormat.duration),
                    info?.resolution,
                ])))
            }
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button { toggleFavorite() } label: {
                    RoomIcon(name: isFavorite ? "star.fill" : "star")
                        .foregroundStyle(isFavorite ? RoomColor.wood : RoomColor.ink)
                        .frame(width: 44, height: 44)
                }
                .accessibilityLabel(Text(isFavorite ? "즐겨찾기 해제" : "즐겨찾기"))
                if isWide {
                    ShareLink(item: file.url) {
                        RoomIcon(name: "square.and.arrow.up").frame(width: 44, height: 44)
                    }
                    .accessibilityLabel(Text("공유"))
                } else {
                    // 폰은 제목 자리가 좁아서 사진 화면처럼 메뉴로 모아요.
                    Menu {
                        Button { showsInfo = true } label: { Label("정보", systemImage: "info.circle") }
                        ShareLink(item: file.url) { Label("공유", systemImage: "square.and.arrow.up") }
                    } label: {
                        RoomIcon(name: "ellipsis.circle").frame(width: 44, height: 44)
                    }
                    .accessibilityLabel(Text("더 보기"))
                }
            }
        }
        .sheet(isPresented: $showsInfo) {
            NavigationStack {
                VideoInfoList(info: info, isAudio: isAudio, currentTime: session?.currentTime ?? 0, showsHeader: false) { time in
                    session?.seek(to: time)
                    showsInfo = false
                }
                .navigationTitle(Text("정보"))
                .navigationBarTitleDisplayMode(.inline)
            }
            .presentationDetents([.medium, .large])
        }
        .task {
            PlaybackSession.activateAudioSession(isAudio: isAudio)
            let session = self.session ?? PlaybackSession(url: file.url)
            self.session = session
            session.screenDidAppear()
            if info == nil, let asset = session.player.currentItem?.asset as? AVURLAsset {
                info = await VideoLoader.info(for: asset)
            }
        }
        .onDisappear { session?.screenDidDisappear() }
    }

    private func toggleFavorite() {
        if let entry = library.entry(forPath: file.url) {
            library.toggleFavorite(entry.id)
        } else if let entry = try? library.record(url: file.url) {
            library.toggleFavorite(entry.id)
        }
    }
}

/// 정보 표와 구간 목록. iPad 패널과 iPhone 시트가 같이 써요.
private struct VideoInfoList: View {
    let info: VideoInfo?
    var isAudio = false
    let currentTime: Double
    /// 시트는 제목이 이미 '정보'라서 머리글을 숨겨요.
    var showsHeader = true
    let onSeek: (Double) -> Void

    var body: some View {
        List {
            Section {
                if let info {
                    ForEach(info.rows(includesSubtitles: !isAudio, dateText: { $0.formatted(date: .abbreviated, time: .omitted) }), id: \.field) { row in
                        LabeledContent {
                            Text(verbatim: row.value.isEmpty ? String(localized: "없음") : row.value)
                                .roomText(.callout)
                                .foregroundStyle(RoomColor.ink)
                                .monospacedDigit()
                        } label: {
                            Text(Self.label(row.field)).roomText(.callout).foregroundStyle(RoomColor.inkMuted)
                        }
                    }
                } else {
                    ProgressView().frame(maxWidth: .infinity)
                }
            } header: {
                if showsHeader {
                    Text("정보").roomText(.caption).foregroundStyle(RoomColor.inkMuted)
                }
            }
            .listRowBackground(RoomColor.bgSurface)

            if let chapters = info?.chapters, !chapters.isEmpty {
                let current = info?.chapter(at: currentTime)
                Section {
                    ForEach(chapters) { chapter in
                        Button { onSeek(chapter.start) } label: {
                            HStack {
                                Text(verbatim: chapter.title).roomText(.callout).foregroundStyle(RoomColor.ink)
                                Spacer()
                                Text(verbatim: MetaFormat.duration(chapter.start))
                                    .roomText(.code)
                                    .foregroundStyle(RoomColor.inkMuted)
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .listRowBackground(chapter == current ? RoomColor.primarySoft : RoomColor.bgSurface)
                        .accessibilityAddTraits(chapter == current ? .isSelected : [])
                    }
                } header: {
                    Text("구간").roomText(.caption).foregroundStyle(RoomColor.inkMuted)
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(RoomColor.bgSunken)
    }

    private static func label(_ field: VideoInfo.Field) -> LocalizedStringKey {
        switch field {
        case .duration: "길이"
        case .resolution: "해상도"
        case .frameRate: "프레임"
        case .codec: "코덱"
        case .size: "파일 크기"
        case .created: "만든 날"
        case .subtitles: "자막"
        }
    }
}

#Preview("영상 정보 · iPad 패널") {
    VideoInfoList(info: VideoInfo(duration: 84, naturalWidth: 1920, naturalHeight: 1080, frameRate: 30,
                                  videoCodec: "avc1", audioCodec: "mp4a", fileSize: 50_541_363, createdAt: Date(),
                                  chapters: [.init(title: "파일 열기", start: 0), .init(title: "분할 편집", start: 22),
                                             .init(title: "저장하고 공유", start: 65)]),
                  currentTime: 31) { _ in }
        .frame(width: 260, height: 600)
        .environment(\.colorScheme, .dark)
}

#Preview("영상 정보 · 라이트") {
    VideoInfoList(info: VideoInfo(duration: 12, naturalWidth: 1920, naturalHeight: 1080, isRotatedQuarter: true,
                                  frameRate: 29.97, videoCodec: "hvc1", subtitleLanguages: ["한국어"]),
                  currentTime: 0) { _ in }
}

#Preview("오디오 정보") {
    VideoInfoList(info: VideoInfo(duration: 184, audioCodec: "mp4a", fileSize: 2_944_000, createdAt: Date()),
                  isAudio: true, currentTime: 0) { _ in }
}
