// LoopFollow
// TrioRemoteScreensTests.swift

@testable import LoopFollow
import Testing

struct TrioRemoteScreensTests {
    @Test("each screen offers the other three", arguments: TrioRemoteScreen.allCases)
    func others(screen: TrioRemoteScreen) {
        #expect(screen.others.count == 3)
        #expect(!screen.others.contains(screen))
    }

    @Test("Remote opens on Bolus, and again after leaving it")
    func opensOnBolus() {
        let screens = TrioRemoteControlViewModel()
        #expect(screens.screen == .bolus)
        screens.remoteAppeared()
        screens.open(.meal)
        #expect(screens.screen == .meal)
        screens.remoteDisappeared()
        screens.remoteAppeared()
        #expect(screens.screen == .bolus)
    }

    @Test("returning to the bolus screen builds it anew, so a typed amount is gone")
    func startsEmpty() {
        let screens = TrioRemoteControlViewModel()
        let first = screens.opening
        screens.remoteDisappeared()
        screens.remoteAppeared()
        #expect(screens.opening != first)
    }

    @Test("a screen that is sending stays until its result is in")
    func keepsSendingScreen() {
        let screens = TrioRemoteControlViewModel()
        screens.open(.meal)
        let opening = screens.opening
        screens.isSending = true
        screens.open(.overrides)
        screens.remoteDisappeared()
        screens.isSending = false
        screens.remoteAppeared()
        #expect(screens.screen == .meal)
        #expect(screens.opening == opening)
        screens.finish()
        #expect(screens.screen == .bolus)
        #expect(screens.opening != opening)
    }
}
