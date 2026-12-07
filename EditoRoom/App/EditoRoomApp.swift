import SwiftUI

@main
struct EditoRoomApp: App {
    @State private var inbox = OpenInbox()
    @State private var recent = BookmarkStore()
    @State private var pro = ProStore()
    @State private var ads = AdsController()

    var body: some Scene {
        WindowGroup {
            SpikeHome()
                .environment(inbox)
                .environment(recent)
                .environment(pro)
                .environment(ads)
                .tint(RoomColor.primary)
                .onOpenURL { inbox.receive($0) }
                .task {
                    // Pro 여부를 먼저 확인한 뒤에만 광고 SDK 시작을 판단해요.
                    await pro.start()
                    await ads.startIfAllowed(isPro: pro.isPro)
                }
        }
    }
}
