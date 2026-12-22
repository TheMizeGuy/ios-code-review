# Dimension 9: Swift Language Quality

| Check | Expected | Evidence |
|---|---|---|
| API design | Swift API Design Guidelines | `SOURCE` |
| Optionals | No force unwrap or `try!` that an input, a server answer or a race can reach. For the rest, the project's own rule decides | `SOURCE` |
| Error handling | No empty `catch {}`; an error reaches someone who can act on it. Untyped `throws` is the right default in app code, so do not suggest typed throws | `SOURCE` |
| Value vs reference | Structs for data models; classes only for identity/shared mutable state | `SOURCE` |
| Deprecated APIs | In the code under review: StoreKit 1, `UIWebView`, `PreviewProvider`, `UIScreen.main`, app-delegate life-cycle methods. Look anything else up in the installed SDK; `NSPredicate` is not deprecated | `SOURCE` |
| Changed expectations | For each existing assertion, pin or golden value the diff changes (search the whole test tree, for reading only: a file list you were given still bounds what you review): what the old value protected, who sees the difference, and what else reads the constant behind it | `SOURCE` |
