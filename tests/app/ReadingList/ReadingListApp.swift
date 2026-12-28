import SwiftUI

@main
struct ReadingListApp: App {
    @State private var model = AppModel()

    var body: some Scene {
        WindowGroup {
            RootView(backups: model.backups)
                .environment(model.library)
                .environment(model.account)
                .environment(model.sync)
                .environment(model.lock)
                .environment(model.router)
        }
        .backgroundTask(.appRefresh(Nightly.id)) { [model] in
            await Nightly.run(model)
        }
    }
}

@MainActor
final class AppModel {
    let library = Library()
    let backups = Backups()
    let lock = AppLock()
    let router = Router()
    let account: Account
    let sync: Sync

    init() {
        let api = API()
        account = Account(api: api)
        sync = Sync(library: library, account: account, api: api)
    }
}
