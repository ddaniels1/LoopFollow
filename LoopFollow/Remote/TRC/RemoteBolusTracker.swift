// LoopFollow
// RemoteBolusTracker.swift

import Foundation
import UserNotifications

/// What is known about the last bolus sent to Trio. Anything short of a clear answer reads as unconfirmed, never as failed.
struct RemoteBolusStatus: Codable, Equatable {
    enum Phase: String, Codable {
        case sending
        /// Apple accepted the push; Trio has not replied.
        case sent
        /// The connection broke during the send, so the push may or may not have gone out.
        case sendUnclear
        /// Trio passed its checks and is handing the bolus to the pump.
        case starting
        case started
        case notSent
        /// Trio rejected the command before involving the pump.
        case refused
        case failed
        case uncertain
    }

    /// How long to wait for the final reply before calling the bolus unconfirmed.
    static let confirmationTimeout: TimeInterval = 60
    /// How long after the send Trio still accepts a command (`TrioRemoteControl.timeWindow`).
    static let trioAcceptanceWindow: TimeInterval = 12 * 60
    /// Replies later than this are not matched to the bolus.
    static let replyWindow: TimeInterval = 15 * 60
    static let displayDuration: TimeInterval = 30 * 60
    /// Clock difference allowed between the phones. A reply dated earlier belongs to an older bolus.
    static let clockTolerance: TimeInterval = 5

    let commandID: String
    let units: Double
    let sentAt: Date
    /// False when LoopFollow has no APNs credentials for Trio to reply to.
    let expectsReply: Bool
    /// An earlier bolus still had replies outstanding. Bolus replies carry no command id, so they could be for either.
    var overlapsEarlier = false
    /// Trio's timestamp of the last reply used for an earlier bolus.
    var ignoreRepliesThrough: TimeInterval?
    /// The newest bolus in Nightscout at the send.
    var newestKnownBolus: TimeInterval?
    var phase: Phase = .sending
    var message: String?
    var lastReplyAt: TimeInterval?

    var isSettled: Bool {
        switch phase {
        case .sending, .sent, .sendUnclear, .starting: return false
        case .started, .notSent, .refused, .failed, .uncertain: return true
        }
    }

    var mayHaveBeenDelivered: Bool {
        phase != .notSent && phase != .refused
    }

    func repliesOutstanding(at now: Date) -> Bool {
        now.timeIntervalSince(sentAt) < Self.replyWindow && (!isSettled || (overlapsEarlier && phase == .uncertain))
    }

    func isOverdue(at now: Date) -> Bool {
        !isSettled && now.timeIntervalSince(sentAt) >= Self.confirmationTimeout
    }

    // MARK: - Send result

    mutating func finishSend(success: Bool, error: String?) {
        // Trio's reply can arrive before the send returns.
        guard phase == .sending else { return }
        if success {
            phase = .sent
        } else if APNSDelivery.mayHaveBeenSent(despite: error) {
            phase = .sendUnclear
        } else {
            phase = .notSent
            message = error
        }
    }

    // MARK: - Replies

    /// Trio's reply texts, which are not localized.
    static func outcome(status: String, body: String) -> Phase {
        if status == "success" {
            return body == "Bolus started" ? .started : .starting
        }
        if body.localizedCaseInsensitiveContains("may have been delivered") { return .uncertain }
        return body.hasPrefix("Command rejected") ? .refused : .failed
    }

    /// Returns true when the reply belongs to this bolus.
    @discardableResult
    mutating func apply(userInfo: [AnyHashable: Any], now: Date) -> Bool {
        guard userInfo["command_type"] as? String == TRCCommandType.bolus.rawValue,
              let status = userInfo["command_status"] as? String,
              let repliedAt = userInfo["timestamp"] as? TimeInterval,
              now.timeIntervalSince(sentAt) < Self.replyWindow
        else { return false }

        let replyCommandID = userInfo["command_id"] as? String
        if let replyCommandID {
            guard replyCommandID == commandID else { return false }
        } else {
            guard repliedAt >= sentAt.timeIntervalSince1970 - Self.clockTolerance else { return false }
            if let ignoreRepliesThrough, repliedAt <= ignoreRepliesThrough { return false }
        }
        lastReplyAt = max(lastReplyAt ?? repliedAt, repliedAt)

        let alert = (userInfo["aps"] as? [String: Any])?["alert"] as? [String: Any]
        let body = alert?["body"] as? String ?? ""

        if overlapsEarlier, replyCommandID == nil {
            phase = .uncertain
            message = "Trio replied \"\(body)\", but an earlier bolus was also unconfirmed, so the reply could be for either one."
            return true
        }

        let outcome = Self.outcome(status: status, body: body)
        switch phase {
        case .sending, .sent, .sendUnclear, .starting:
            phase = outcome
            message = body.isEmpty ? nil : body
        case .started, .failed:
            // The same reply can be delivered twice, and "starting" can arrive after the final reply.
            if outcome != phase, outcome != .starting { markConflicting() }
        case .notSent, .refused:
            if outcome != phase { markConflicting() }
        case .uncertain:
            break
        }
        return true
    }

    private mutating func markConflicting() {
        phase = .uncertain
        message = "Trio sent replies that contradict each other."
    }

    // MARK: - Nightscout

    /// True when a manual bolus of this size, new since the send, is among `boluses`.
    func appears(in boluses: [(date: TimeInterval, units: Double)]) -> Bool {
        let earliest = max(sentAt.timeIntervalSince1970 - Self.clockTolerance, newestKnownBolus ?? 0)
        return boluses.contains { $0.date > earliest && abs($0.units - units) < 0.026 }
    }

    // MARK: - Display

    enum Tone { case waiting, good, warning, bad }

    struct Summary: Equatable {
        let title: String
        let detail: String?
        let tone: Tone
    }

    private static let checkHistory = "Check the history before sending another bolus."

    func summary(at now: Date) -> Summary {
        if isOverdue(at: now) { return overdueSummary(at: now) }
        switch phase {
        case .sending:
            return Summary(title: "Sending…", detail: nil, tone: .waiting)
        case .sent:
            guard expectsReply else { return Summary(title: "Sent, but not confirmed", detail: Self.noReplyDetail, tone: .warning) }
            return Summary(title: "Sent. Waiting for Trio…", detail: nil, tone: .waiting)
        case .sendUnclear:
            return Summary(title: "Not confirmed", detail: "The connection dropped while sending, so the bolus may still have gone through. " + Self.checkHistory, tone: .warning)
        case .starting:
            return Summary(title: "Trio is starting the bolus…", detail: nil, tone: .waiting)
        case .started:
            return Summary(title: "Bolus started", detail: "This does not confirm that the full dose was delivered.", tone: .good)
        case .notSent:
            return Summary(title: "Not sent", detail: message, tone: .bad)
        case .refused:
            return Summary(title: "Refused by Trio", detail: message, tone: .bad)
        case .failed:
            return Summary(title: "Trio reported a problem", detail: Self.joined(message, Self.checkHistory), tone: .bad)
        case .uncertain:
            let mentionsHistory = message?.localizedCaseInsensitiveContains("check the history") == true
            return Summary(title: "May have been delivered", detail: mentionsHistory ? message : Self.joined(message, Self.checkHistory), tone: .warning)
        }
    }

    private static let noReplyDetail = "LoopFollow cannot receive Trio's reply until its APNS credentials are set in App Settings → APN. " + checkHistory

    private func overdueSummary(at now: Date) -> Summary {
        guard expectsReply else { return Summary(title: "Sent, but not confirmed", detail: Self.noReplyDetail, tone: .warning) }
        var parts = [phase == .starting ? "Trio began the bolus but has not confirmed that it started." : "No reply from Trio."]
        let deadline = sentAt.addingTimeInterval(Self.trioAcceptanceWindow)
        if phase != .starting, now < deadline {
            parts.append("It could still be given until about \(deadline.formatted(date: .omitted, time: .shortened)).")
        }
        parts.append(Self.checkHistory)
        return Summary(title: "Not confirmed", detail: parts.joined(separator: " "), tone: .warning)
    }

    private static func joined(_ message: String?, _ advice: String) -> String {
        guard let message, !message.isEmpty else { return advice }
        return message.hasSuffix(".") ? "\(message) \(advice)" : "\(message). \(advice)"
    }
}

/// Follows the last bolus sent to Trio through Trio's replies. State is stored, so it survives an app restart.
/// Changes happen on the main queue.
final class RemoteBolusTracker {
    static let shared = RemoteBolusTracker(storage: Storage.shared.remoteBolusStatus)

    let storage: StorageValue<RemoteBolusStatus?>
    private let boluses: () -> [(date: TimeInterval, units: Double)]

    init(
        storage: StorageValue<RemoteBolusStatus?>,
        boluses: @escaping () -> [(date: TimeInterval, units: Double)] = {
            (MainViewController.shared?.bolusData ?? []).map { (date: $0.date, units: $0.value) }
        }
    ) {
        self.storage = storage
        self.boluses = boluses
    }

    func begin(commandID: String, units: Double, expectsReply: Bool, now: Date = Date()) {
        onMain {
            let earlier = self.storage.value
            self.storage.value = RemoteBolusStatus(
                commandID: commandID,
                units: units,
                sentAt: now,
                expectsReply: expectsReply,
                overlapsEarlier: earlier?.repliesOutstanding(at: now) ?? false,
                ignoreRepliesThrough: [earlier?.lastReplyAt, earlier?.ignoreRepliesThrough].compactMap { $0 }.max(),
                newestKnownBolus: self.boluses().map(\.date).max()
            )
        }
    }

    func finishSend(commandID: String, success: Bool, error: String?) {
        onMain {
            guard var status = self.storage.value, status.commandID == commandID else { return }
            status.finishSend(success: success, error: error)
            self.storage.value = status
        }
    }

    func handleNotification(userInfo: [AnyHashable: Any], now: Date = Date()) {
        onMain {
            guard var status = self.storage.value, status.apply(userInfo: userInfo, now: now) else { return }
            self.storage.value = status
            LogManager.shared.log(category: .apns, message: "Remote bolus reply: phase=\(status.phase.rawValue)")
        }
    }

    /// iOS does not hand the app a reply that arrives while it is in the background, so those are read from Notification Center.
    func collectDeliveredReplies() {
        guard storage.value?.repliesOutstanding(at: Date()) == true else { return }
        UNUserNotificationCenter.current().getDeliveredNotifications { notifications in
            for notification in notifications.sorted(by: { $0.date < $1.date }) {
                self.handleNotification(userInfo: notification.request.content.userInfo)
            }
        }
    }

    func appearsInNightscout(_ status: RemoteBolusStatus) -> Bool {
        status.appears(in: boluses())
    }

    private func onMain(_ work: @escaping () -> Void) {
        if Thread.isMainThread { work() } else { DispatchQueue.main.async(execute: work) }
    }
}
