# Dimension 7: SwiftUI / UIKit Patterns

| Check | Expected | Evidence |
|---|---|---|
| State management | `@State` private; `@Observable` for models; `@Environment` for injection | `SOURCE` |
| Views that must update | When a diff moves a read of observed state (into a closure, a child view, a computed key) or adds `.equatable()` or a custom `==`, name an input whose change must redraw the view and show the view still observes it or the key carries it, values captured by `Binding(get:set:)` included. Where one action writes several states, say what a body pass between the writes shows; `.onChange` can deliver two changes as one call | `SOURCE`, confirm at `RUNTIME` |
| Navigation | `NavigationStack` with `NavigationPath`, not deprecated `NavigationView` | `SOURCE` |
| Async work | `.task {}` modifier, not `.onAppear { Task {} }` | `SOURCE` |
| Lists | Stable `.id()` identifiers; `LazyVStack` for unbounded content | `SOURCE` |
| UIKit interop | `UIViewRepresentable` with proper `Coordinator`; cleanup in `dismantleUIView` | `SOURCE` |
| Previews | `#Preview` macro, not `PreviewProvider` | `SOURCE` |
| View decomposition | No mega-views; extracted subviews for reuse/readability | `SOURCE` |
| Launch-path view type size and depth | App-root, scene-root and first-screen views keep each `Body` under 8,192 B and their generic nesting shallow; heavy subtrees sit behind nominal `View`/`ViewModifier` boundaries; observer modifiers are mounted as a sibling, never wrapped around the root. Full check below | `SOURCE` (risk), confirmed by measurement or an optimized launch on a cut stack |

## Launch-path stack exhaustion (a launch crash that ordinary runs miss)

SwiftUI can run the main thread out of stack during the first render and crash the app before it draws a frame. The crash log shows `EXC_BAD_ACCESS` / `KERN_PROTECTION_FAILURE` on the main-thread stack guard page, reported as "Thread stack size exceeded due to excessive recursion" or "Could not determine thread index for stack guard region". The stack is Swift demangler or `TypeDecoder` recursion under SwiftUI `_makeView` frames, with either no app frames but `main` or a single root-view `body.getter`. The OS elides the middle of such stacks, so frame numbers jump by hundreds or more (213 -> 1870), and that gap is the recursion depth.

Whether a build crashes depends on the stack left for that (device, OS, restored state), so an old phone and a current flagship can both crash while others launch the same build. Three consumers of the same stack add up:

1. **Attribute byte size.** AttributeGraph names every attribute type of 8,192 B or more at first render (its "large attribute" INFO log, on by default on every stock device). Naming a type runs the Swift demangler, which recurses once per nested generic level (`swift_getTypeName` -> `_swift_buildDemanglingForMetadata`). An inline subtree inside `.overlay {}`, `.background {}`, `.safeAreaInset {}` or container content is stored by value, so it inflates the parent's `Body` size.
2. **Type nesting.** Every modifier wraps the view in another `ModifiedContent<...>`, so an outermost modifier chain's length is the type's nesting depth, and transitive `some View` helpers add to it. Device Release codegen can instantiate that metadata from a mangled name at runtime (`__swift_instantiateConcreteTypeFromMangledNameV2` -> `TypeDecoder` recursion). One more modifier can separate a build that launches from one that crashes on every launch; the observed limit was about 42 outermost modifiers.
3. **Native construction depth.** Each modifier wrapping the root adds `_makeView` frames before the child is built, about 7-8 for each `.onChange(of:)`.

Identify the launch path before judging a diff. Start at the `@main` App's `WindowGroup` content and follow every wrapper view, `ViewModifier` and `View` extension applied at or above the scene root, which often live in other files, down to the first screen and everything it renders in its first frame: overlays, insets, toolbars, list rows, `UIHostingConfiguration` cells, and the screen restored from saved state. A changed file or helper is on the launch path if you can reach it from that tree by Grepping for its type and function names and following the callers up to the scene root. Look for:

- A launch-path attribute value (a view struct, a `Body`, or a closure-produced value such as a `ForEach` row) that plausibly reaches 8 KB: large inline subtrees in `.overlay {}` / `.background {}` / `.safeAreaInset {}` / container content, many stored properties, deep transitive `some View` helpers.
- Any new wrapper or modifier at or above the scene root, and outermost chains on root and first-screen bodies that approach 40.
- Observer and side-effect modifiers (`.onChange`, `.task`, `.onReceive`, and presenters that do not anchor to a source view, such as `.sheet`, `.fullScreenCover` and `.alert`) wrapped around the root view instead of mounted on a sibling. `.popover` and `.confirmationDialog` stay on the control that triggers them, or they point at the middle of the window at regular width.
- A diff that raises a launch guard's budget or drops types from what it measures.

Fixes that work: extract subtrees into nominal `View` structs, or collapse a run of modifiers into one non-generic `ViewModifier`; store heavy inline content behind a boundary view that holds the builder closure instead of the built value, so the parent stores a closure; mount observers on a zero-size sibling. A boundary does not shrink what it holds (`ClosureBoundary<C>.Body` is `C`), so content that is itself 8 KB or more still has to be split into smaller nominal views, and a `some View` property or helper is not a boundary at all. The boundary's body re-runs whenever its parent's does, since SwiftUI cannot compare closures, so use it only where the size budget needs it.

```swift
struct ClosureBoundary<Content: View>: View {
    private let content: () -> Content
    init(@ViewBuilder _ content: @escaping () -> Content) { self.content = content }
    var body: some View { content() }
}
// .overlay { ClosureBoundary { HeavyOverlayView(model: model) } }   // stores a closure, not the subtree's value

content.background {
    Color.clear.frame(width: 0, height: 0)
        .allowsHitTesting(false).accessibilityHidden(true)
        .modifier(RootObservers(settings: settings))   // observers as a sibling, not a wrapper
}
```

What does not work: `ViewModifier.concat` or re-ordering (same node count); fixing a different consumer than the one that overflowed (shrinking a `Body` does nothing for observer depth); raising a guard's budget to get green.

The guard is a test that measures the runtime facts from the scene root: `MemoryLayout<V.Body>.size` under 8,192 for every launch-path body, generic nesting from `_typeName(V.Body.self, qualified: true)`, and native frames added above a mounted child. It needs a non-vacuity check (a minimum number of types measured) and a positive control (a deliberately oversize type it must flag), because a walker that silently stops matching looks like a healthy tree. Its reach includes closure-produced values (`ForEach` rows, `GeometryReader` bodies, `UIHostingConfiguration` cell roots) and overlay children, not only named bodies. Sizes are the linked SwiftUI's runtime layout and move between OS releases, so keep margin below 8,192 B rather than passing by a few bytes. A lexical modifier count is only a proxy and goes green on builds that crash.

Why ordinary runs miss it: Debug builds emit the nesting metadata statically (consumer 2), the simulator gives the main thread 8 MB of stack where a phone has about 1 MB, and `xcodebuild archive` only compiles. What shows it is an optimized build launched with its main-thread stack cut to device size (`LC_MAIN.stacksize`). The size at which a bad build dies depends on the runtime. One tree that crashed on phones died on the iOS 26.0 simulator at the full 1,008 KB; on iOS 27 it survived 768 KB and died at 640 KB. So calibrate the check on the runtime it uses, against a tree that is known to crash.

The reviewer's Launch path section says when a change is worth reporting.
