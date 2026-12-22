# Dimension 3: Entitlements & Info.plist Audit

Over-requested or unjustified entitlements cause rejections under 2.5.1.

| Check | Expected | Evidence |
|---|---|---|
| Entitlement values | Audit actual `.entitlements` contents, not just presence; justify each capability | `SOURCE` + `BUILD` |
| Entitlement-to-feature fit | Each entitlement maps to a real feature: HealthKit, HomeKit, CarPlay, Associated Domains, APS, etc. | `SOURCE` |
| Export compliance | `ITSAppUsesNonExemptEncryption` declared: `NO` if only standard HTTPS/TLS/system crypto; `YES` + export-compliance documentation if the app implements custom encryption. A false `NO` with custom crypto is a legal/compliance risk, not just a prompt-skip | `SOURCE` |
| Code-signing diagnostics | ITMS-90034 = unsigned embedded framework (check "Embed & Sign"); ITMS-90046 = entitlement not enabled on the App ID before the profile was generated; "profile doesn't include the X capability" = provisioning profiles are point-in-time snapshots — adding a capability to the bundle ID does NOT retroactively update an existing profile; regenerate explicitly (manual signing especially; `-allowProvisioningUpdates` does not fix it) | `BUILD` |
| `UIRequiredDeviceCapabilities` | Matches actual hardware requirements; not over-filtering | `SOURCE` |
| `UIBackgroundModes` | Each enabled mode maps to a concrete feature with user-visible justification | `SOURCE` |
| `CFBundleURLTypes` | Custom URL schemes registered and handled via `.onOpenURL` | `SOURCE` |
| `LSApplicationQueriesSchemes` | Lists only schemes the app still asks about. `canOpenURL` is deprecated since iOS 27: open the URL and handle the failure | `SOURCE` |
| Scene life cycle | The app uses the scene-based life cycle: a SwiftUI `App` does, a UIKit app adopts it with `UIApplicationSceneManifest` and a scene delegate. Built with the iOS 27 SDK, an app without it fails to launch | `SOURCE` |
| `NSUserActivityTypes` | Registered types match donated activities | `SOURCE` |
| Supported orientations | Match the actual UI. An iPad app handles every orientation and window size: `UIRequiresFullScreen` is deprecated since iPadOS 26, where it no longer gives the app the whole screen | `SOURCE` |
| Extension plists | NSE, widget, App Clip extensions have correct `NSExtensionPointIdentifier`, deployment target alignment, entitlement parity | `SOURCE` |
