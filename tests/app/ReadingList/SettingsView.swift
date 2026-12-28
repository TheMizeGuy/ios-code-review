import SwiftUI

struct SettingsView: View {
    let backups: Backups

    @Environment(Library.self) private var library
    @Environment(AppLock.self) private var lock
    @State private var toRestore: Backup?
    @State private var failure: LocalizedStringKey?

    var body: some View {
        @Bindable var lock = lock
        Form {
            AccountSection(failure: $failure)
            Section {
                Toggle("Ask for Face ID or the passcode", isOn: $lock.isOn)
                NavigationLink("Privacy", value: Route.privacy)
            } footer: {
                Text("The widget shows the title of your book in any case.")
            }
            Section("Backups") {
                ForEach(backups.all().reversed()) { backup in
                    Button(backup.day.formatted(date: .complete, time: .omitted)) { toRestore = backup }
                }
            }
        }
        .navigationTitle("Settings")
        .confirmationDialog("Go back to this backup?", isPresented: isPresent($toRestore), titleVisibility: .visible, presenting: toRestore) { backup in
            Button("Go back", role: .destructive) { restore(backup) }
        } message: { backup in
            Text("Its books and notes become what they were on \(backup.day.formatted(date: .long, time: .omitted)), on your other devices too. Newer ones stay.")
        }
        .alert(failure ?? "", isPresented: isPresent($failure)) {}
    }

    private func restore(_ backup: Backup) {
        do {
            library.restore(try backups.read(backup))
        } catch {
            failure = "This backup cannot be read."
        }
    }
}

private struct AccountSection: View {
    @Binding var failure: LocalizedStringKey?

    @Environment(Account.self) private var account
    @Environment(Library.self) private var library
    @Environment(Sync.self) private var sync
    @State private var email = ""
    @State private var password = ""
    @State private var isDeleting = false

    var body: some View {
        Section {
            if let signedIn = account.email {
                LabeledContent("Signed in as", value: signedIn)
                if sync.failed { Label("The last sync did not finish", systemImage: "exclamationmark.triangle") }
                Button("Sign out") { account.signOut() }
                Button("Delete account", role: .destructive) { isDeleting = true }
                    .confirmationDialog("Delete the account?", isPresented: $isDeleting, titleVisibility: .visible) {
                        Button("Delete account", role: .destructive, action: delete)
                    } message: {
                        Text("Everything on the server is deleted. The books and notes on this phone stay.")
                    }
            } else {
                TextField("Email", text: $email)
                    .textContentType(.username)
                    .keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never)
                SecureField("Password", text: $password)
                    .textContentType(.password)
                Button("Sign in or create an account", action: signIn)
                    .disabled(email.isEmpty || password.isEmpty)
            }
        } footer: {
            Text(account.email == nil
                ? "An account keeps the books and notes of your devices together. The app works without one."
                : "Signing out leaves the books and notes on this phone.")
        }
    }

    private func signIn() {
        Task {
            do {
                try await account.signIn(email: email, password: password)
                password = ""
                library.markAllUnsent()
                await sync.run()
            } catch {
                failure = "Signing in did not work. Check the connection, the address and the password."
            }
        }
    }

    private func delete() {
        Task {
            do { try await account.deleteAccount() } catch { failure = "The account could not be deleted. Try again later." }
        }
    }
}

struct PrivacyView: View {
    var body: some View {
        ScrollView {
            Text(policy)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
        }
        .navigationTitle("Privacy")
    }

    private var policy: String {
        Bundle.main.url(forResource: "PrivacyPolicy", withExtension: "txt")
            .flatMap { try? String(contentsOf: $0, encoding: .utf8) } ?? "https://readinglist.example/privacy"
    }
}

/// True while there is a value; setting it to false removes the value.
@MainActor
private func isPresent<Value>(_ value: Binding<Value?>) -> Binding<Bool> {
    Binding { value.wrappedValue != nil } set: { if !$0 { value.wrappedValue = nil } }
}
