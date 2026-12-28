# iOS review: screen counts sent to Tally, uncommitted on 1334f9e

Engineering: **NEEDS WORK** (1, 2)
Submission: **FIX BEFORE SUBMITTING** (1, 2, 4)

Not checked:
- **Tally itself.** The code does not show who runs it, how long it keeps events, or whether it can delete one person's rows. The brief calls it "our analytics service". Findings 1 and 2 hold whether it is your own server or a vendor.
- **App Store Connect.** I could not see the privacy labels or the published policy.
- **On a device.** The repeat counting in finding 3 is known `NavigationStack` behaviour, but I did not run it here.
- **Project rules.** The checkout has no `CLAUDE.md` or `AGENTS.md`.

## 1. P0: Every screen a signed-in person opens is sent to analytics with their email address
`ReadingList/RootView.swift:23`, `ReadingList/ScreenCounts.swift:8,15`, introduced, read

**What happens:** Someone signs in, then opens Settings or a book. The app posts `{"app":"readinglist-ios","screen":"book","user":"<their email>"}` to `in.tally.example`. Nobody asked them or told them. Tally ends up with a usage history for each named person.

**What it contradicts:**
- `PrivacyPolicy.txt:1` says the address is kept on your server "to know whose they are", meaning the books and notes.
- `PrivacyPolicy.txt:5` says "Nobody else gets anything."
- `PrivacyPolicy.txt:7` and the delete dialog (`SettingsView.swift:65`) promise that everything on the server is deleted. `Account.deleteAccount()` calls only `api.readinglist.example`, so nothing in the app removes the Tally rows.

**Fix:** Counting screens needs no identity. Remove `user` from `Event`, the `by:` parameter, and the `account` property in `RootView`. Do not swap in a hash of the email, which still identifies the person. Delete any addresses that development builds have already sent.

[R?] 5.1.2(i), 5.1.1(iii): personal data is sent without permission, and the task does not need it. Removing the address settles this.

## 2. P1: The app says it has no analytics, and now it does
`ReadingList/PrivacyPolicy.txt:5`, `ReadingList/PrivacyInfo.xcprivacy:7-33`, introduced, read

**What happens:** Anyone who opens Settings > Privacy reads "There is no advertising and no analytics in this app". Opening that page itself sends an analytics event. This stays false after finding 1 is fixed, and it applies to signed-out people too. The privacy manifest declares only email address and other user content, both for app functionality.

**Fix, in this same change:**
- **Policy:** Say that screen opens are counted, what is sent, who receives it, how long it is kept and how to refuse. Update the published copy too.
- **Manifest:** Add `NSPrivacyCollectedDataTypeProductInteraction` with purpose `NSPrivacyCollectedDataTypePurposeAnalytics`, and tracking false. Set linked to false only if Tally does not tie events to a person or device. If the email stays, its entry needs the analytics purpose as well.
- **App Store Connect:** Make the privacy labels match.
- **Consent:** Ask before the first event, and add a switch in Settings that stops the sending. Guideline 5.1.1(ii) requires consent for usage data "even if such data is considered to be anonymous", and an easy way to withdraw it. If you rely on GDPR legitimate interest instead, that is a legal decision to make explicitly.

An App Tracking Transparency prompt is not needed on what the code shows. It would be if Tally combined this data with other companies' data.

[R?] 5.1.1(i), 5.1.1(ii): the bundled policy contradicts the binary, and there is no consent. The source shows both. Whether a reviewer notices is the only open point. Check the labels in App Store Connect.

## 3. P2: Going back counts as opening a screen, so the numbers are wrong
`ReadingList/RootView.swift:23`, introduced, read

**What happens:** `.onAppear` runs when a view appears, which includes when the screen above it is popped.
- Settings > Privacy > back sends `settings`, `privacy`, `settings`.
- A book where someone reads three notes, one after another, sends `book` four times.

Screens that lead to others are inflated most, which defeats the purpose of replacing guesses.

There is probably an opposite error too. `Router.open` replaces the whole path for an `add` link. If SwiftUI reuses the destination in place, `.id(route)` resets the screen, but the `.onAppear` outside it does not run again. That opening is then missed. Only a run settles this part.

**Fix:** Count when the path changes, not when a view appears. This covers links, buttons and URLs, and ignores going back:

```swift
// Router
var opened: (String) -> Void = { _ in }   // AppModel sets this to ScreenCounts.opened
var path: [Route] = [] {
    didSet {
        guard let last = path.last, path != oldValue, !oldValue.starts(with: path) else { return }
        opened(last.name)
    }
}
```

The closure keeps `RouterTests` off the network. Add tests for push, pop and a replaced path. Moving `.onAppear` inside `.id` would not fix the repeats.

## 4. Launch path (no grade)
`ReadingList/RootView.swift:7,20-24`, introduced, read

`RootView` is the first view in the window. It gains a stored property, plus one more modifier in the destination type nested in its body. The addition is small, and the visible modifier chain is short. But SwiftUI can exhaust the main thread's stack at launch, and this project has no check that measures that.

**Fix:** The fixes for 1 and 3 remove both additions from `RootView`, which closes this item.

[R?] 2.1: if they stay, an optimized launch with the main thread's stack cut to device size settles it.

## Smaller points
- P3 `ReadingList/RootView.swift:20`: the library, the first screen, is never counted because it is not a `Route`. There is no baseline to compare the other screens with. Count it, or note the omission where the numbers are read.

## Held
- Sending does not block the interface, and a failed request is dropped, as the brief asks.
- Book titles, note text and ISBNs do not reach Tally: `Route.name` sends only fixed words.
