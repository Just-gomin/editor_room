import EditoRoomCore
import StoreKit
import SwiftUI

/// 광고 제거(editoroom Pro) 구매·복원. 구매 버튼은 시스템 `ProductView`를 써요.
struct ProView: View {
    @Environment(ProStore.self) private var store

    var body: some View {
        @Bindable var store = store
        List {
            Section {
                if store.isPro {
                    Label {
                        Text("광고 없이 쓰고 있어요").roomText(.body)
                    } icon: {
                        RoomIcon(name: "checkmark.circle", style: .body)
                            .foregroundStyle(RoomColor.primaryStrong)
                    }
                } else if let product = store.product {
                    ProductView(product)
                        .productViewStyle(.large)
                        .padding(.vertical, RoomSpace.space2)
                } else if store.productFailed {
                    VStack(alignment: .leading, spacing: RoomSpace.space2) {
                        Text("상품 정보를 불러오지 못했어요. 인터넷 연결을 확인해 주세요.").roomText(.body)
                        Button("다시 시도") {
                            Task { await store.loadProduct() }
                        }
                        .roomText(.body)
                        .foregroundStyle(RoomColor.primary)
                    }
                    .padding(.vertical, RoomSpace.space1)
                } else {
                    HStack {
                        Spacer()
                        ProgressView()
                        Spacer()
                    }
                    .frame(minHeight: 44)
                }
            } footer: {
                VStack(alignment: .leading, spacing: RoomSpace.space1) {
                    Text("광고만 사라져요. 모든 기능은 지금처럼 무료예요.")
                    Text("한 번 사면 같은 Apple 계정의 iPhone·iPad에서 계속 써요.")
                }
                .roomText(.caption)
            }
            .listRowBackground(RoomColor.bgSurface)

            Section {
                Button {
                    Task { await store.restore() }
                } label: {
                    HStack {
                        Text("구매 복원").roomText(.body).foregroundStyle(RoomColor.primary)
                        Spacer()
                        if store.isWorking { ProgressView() }
                    }
                }
                .disabled(store.isWorking)
            } footer: {
                Text("기기를 바꿨거나 앱을 다시 설치했다면 눌러 주세요.").roomText(.caption)
            }
            .listRowBackground(RoomColor.bgSurface)
        }
        .foregroundStyle(RoomColor.ink)
        .tint(RoomColor.primaryStrong)
        .scrollContentBackground(.hidden)
        .background(RoomColor.bgSunken)
        .navigationTitle(Text("광고 제거"))
        .navigationBarTitleDisplayMode(.inline)
        .task { await store.loadProduct() }
        .onInAppPurchaseCompletion { _, result in
            await store.handle(result)
        }
        .alert(Text(verbatim: store.notice ?? ""), isPresented: Binding(
            get: { store.notice != nil },
            set: { if !$0 { store.notice = nil } }
        )) {
            Button("확인", role: .cancel) {}
        }
    }
}

#Preview("광고 제거 · 라이트") {
    NavigationStack { ProView() }
        .environment(ProStore(defaults: UserDefaults(suiteName: "preview.pro")!))
}

#Preview("광고 제거 · 다크") {
    NavigationStack { ProView() }
        .environment(ProStore(defaults: UserDefaults(suiteName: "preview.pro")!))
        .preferredColorScheme(.dark)
}
