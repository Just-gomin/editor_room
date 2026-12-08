import EditoRoomCore
import SwiftUI

@main
struct EditoRoomApp: App {
    @State private var model: AppModel

    init() {
        let model = AppModel()
        #if DEBUG
        if let samples = DebugSamples.install(), model.library.entry(forPath: samples) == nil {
            _ = try? model.library.record(url: samples)
        }
        #endif
        _model = State(initialValue: model)
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(model)
                .environment(model.library)
                .environment(model.settings)
                .environment(model.pro)
                .environment(model.ads)
                .environment(\.fileNavigator, model.navigator)
                .environment(\.backupStore, model.backups)
                .tint(RoomColor.primary)
                .preferredColorScheme(model.settings.appearance.colorScheme)
                .onOpenURL { model.open($0) }
                .task { await model.pro.start() }
                .task(id: model.pro.status) { await model.ads.prepare(pro: model.pro.status) }
        }
    }
}
