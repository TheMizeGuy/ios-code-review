# Dimension 9: Swift Language Quality

| Check | Expected | Evidence |
|---|---|---|
| API design | Swift API Design Guidelines | `SOURCE` |
| Optionals | No force-unwrap outside `@IBOutlet`; proper optional chaining and `guard let` | `SOURCE` |
| Error handling | No empty `catch {}`; errors propagated or handled meaningfully; typed throws where possible | `SOURCE` |
| Value vs reference | Structs for data models; classes only for identity/shared mutable state | `SOURCE` |
| Deprecated APIs | Project-wide sweep: `UIWebView`, `NSPredicate` → `#Predicate`, `PreviewProvider` → `#Preview`, deprecated StoreKit 1, old lifecycle hooks | `SOURCE` |
| Changed expectations | For each existing assertion, pin or golden value the diff changes (search the whole test tree, for reading only: a file list you were given still bounds what you review): what the old value protected, who sees the difference, and what else reads the constant behind it | `SOURCE` |
