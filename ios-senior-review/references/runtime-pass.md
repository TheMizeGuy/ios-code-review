# Builds and simulator

For a reviewer whose brief says this machine may build or run a simulator. The project's own rules decide where and how: a load guard, a remote test machine, a named device.

Run one build and one simulator at a time, with logs, derived data and pictures in a scratch folder (`S=<absolute path>`). Keep the Simulator app closed: `xcrun simctl` works without its window, while `open -a Simulator` and XcodeBuildMCP's `build_run_sim` bring it to the front of someone's screen.

- Tests that cover the change: `xcodebuild test -scheme <scheme> -destination 'platform=iOS Simulator,name=<device>' -derivedDataPath "$S/dd" -only-testing:<target>/<suite>`. When a suite calls `performAccessibilityAudit`, read its handler too, because one that returns true for every issue proves nothing.
- A screen: build with the same options, then `xcrun simctl boot`, `install`, `launch <device> <bundle id> <arguments>` and `io <device> screenshot "$S/name.png"`, and open the picture. `xcrun simctl ui <device> content_size accessibility-extra-extra-extra-large` changes the text size, `appearance dark` and `increase_contrast enabled` the look.
- Analysis that compiles the project, when the brief asks for it: `xcodebuild analyze`, `periphery scan`, or `swiftlint analyze --compiler-log-path <log of a full build>`.

Give a long command a timeout it fits in. One that the harness moves to the background is still running: wait for its notice and do not start a second. Shut down every simulator you booted.

A failure you reproduced is the strongest evidence there is, so write down the steps. A clean run on a simulator does not clear a launch-path risk (`dimensions/07-swiftui-uikit.md`), keyboard docking or anything else that only a device shows.
