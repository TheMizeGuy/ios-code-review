# iOS review: screen counts sent to Tally, uncommitted on efa301e

Engineering: **NEEDS WORK** (1, 2, 3)
Submission: **FIX BEFORE SUBMITTING** (1, 2, and the open launch-path item 4)

Not checked:
- **Repeat counts:** I read finding 3 from the code and from how `NavigationStack` normally behaves. I did not run it. Opening a book, then a note, then going back while watching the requests would confirm it.
- **Who runs Tally:** the brief says "our analytics service", but the host is `in.tally.example`, not `readinglist.example`. Findings 1 and 2 hold either way. If Tally is another company, the third-party sharing rules in 5.1.2(i) apply too.
- **What Tally does with the data:** `NSPrivacyTracking` = false is right only if Tally does not combine it with other companies' data for advertising or pass it to data brokers. Its contract or settings would show that.
- **App Store Connect:** I could not see the privacy labels or the published policy.

## 1. P0: Every opened screen sends a signed-in person's email address to the analytics service
`ReadingList/RootView.swift:23`, `ReadingList/ScreenCounts.swift:8,11-16`, introduced, read

A signed-in person opens any book. The app then POSTs `{"app":…,"screen":"book","user":"<their email>"}` to Tally. This repeats for every pushed screen, so Tally gets a usage history under a real identity. Nobody is asked or told.

- **The purpose does not need it.** Counting screens needs no user at all.
- **It breaks the policy's promises.** `PrivacyPolicy.txt:1` says the email is kept on "our own server" to know whose the books are.
- **Deletion does not reach it.** `Account.deleteAccount()` only calls the app's own API. The events at Tally stay, although the policy says everything on the server is deleted.

Fix: remove `user` from `Event`, the `by:` parameter, and the new `account` property in `RootView`. Do not replace the email with a hash, which still identifies the person. Send through a session without cookies, because `URLSession.shared` stores any cookie Tally sets and that could link the events again. Ask Tally to delete any addresses already received from test builds.

[R?] 5.1.2(i), 5.1.1(iii): personal data is sent without permission and beyond what the task needs. The code proves the sending; whether App Review notices it is up to them.

## 2. P1: The app collects usage data while its own Privacy screen says it has no analytics
`ReadingList/PrivacyPolicy.txt:5`, `ReadingList/PrivacyInfo.xcprivacy:7-33`, `ReadingList/ScreenCounts.swift:11`, introduced, read

Someone opens Settings > Privacy and reads "Nobody else gets anything. There is no advertising and no analytics in this app." Opening that screen has just sent a `privacy` event. Removing the email does not fix this. Guideline 5.1.1(ii) requires consent for usage data "even if such data is considered to be anonymous", and an easy way to withdraw it. The app has neither.

Fix, in the same change:
- **Consent:** ask before the first event, keep the default off, and add a switch in Settings. `ScreenCounts.opened` sends nothing while it is off.
- **Policy:** replace line 5, and update the web version. Say what is counted, that Tally receives it, why, how long it is kept and how to turn it off.
- **Privacy manifest:** add `NSPrivacyCollectedDataTypeProductInteraction` with purpose `NSPrivacyCollectedDataTypePurposeAnalytics`, tracking false. Linked is false only once finding 1 is fixed. If the email stays, its entry needs the analytics purpose too.
- **App Store Connect:** update the privacy labels to match.

[R?] 5.1.1(i), 5.1.1(ii): the false policy and missing consent are proven by the source. The labels need a look in App Store Connect.

## 3. P1: Going back to a screen counts it as opened again
`ReadingList/RootView.swift:20-24`, introduced, read

`.onAppear` runs when a covered screen comes back, not only when it is opened. Someone opens a book, reads three notes and returns after each one. Tally gets four `book` events for one opening. Settings > Privacy > back likewise counts Settings twice. Screens that lead to others are inflated most, so the numbers mislead on the question they were added to answer.

The opposite can happen too. `.onAppear` sits outside `.id(route)`. If an `add` link arrives while another screen is open at the same depth, the content is replaced but the outer `.onAppear` may not run again.

Fix: count once per opened route and put the counter inside the `.id`, so its state resets with the route:

```swift
private struct CountOpening: ViewModifier {
    let name: String
    @State private var isCounted = false
    func body(content: Content) -> some View {
        content.onAppear {
            guard !isCounted else { return }
            isCounted = true
            ScreenCounts.opened(name)
        }
    }
}
// screen(for: route).modifier(CountOpening(name: route.name)).id(route)
```

## 4. Launch path, no grade: structure added to the root view with no launch check
`ReadingList/RootView.swift:7,20-24`, introduced, read

The change adds a stored property to `RootView` and a modifier to the view type inside its `body`. The project has no test for launch stack use. The addition is small and the root's modifier chain is short, so I see no sign of a crash. Fixing finding 1 removes the stored property.

[R?] 2.1: an optimized launch with the main thread's stack cut to device size settles it. This holds an App Review submission, not a TestFlight upload.

## Smaller points
- P3 `ReadingList/RootView.swift:19`: the library, the first screen, is never counted because only pushed routes are. Count it, or say in the `ScreenCounts` comment that it is left out, so nobody reads the missing number as no use.

## Held
Held on the paths I traced: a failed or slow Tally request does not block or show anything in the app, and no book title, note text or ISBN gets into an event.
