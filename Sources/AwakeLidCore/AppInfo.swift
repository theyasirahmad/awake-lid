import Foundation

/// Static facts about the app. Keep `version` in sync with Resources/Info.plist
/// (CI checks this with scripts/check-version.sh).
public enum AppInfo {
    public static let name = "AwakeLid"
    public static let version = "1.0.0"
    public static let bundleIdentifier = "io.github.awakelid.AwakeLid"
    public static let urlScheme = "awakelid"
    /// Set to your repository before publishing (see docs/RELEASING.md).
    public static let repositoryURL = "https://github.com/YOUR_GITHUB_USERNAME/AwakeLid"
    public static var issuesURL: String { repositoryURL + "/issues" }
    public static var licenseURL: String { repositoryURL + "/blob/main/LICENSE" }
}
