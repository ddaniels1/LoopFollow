// LoopFollow
// RemoteContentView.swift

import SwiftUI

struct RemoteContentView: View {
    @ObservedObject private var device = Storage.shared.device
    @ObservedObject private var remoteType = Storage.shared.remoteType
    @StateObject private var trioScreens = TrioRemoteControlViewModel()
    private let embedsInNavigationStack: Bool

    init(embedsInNavigationStack: Bool = true) {
        self.embedsInNavigationStack = embedsInNavigationStack
    }

    var body: some View {
        container
            .onAppear { trioScreens.remoteAppeared() }
            .onDisappear { trioScreens.remoteDisappeared() }
    }

    @ViewBuilder
    private var container: some View {
        if embedsInNavigationStack {
            NavigationStack {
                content
            }
        } else {
            content
        }
    }

    @ViewBuilder
    private var content: some View {
        switch remoteType.value {
        case .trc:
            if device.value == "Trio" {
                TrioRemoteControlView(viewModel: trioScreens)
            } else {
                Text("Trio Remote Control is only supported for 'Trio'")
            }

        case .loopAPNS:
            LoopAPNSRemoteView()

        case .none:
            Text("Please select a Remote Type in Settings.")
        }
    }
}
