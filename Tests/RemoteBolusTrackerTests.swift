// LoopFollow
// RemoteBolusTrackerTests.swift

import Foundation
@testable import LoopFollow
import Testing

@MainActor
struct RemoteBolusTrackerTests {
    private let t0 = Date(timeIntervalSince1970: 1_800_000_000)

    private func status(phase: RemoteBolusStatus.Phase = .sent, expectsReply: Bool = true) -> RemoteBolusStatus {
        RemoteBolusStatus(commandID: "A", units: 1.5, sentAt: t0, expectsReply: expectsReply, phase: phase)
    }

    private func reply(_ body: String, success: Bool = true, at offset: TimeInterval = 3, type: String = "bolus", id: String? = nil) -> [AnyHashable: Any] {
        var info: [AnyHashable: Any] = [
            "command_type": type,
            "command_status": success ? "success" : "failed",
            "timestamp": t0.timeIntervalSince1970 + offset,
            "aps": ["alert": ["title": "t", "body": body]],
        ]
        if let id { info["command_id"] = id }
        return info
    }

    private func makeTracker(boluses: [(date: TimeInterval, units: Double)] = []) -> RemoteBolusTracker {
        let key = "test.remoteBolusStatus.\(UUID().uuidString)"
        return RemoteBolusTracker(storage: StorageValue(key: key, defaultValue: nil), boluses: { boluses })
    }

    @Test("a normal bolus goes from sent to starting to started")
    func normalFlow() {
        var s = status(phase: .sending)
        s.finishSend(success: true, error: nil)
        #expect(s.phase == .sent)
        s.apply(userInfo: reply("Initiating bolus..."), now: t0 + 3)
        #expect(s.phase == .starting)
        s.apply(userInfo: reply("Bolus started", at: 5), now: t0 + 5)
        #expect(s.phase == .started)
        #expect(s.summary(at: t0 + 600).tone == .good)
    }

    @Test("a reply that beats the send result is kept")
    func replyBeforeSendResult() {
        var s = status(phase: .sending)
        s.apply(userInfo: reply("Bolus started"), now: t0 + 3)
        s.finishSend(success: false, error: "Failed to send push notification: timed out")
        #expect(s.phase == .started)
    }

    @Test("Trio's failure texts map to refused, uncertain and failed", arguments: [
        ("Command rejected: current IOB is not available.", RemoteBolusStatus.Phase.refused),
        ("Bolus may have been delivered. Check the history before sending another bolus.", .uncertain),
        ("Pump is suspended", .failed),
    ])
    func failures(body: String, expected: RemoteBolusStatus.Phase) {
        var s = status()
        s.apply(userInfo: reply(body, success: false), now: t0 + 3)
        #expect(s.phase == expected)
        #expect(s.summary(at: t0 + 4).detail?.contains(body) == true)
    }

    @Test("an unknown success text is not shown as started")
    func unknownSuccess() {
        #expect(RemoteBolusStatus.outcome(status: "success", body: "Something new") == .starting)
    }

    @Test("a lost connection is unconfirmed, a definite refusal by APNs is not sent")
    func sendFailures() {
        var lost = status(phase: .sending)
        lost.finishSend(success: false, error: APNSDelivery.message(for: URLError(.timedOut)))
        #expect(lost.phase == .sendUnclear)
        #expect(lost.mayHaveBeenDelivered)

        var offline = status(phase: .sending)
        offline.finishSend(success: false, error: APNSDelivery.message(for: URLError(.notConnectedToInternet)))
        #expect(offline.phase == .notSent)

        var rejected = status(phase: .sending)
        rejected.finishSend(success: false, error: APNSDelivery.message(forStatus: 410) + " Unregistered")
        #expect(rejected.phase == .notSent)
        #expect(!rejected.mayHaveBeenDelivered)
    }

    @Test("a reply still resolves a bolus whose send was unclear")
    func replyAfterUnclearSend() {
        var s = status(phase: .sendUnclear)
        s.apply(userInfo: reply("Bolus started"), now: t0 + 3)
        #expect(s.phase == .started)
    }

    @Test("without a final reply the bolus is unconfirmed, never failed", arguments: [
        RemoteBolusStatus.Phase.sending, .sent, .sendUnclear, .starting,
    ])
    func overdue(phase: RemoteBolusStatus.Phase) {
        let summary = status(phase: phase).summary(at: t0 + 61)
        #expect(summary.title == "Not confirmed")
        #expect(summary.tone == .warning)
        #expect(summary.detail?.contains("Check the history") == true)
    }

    @Test("the warning that it could still be given ends with Trio's acceptance window")
    func acceptanceWindow() {
        #expect(status().summary(at: t0 + 120).detail?.contains("could still be given") == true)
        #expect(status().summary(at: t0 + 13 * 60).detail?.contains("could still be given") == false)
    }

    @Test("a late reply replaces the unconfirmed state")
    func lateReply() {
        var s = status()
        s.apply(userInfo: reply("Bolus started", at: 300), now: t0 + 300)
        #expect(s.summary(at: t0 + 301).title == "Bolus started")
    }

    @Test("replies for other commands, other ids or an older bolus are ignored")
    func unrelatedReplies() {
        var s = status()
        let before = s
        let used0 = s.apply(userInfo: reply("Command successful", type: "meal"), now: t0 + 3)
        #expect(!used0)
        let used1 = s.apply(userInfo: reply("Bolus started", id: "OTHER"), now: t0 + 3)
        #expect(!used1)
        let used2 = s.apply(userInfo: reply("Bolus started", at: -30), now: t0 + 3)
        #expect(!used2)
        let used3 = s.apply(userInfo: reply("Bolus started", at: 1000), now: t0 + 1000)
        #expect(!used3)
        #expect(s == before)
    }

    @Test("repeated and out-of-order replies do not undo the final one")
    func repeatedReplies() {
        var s = status()
        s.apply(userInfo: reply("Bolus started"), now: t0 + 3)
        s.apply(userInfo: reply("Initiating bolus...", at: 2), now: t0 + 4)
        s.apply(userInfo: reply("Bolus started"), now: t0 + 5)
        #expect(s.phase == .started)
    }

    @Test("contradicting replies are shown as uncertain")
    func contradictingReplies() {
        var s = status()
        s.apply(userInfo: reply("Command rejected: too old", success: false), now: t0 + 3)
        s.apply(userInfo: reply("Bolus started", at: 5), now: t0 + 5)
        #expect(s.phase == .uncertain)
        #expect(s.mayHaveBeenDelivered)
    }

    @Test("with an earlier bolus unconfirmed, a reply is not credited to the newer one")
    func overlap() {
        let tracker = makeTracker()
        tracker.begin(commandID: "A", units: 1, expectsReply: true, now: t0)
        tracker.begin(commandID: "B", units: 2, expectsReply: true, now: t0 + 20)
        tracker.finishSend(commandID: "A", success: true, error: nil)
        #expect(tracker.storage.value?.phase == .sending)
        tracker.handleNotification(userInfo: reply("Bolus started", at: 22), now: t0 + 22)
        #expect(tracker.storage.value?.commandID == "B")
        #expect(tracker.storage.value?.phase == .uncertain)

        tracker.begin(commandID: "C", units: 1, expectsReply: true, now: t0 + 40)
        #expect(tracker.storage.value?.overlapsEarlier == true)
    }

    @Test("a reply already used for the previous bolus is not used again")
    func previousReplyReplayed() {
        let tracker = makeTracker()
        tracker.begin(commandID: "A", units: 1, expectsReply: true, now: t0)
        tracker.handleNotification(userInfo: reply("Bolus started", at: 8), now: t0 + 3)
        tracker.begin(commandID: "B", units: 1, expectsReply: true, now: t0 + 6)
        #expect(tracker.storage.value?.overlapsEarlier == false)
        tracker.handleNotification(userInfo: reply("Bolus started", at: 8), now: t0 + 9)
        #expect(tracker.storage.value?.phase == .sending)
    }

    @Test("without reply credentials the screen does not wait for Trio")
    func noCredentials() {
        #expect(status(expectsReply: false).summary(at: t0 + 1).tone == .warning)
        #expect(status(expectsReply: false).summary(at: t0 + 90).detail?.contains("APNS credentials") == true)
    }

    @Test("only a new bolus of the same size counts as seen in Nightscout")
    func nightscoutMatch() {
        var s = status()
        let sent = t0.timeIntervalSince1970
        #expect(s.appears(in: [(sent + 10, 1.5)]))
        #expect(!s.appears(in: [(sent + 10, 1.0)]))
        #expect(!s.appears(in: [(sent - 60, 1.5)]))
        s.newestKnownBolus = sent + 10
        #expect(!s.appears(in: [(sent + 10, 1.5)]))
    }

    @Test("the status survives storage")
    func persistence() {
        let key = "test.remoteBolusStatus.\(UUID().uuidString)"
        let stored = StorageValue<RemoteBolusStatus?>(key: key, defaultValue: nil)
        stored.value = status(phase: .starting)
        let reloaded = StorageValue<RemoteBolusStatus?>(key: key, defaultValue: nil)
        #expect(reloaded.value == status(phase: .starting))
        stored.remove()
    }
}
