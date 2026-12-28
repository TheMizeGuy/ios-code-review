import SwiftUI

struct RootView: View {
    let backups: Backups

    @Environment(Library.self) private var library
    @Environment(Sync.self) private var sync
    @Environment(AppLock.self) private var lock
    @Environment(Router.self) private var router
    @Environment(\.scenePhase) private var phase

    /// The app switcher keeps a picture of the screen, so the library is covered there too.
    private var isCovered: Bool { lock.isLocked || (lock.isOn && phase != .active) }

    var body: some View {
        @Bindable var router = router
        NavigationStack(path: $router.path) {
            LibraryView()
                .navigationDestination(for: Route.self) { screen(for: $0).id($0) }
        }
        .disabled(isCovered)
        .accessibilityHidden(isCovered)
        .overlay {
            if isCovered { LockView() }
        }
        .onOpenURL { router.open($0) }
        .task(id: library.changes) {
            // Two seconds after the last change. The sync itself is not cancelled by the next one.
            guard (try? await Task.sleep(for: .seconds(2))) != nil else { return }
            Task { await sync.run() }
        }
        .onChange(of: phase, initial: true) {
            switch phase {
            case .active:
                Task { await sync.run() }
            case .background:
                lock.lock()
                Nightly.schedule()
            default:
                break
            }
        }
    }

    @ViewBuilder
    private func screen(for route: Route) -> some View {
        switch route {
        case .book(let id):
            BookView(id: id)
        case .note(let id):
            if let note = library.note(id) { NoteEditor(note: note) } else { Missing(title: "This note is no longer on this phone") }
        case .newNote(let note):
            NoteEditor(note: note)
        case .add(let isbn):
            AddBookView(isbn: isbn)
        case .catalogue:
            CatalogueView()
        case .settings:
            SettingsView(backups: backups)
        case .privacy:
            PrivacyView()
        }
    }
}

struct Missing: View {
    let title: LocalizedStringKey

    var body: some View {
        ContentUnavailableView(title, systemImage: "questionmark.folder")
    }
}
