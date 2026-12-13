#if os(macOS)
// Entry point. The SwiftUI app is launched explicitly (instead of `@main`) so the
// package still builds on Linux, where only AwakeLidCore and its tests matter.
AwakeLidApp.main()
#else
print("AwakeLid is a macOS app. On other platforms only the AwakeLidCore library and its tests build.")
#endif
