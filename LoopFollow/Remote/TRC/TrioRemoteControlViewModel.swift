// LoopFollow
// TrioRemoteControlViewModel.swift

import Foundation

enum TrioRemoteScreen: String, CaseIterable, Identifiable {
    case bolus
    case meal
    case tempTarget
    case overrides

    var id: String { rawValue }

    var title: String {
        switch self {
        case .bolus: return "Bolus"
        case .meal: return "Meal"
        case .tempTarget: return "Temp Target"
        case .overrides: return "Overrides"
        }
    }

    var icon: String {
        switch self {
        case .bolus: return "syringe"
        case .meal: return "fork.knife"
        case .tempTarget: return "scope"
        case .overrides: return "slider.horizontal.3"
        }
    }

    var others: [TrioRemoteScreen] {
        Self.allCases.filter { $0 != self }
    }
}

/// Which Trio remote screen is showing. Remote opens on Bolus, and every opened screen starts empty: an amount
/// typed earlier never comes back, and the command carries what the phone knew when that screen opened.
class TrioRemoteControlViewModel: ObservableObject {
    @Published private(set) var screen: TrioRemoteScreen = .bolus
    /// Changes each time a screen opens, so that SwiftUI builds it anew.
    @Published private(set) var opening = UUID()
    /// A command is being sent. Its screen stays until the result is in, so that the result is seen.
    @Published var isSending = false

    private var leftWhileIdle = false

    func open(_ newScreen: TrioRemoteScreen) {
        guard !isSending else { return }
        screen = newScreen
        opening = UUID()
    }

    /// The current screen's command was sent and acknowledged.
    func finish() {
        isSending = false
        open(.bolus)
    }

    func remoteDisappeared() {
        leftWhileIdle = !isSending
    }

    func remoteAppeared() {
        guard leftWhileIdle else { return }
        leftWhileIdle = false
        open(.bolus)
    }
}
