// LoopFollow
// OliviaVersionTests.swift

@testable import LoopFollow
import Testing

struct OliviaVersionTests {
    @Test("each Olivia version is a plain major.minor number with notes", arguments: OliviaVersion.releases.map(\.version))
    func release(version: String) throws {
        let release = try #require(OliviaVersion.releases.first { $0.version == version })
        #expect(version.wholeMatch(of: /\d+\.\d+/) != nil)
        #expect(!release.features.isEmpty)
    }

    @Test("versions are unique and listed newest first, so the current one is the newest")
    func order() {
        let numbers = OliviaVersion.releases.map { $0.version.split(separator: ".").compactMap { Int($0) } }
        for (newer, older) in zip(numbers, numbers.dropFirst()) {
            #expect(older.lexicographicallyPrecedes(newer))
        }
        #expect(OliviaVersion.current == OliviaVersion.releases.first?.version)
    }
}
