# iOS review: count which screens are opened (uncommitted change on 910de7b)

Engineering: **NEEDS WORK** (1, 2, 3)
Submission: **FIX BEFORE SUBMITTING** (1, 2, 4, 5)

Not checked:
- Nothing was built or run. Finding 3 rests on how `NavigationStack` normally behaves. Apple's `onAppear` page leaves the exact timing open.
- The code does not show who runs Tally or how long it keeps data. "Our analytics service" could mean your own server or a vendor. I assumed a vendor because the host is outside your domain. Findings 1 and 2 hold either way; the third-party part, 5.1.2(i), applies only if it is a vendor.
- App Store Connect privacy labels, the hosted privacy policy and any App Tracking Transparency (ATT) duty. ATT applies only if Tally combines this data with other companies' data for advertising or passes it to a data broker.

## 1. P0: a signed-in person's email address goes to the analytics service with every screen
`ReadingList/RootView.swift:23`, `ReadingList/ScreenCounts.swift:11-17`, introduced, read

Someone signs in, then opens a book. The app posts `{"app":"readinglist-ios","screen":"book","user":"<their email>"}` to `in.tally.example`. The same happens on each later screen, so Tally gets a usage history under a real identity. Nobody was asked.

- **It breaks the app's own policy.** `PrivacyPolicy.txt:5` says "Nobody else gets anything."
- **It survives account deletion.** `Account.deleteAccount()` calls only your own API, so the Tally records stay. The policy (line 7) promises that everything on the server goes with the account.

Counting screens does not need a person.

Fix: remove `user` from `Event`, the `by:` parameter, and the new `account` property in `RootView`. Don't substitute a hashed email, which Apple also counts as an email address. Have Tally delete any addresses already received from test builds.

[R?] 5.1.1(i), 5.1.1(ii), 5.1.2(i): the code proves the undisclosed send. Whether the reviewer notices it is open.

## 2. P1: the app says it has no analytics and collects them without asking
`ReadingList/PrivacyPolicy.txt:5`, `ReadingList/ScreenCounts.swift:11`, introduced, read

A person opens Settings > Privacy and reads "There is no advertising and no analytics in this app." Opening that page has just sent a `privacy` event to Tally. This stays true after finding 1 is fixed.

Guideline 5.1.1(ii) requires consent for usage data "even if such data is considered to be anonymous", and an easy way to withdraw it.

Fix, in this same change:
- Ask before the first event, send nothing until the person agrees, and add a switch in Settings.
- Rewrite the policy to say what is sent, to whom, why, for how long, and how to stop it. Update the hosted copy too.

[R?] 5.1.1(i), 5.1.1(ii): the missing consent and the false statement are certain from source. Whether the reviewer acts on them is open.

## 3. P1: going back counts as opening a screen, so the numbers are wrong
`ReadingList/RootView.swift:20-24`, introduced, read

`onAppear` runs again when a covered screen is uncovered. Take Library → book → note → back → back. The person opened one book and one note, but Tally receives `book`, `note`, `book`. Someone who writes three notes in one visit adds four `book` counts. Screens that lead to others (book, settings, catalogue) are inflated, which defeats the purpose of the change.

The opposite error is also likely. `onAppear` sits outside `.id(route)`, so a `readinglist://add?isbn=…` link that replaces an open screen at the same depth may not be counted. I could not confirm that by reading.

Fix: count where the path changes, in `Router`, and restore the old `navigationDestination` line. All navigation goes through `path`: links, the catalogue's append and deep links.

```swift
var path: [Route] = [] {
    didSet {
        let kept = zip(oldValue, path).prefix { $0 == $1 }.count
        for route in path.dropFirst(kept) { ScreenCounts.opened(route.name) }
    }
}
```

Going back only shortens the path, so it counts nothing. Pass the sender into `Router` so tests can check this and `RouterTests` does not send real requests.

## 4. P2: the privacy manifest does not declare the new collection
`ReadingList/PrivacyInfo.xcprivacy:7-33`, introduced, read

The manifest lists email address and other user content, both for app functionality only. Screen counts are "Product Interaction" data used for analytics.

Fix: add `NSPrivacyCollectedDataTypeProductInteraction` with purpose `NSPrivacyCollectedDataTypePurposeAnalytics`. Set linked to false only once the email is gone and Tally keeps no other identifier. If the email stayed, its entry would need the analytics purpose too. Update the App Store Connect labels to match.

[R?] 5.1.1: App Store Connect settles whether the labels match.

## 5. Launch path: structure added to the root view with no check that measures it
`ReadingList/RootView.swift:7,20-24`, introduced, read

`RootView` is the first view in the window. The change adds a stored `@Environment` property and another modifier inside its body. This is small, but stack-exhaustion crashes at launch come from such additions piling up, and the project has no check for them.

Fix: the fixes for 1 and 3 remove both additions, which closes this item.

[R?] 2.1: otherwise, an optimized launch with the main thread's stack cut to device size settles it.

## Smaller points
- P3 `ReadingList/ScreenCounts.swift:19`: `URLSession.shared` stores cookies on disk. If Tally sets one, it identifies the phone across sign-outs. Use an ephemeral session with cookies turned off, as `API.swift:10` does for its disk cache.
- P3 `ReadingList/RootView.swift:19`: the library is the root and not a `Route`, so it is never counted. If you want a baseline to compare other screens with, count it separately; otherwise say so in the comment on `ScreenCounts`.

## Held
On the paths I traced, sending never blocks the interface and a failed request is dropped, as intended. Screen names carry no book titles, note text, ISBNs or search words.
