// LoopFollow
// OliviaVersion.swift

/// The version of this fork's own changes, shown in the Menu beside the official
/// LoopFollow version. That one stays as upstream sets it, because the app compares
/// it with the latest release to announce updates.
///
/// To release new changes of ours, add an entry at the top of `releases`. The current
/// version and the version notes in the Menu both come from it.
enum OliviaVersion {
    struct Release: Identifiable {
        let version: String
        let date: String
        /// The official LoopFollow version this one is built on.
        let loopFollowVersion: String
        let features: [Feature]

        var id: String { version }
    }

    struct Feature: Identifiable {
        let title: String
        let detail: String
        let icon: String

        var id: String { title }
    }

    static var current: String { releases[0].version }

    /// Newest first.
    static let releases: [Release] = [
        Release(
            version: "1.1",
            date: "December 22, 2026",
            loopFollowVersion: "9.0.0",
            features: [
                Feature(
                    title: "Remote opens on Bolus",
                    detail: "Remote goes straight to the bolus screen. Buttons at the bottom switch between Bolus, Meal, Temp Target and Overrides. Each screen starts empty when you open it.",
                    icon: "syringe"
                ),
            ]
        ),
        Release(
            version: "1.0",
            date: "December 22, 2026",
            loopFollowVersion: "9.0.0",
            features: [
                Feature(
                    title: "Live bolus status",
                    detail: "After you send a bolus to Trio, the bolus screen shows whether it is waiting, started, refused or not confirmed. If it isn't confirmed, check the history before sending another. Boluses sent with a meal don't show a status yet.",
                    icon: "syringe"
                ),
                Feature(
                    title: "Remote on the tab bar",
                    detail: "Remote is now at the bottom of the screen. Nightscout has moved to the Menu.",
                    icon: "antenna.radiowaves.left.and.right"
                ),
                Feature(
                    title: "Baby Tiger splash screen",
                    detail: "A tiger peeks in and pounces when the app opens. Tap to skip it.",
                    icon: "pawprint"
                ),
                Feature(
                    title: "New name and look",
                    detail: "The app is now called Olivia Remote Bolus, with an O on its icon and its own welcome screen.",
                    icon: "paintbrush"
                ),
                Feature(
                    title: "Olivia version and notes",
                    detail: "The Menu shows which Olivia version you have and what each one added.",
                    icon: "list.bullet.rectangle"
                ),
            ]
        ),
    ]
}
