# Dimension 4: Security

| Check | Expected | Evidence |
|---|---|---|
| Secrets storage | Keychain for credentials, never UserDefaults or plain files; correct `kSecAttrAccessible` level | `SOURCE` |
| ATS exceptions | No blanket `NSAllowsArbitraryLoads`; check `...InWebContent`, `...ForMedia`, per-domain `NSExceptionDomains` with TLS version and justification text | `SOURCE` |
| Certificate pinning | Do not ask for it: Apple says that in most cases it is not necessary and should be avoided. Where an app does pin, a changed server key cuts off every installed copy until it updates, so it needs a second pinned key | `SOURCE` |
| Input validation | All user input validated; parameterized queries; WebView restrictions | `SOURCE` |
| Screenshot protection | Sensitive data covered via scene lifecycle when displaying sensitive content | `SOURCE` |
| Debug logging | No tokens in release logs; `OSLog` with `.private` for sensitive data | `SOURCE` |
| Biometric auth | `canEvaluatePolicy` before `evaluatePolicy`; `NSFaceIDUsageDescription` in plist | `SOURCE` |
| No hardcoded secrets | API keys, tokens, credentials not in source; no embedded certificates | `SOURCE` |
