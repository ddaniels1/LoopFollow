// LoopFollow
// RemoteBolusStatusSection.swift

import SwiftUI

/// The state of the last bolus sent to Trio, for the bolus form.
struct RemoteBolusStatusSection: View {
    let status: RemoteBolusStatus
    let now: Date
    let appearsInNightscout: Bool

    var body: some View {
        let summary = status.summary(at: now)
        Section(header: Text("Last Remote Bolus")) {
            HStack(alignment: .top, spacing: 12) {
                icon(summary.tone)
                    .frame(width: 24)
                VStack(alignment: .leading, spacing: 4) {
                    Text(summary.title)
                        .font(.headline)
                    Text("\(InsulinFormatter.shared.string(status.units)) U sent at \(status.sentAt.formatted(date: .omitted, time: .shortened))")
                        .font(.subheadline)
                    if let detail = summary.detail {
                        Text(detail)
                            .font(.callout)
                            .foregroundColor(.secondary)
                    }
                    if appearsInNightscout, status.mayHaveBeenDelivered {
                        Text("A new bolus of this size is in Nightscout.")
                            .font(.callout)
                            .foregroundColor(.secondary)
                    }
                }
            }
            .padding(.vertical, 4)
            .accessibilityElement(children: .combine)
        }
    }

    @ViewBuilder
    private func icon(_ tone: RemoteBolusStatus.Tone) -> some View {
        switch tone {
        case .waiting: ProgressView()
        case .good: Image(systemName: "checkmark.circle.fill").foregroundColor(.green).font(.title3)
        case .warning: Image(systemName: "exclamationmark.triangle.fill").foregroundColor(.orange).font(.title3)
        case .bad: Image(systemName: "xmark.octagon.fill").foregroundColor(.red).font(.title3)
        }
    }
}
