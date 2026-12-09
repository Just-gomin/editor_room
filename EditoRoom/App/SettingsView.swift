import SwiftUI

/// 설정: 화면 모드, 자동 저장, 정보
struct SettingsView: View {
    #if DEBUG
    /// 스토어 스크린샷용. DEBUG 빌드에만 있어요.
    @AppStorage("debug.hideAds") private var debugHideAds = false
    #endif
    @Environment(AppSettings.self) private var settings
    @Environment(ProStore.self) private var pro
    @Environment(AdsController.self) private var ads
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        @Bindable var settings = settings
        NavigationStack {
            Form {
                Section {
                    Picker(selection: $settings.appearance) {
                        ForEach(AppSettings.Appearance.allCases) { option in
                            Text(option.label).tag(option)
                        }
                    } label: {
                        Text("화면 모드").roomText(.body)
                    }
                } header: {
                    Text("화면").roomText(.caption).foregroundStyle(RoomColor.inkMuted)
                }
                .listRowBackground(RoomColor.bgSurface)

                Section {
                    Toggle(isOn: $settings.autosave) {
                        Text("자동 저장").roomText(.body)
                    }
                    .tint(RoomColor.primary)
                } header: {
                    Text("편집").roomText(.caption).foregroundStyle(RoomColor.inkMuted)
                } footer: {
                    Text("켜면 입력을 멈추고 2초 뒤 원래 파일에 저장해요. 꺼 두면 저장을 눌렀을 때만 저장하고, 그 전까지는 앱 안에 백업해 둬요.")
                        .roomText(.caption)
                }
                .listRowBackground(RoomColor.bgSurface)

                Section {
                    NavigationLink {
                        ProView()
                    } label: {
                        LabeledContent {
                            if pro.isPro {
                                Text("사용 중").roomText(.body)
                            }
                        } label: {
                            Text("광고 제거").roomText(.body)
                        }
                    }
                } header: {
                    Text("editoroom Pro").roomText(.caption).foregroundStyle(RoomColor.inkMuted)
                }
                .listRowBackground(RoomColor.bgSurface)

                if ads.privacyOptionsRequired && !pro.isPro {
                    Section {
                        Button {
                            Task { await ads.presentPrivacyOptions() }
                        } label: {
                            Text("개인정보 옵션").roomText(.body).foregroundStyle(RoomColor.primary)
                        }
                    } header: {
                        Text("광고").roomText(.caption).foregroundStyle(RoomColor.inkMuted)
                    } footer: {
                        Text("광고에 쓰는 정보의 동의를 바꾸거나 철회해요.").roomText(.caption)
                    }
                    .listRowBackground(RoomColor.bgSurface)
                }

                Section {
                    NavigationLink {
                        LicensesView()
                    } label: {
                        Text("오픈소스 라이선스").roomText(.body)
                    }
                    LabeledContent {
                        Text(verbatim: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "")
                            .roomText(.body)
                    } label: {
                        Text("버전").roomText(.body)
                    }
                } header: {
                    Text("정보").roomText(.caption).foregroundStyle(RoomColor.inkMuted)
                }
                .listRowBackground(RoomColor.bgSurface)

                #if DEBUG
                Section {
                    Toggle(isOn: $debugHideAds) {
                        Text(verbatim: "Hide ads (screenshots)").roomText(.body)
                    }
                } header: {
                    Text(verbatim: "Debug").roomText(.caption).foregroundStyle(RoomColor.inkMuted)
                }
                .listRowBackground(RoomColor.bgSurface)
                #endif
            }
            .foregroundStyle(RoomColor.ink)
            .tint(RoomColor.primaryStrong)
            .scrollContentBackground(.hidden)
            .background(RoomColor.bgSunken)
            .navigationTitle(Text("설정"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("완료") { dismiss() }
                }
            }
        }
    }
}

struct LicensesView: View {
    private let items: [(String, String)] = [
        ("Pretendard", "SIL Open Font License 1.1 · Kil Hyung-jin"),
        ("JetBrains Mono", "SIL Open Font License 1.1 · JetBrains"),
        ("Runestone", "MIT License · Simon B. Støvring"),
        ("TreeSitterLanguages", "MIT License · Simon B. Støvring"),
        ("Tree-sitter", "MIT License · Max Brunsfeld"),
        ("swift-markdown", "Apache License 2.0 · Apple Inc."),
        ("swift-cmark", "BSD 2-Clause · John MacFarlane, GitHub"),
    ]

    var body: some View {
        List(items, id: \.0) { item in
            VStack(alignment: .leading, spacing: RoomSpace.space1) {
                Text(verbatim: item.0).roomText(.body).foregroundStyle(RoomColor.ink)
                Text(verbatim: item.1).roomText(.caption).foregroundStyle(RoomColor.inkMuted)
            }
            .padding(.vertical, RoomSpace.space1)
            .listRowBackground(RoomColor.bgSurface)
        }
        .scrollContentBackground(.hidden)
        .background(RoomColor.bgSunken)
        .navigationTitle(Text("오픈소스 라이선스"))
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview("설정 · 라이트") {
    SettingsView().environment(AppSettings()).environment(ProStore(defaults: UserDefaults(suiteName: "preview.pro")!)).environment(AdsController())
}

#Preview("설정 · 다크") {
    SettingsView().environment(AppSettings()).environment(ProStore(defaults: UserDefaults(suiteName: "preview.pro")!)).environment(AdsController())
        .preferredColorScheme(.dark)
}
