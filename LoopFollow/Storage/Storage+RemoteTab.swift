// LoopFollow
// Storage+RemoteTab.swift

import Foundation

extension Storage {
    /// Gives Remote the tab Nightscout has and moves Nightscout into the Menu, once. Later changes in the tab
    /// settings are kept. Has its own flag instead of a `migrationStep`, whose numbers belong to upstream LoopFollow.
    func moveRemoteToTabBarOnce() {
        guard !remoteTabMoved.value else { return }
        if let swapped = Self.remoteTabSwap(nightscout: nightscoutPosition.value, remote: remotePosition.value) {
            nightscoutPosition.value = swapped.nightscout
            remotePosition.value = swapped.remote
        }
        remoteTabMoved.value = true
    }

    /// The new positions, or nil when Remote already is a tab or Nightscout has none to give.
    static func remoteTabSwap(nightscout: TabPosition, remote: TabPosition) -> (nightscout: TabPosition, remote: TabPosition)? {
        guard remote.normalized == .menu, nightscout.normalized != .menu else { return nil }
        return (nightscout: .menu, remote: nightscout)
    }
}
