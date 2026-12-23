// LoopFollow
// OliviaVersionNotesView.swift

import SwiftUI

/// Lists what each Olivia version added, newest first.
struct OliviaVersionNotesView: View {
    var body: some View {
        List(OliviaVersion.releases) { release in
            Section {
                ForEach(release.features) { feature in
                    Label {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(feature.title)
                                .font(.headline)
                            Text(feature.detail)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    } icon: {
                        Image(systemName: feature.icon)
                    }
                    .padding(.vertical, 2)
                    .accessibilityElement(children: .combine)
                }
            } header: {
                Text("Olivia \(release.version)")
            } footer: {
                Text("\(release.date), built on LoopFollow \(release.loopFollowVersion)")
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("Olivia Version Notes")
        .navigationBarTitleDisplayMode(.inline)
    }
}
