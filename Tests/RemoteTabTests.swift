// LoopFollow
// RemoteTabTests.swift

@testable import LoopFollow
import Testing

struct RemoteTabTests {
    @Test("Remote takes Nightscout's tab, wherever that is", arguments: TabPosition.customizablePositions)
    func swap(position: TabPosition) {
        let result = Storage.remoteTabSwap(nightscout: position, remote: .menu)
        #expect(result?.remote == position)
        #expect(result?.nightscout == .menu)
    }

    @Test("a layout that already has Remote as a tab, or Nightscout in the menu, is kept")
    func keepsCustomLayouts() {
        #expect(Storage.remoteTabSwap(nightscout: .position4, remote: .position2) == nil)
        #expect(Storage.remoteTabSwap(nightscout: .menu, remote: .menu) == nil)
        #expect(Storage.remoteTabSwap(nightscout: .more, remote: .menu) == nil)
    }
}
