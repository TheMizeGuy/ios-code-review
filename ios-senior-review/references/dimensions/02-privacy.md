# Dimension 2: Privacy & Data Protection

Privacy is one of the two dominant rejection categories and the fastest-growing one.

| Check | Expected | Evidence |
|---|---|---|
| Privacy manifest | `PrivacyInfo.xcprivacy` in every target; correct Required Reason API codes for all 5 categories (see reason-code table below) | `SOURCE` |
| Required Reason API codes | Codes match the ACTUAL usage scope, not just any valid-looking code. Do not count on the upload check for that: ITMS-91056 is for an empty list, a value of the wrong type or a code from another category (technote TN3181) | `SOURCE` |
| ATT | `requestTrackingAuthorization` before any tracking; all 4 status cases handled | `SOURCE` |
| ATT timing/UX | Prompt only fires while `applicationState == .active` (silently dropped from background); `notDetermined` guard before every call (the system dialog shows once per install — re-calls are no-ops); any custom pre-prompt screen doesn't mimic the system dialog or use manipulative language | `SOURCE` |
| ATT plist string | `NSUserTrackingUsageDescription` present in Info.plist if ATT prompt shown | `SOURCE` |
| Purpose strings | Every permission has `NS*UsageDescription` in Info.plist | `SOURCE` |
| Tracking domains | If `NSPrivacyTracking: true`, `NSPrivacyTrackingDomains` lists all tracking endpoints | `SOURCE` |
| Third-party SDKs | All include compliant privacy manifests AND valid code signatures | `SOURCE` + `BUILD` |
| SDK privacy audit | All deps in `Package.swift` / `Podfile` checked for included privacy manifests | `SOURCE` |
| Privacy report | Xcode Privacy Report generated and reviewed (Product > Generate Privacy Report) | `BUILD` |
| Privacy label diff | Inferred data collection from SDKs / network / analytics / web views compared against declared App Store Connect labels | `SOURCE` + `ASC` |
| Policy-vs-wire drift | On any diff adding a network send or new endpoint: check `git diff --name-only` for a PAIRED privacy-policy/manifest edit in the same change. If a bundled privacy policy exists, grep it for data-egress claims ("no backend", "only X network call", "anonymous") and check every NEW send against each claim — a code-only diff adding off-device data collection is `[R?]`/`[R]` under 5.1.1/2.3, not a deferrable follow-up | `SOURCE` |
| Collected data types | `NSPrivacyCollectedDataTypes` matches actual collection (email, analytics, crash data) | `SOURCE` |
| GDPR/CCPA | Accessible privacy policy; data deletion flow exists | `SOURCE` + `ASC` |
| Manifest hygiene | Keep `PrivacyInfo.xcprivacy` free of XML comments — plausible (unconfirmed) ITMS-91056 contributor observed in production; rationale belongs in a sibling doc | `SOURCE`, P3 at most |
| Account deletion | Full deletion available (required June 2022); Apple ID token revocation on delete | `SOURCE` |
| IDFA access | Only after ATT authorization (returns all-zero UUID otherwise) | `SOURCE` |

Required Reason API reason codes (the 5 categories). These are the common ones; match the code to the actual use. All 17, each with its conditions, are on Apple's page `documentation/bundleresources/app-privacy-configuration/nsprivacyaccessedapitypes/nsprivacyaccessedapitypereasons`, in its JSON under `possibleValues`:

| Category | Codes | Scope gotcha |
|---|---|---|
| UserDefaults | `CA92.1` (app-private) / `1C8F.1` (App Group shared) / `C56D.1` (third-party SDK only) / `AC6B.1` (MDM managed configuration) | **App-Group UserDefaults access MUST use `1C8F.1`**: `CA92.1` covers only what this app alone can read, and `C56D.1` is for third-party SDKs |
| File timestamp | `C617.1` (app/group/CloudKit container files) / `3B52.1` (user-granted files) / `DDA9.1` (display to user) | `std::filesystem::exists()` triggers this category via `stat()`; user-selected files need `3B52.1`, not `C617.1` |
| System boot time | `35F9.1` (elapsed time in-app) / `8FFB.1` (absolute event timestamps) | |
| Disk space | `E174.1` (check space before writing) / `85F4.1` (display to user) | |
| Active keyboards | `3EC4.1` (keyboard apps) / `54BD.1` (custom keyboard UI) | |
