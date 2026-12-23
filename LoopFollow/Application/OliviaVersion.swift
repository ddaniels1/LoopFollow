// LoopFollow
// OliviaVersion.swift

/// The version of this fork's own changes, shown in the Menu beside the official
/// LoopFollow version. That one stays as upstream sets it, because the app compares
/// it with the latest release to announce updates.
///
/// Raise `current` whenever a build with new changes of ours goes out, and add a line here:
/// - 1.0: live Trio bolus status, Remote on the tab bar, Baby Tiger splash screen
enum OliviaVersion {
    static let current = "1.0"
}
