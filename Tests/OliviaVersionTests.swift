// LoopFollow
// OliviaVersionTests.swift

@testable import LoopFollow
import Testing

struct OliviaVersionTests {
    @Test("the Olivia version is a plain major.minor number")
    func format() {
        #expect(OliviaVersion.current.wholeMatch(of: /\d+\.\d+/) != nil)
    }
}
