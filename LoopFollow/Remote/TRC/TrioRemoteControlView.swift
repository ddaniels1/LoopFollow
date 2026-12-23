// LoopFollow
// TrioRemoteControlView.swift

import SwiftUI

/// One Trio command screen at a time, with buttons for the others below it.
struct TrioRemoteControlView: View {
    @ObservedObject var viewModel: TrioRemoteControlViewModel
    @ObservedObject private var activeOverrideNote = Observable.shared.override
    @ObservedObject private var activeTempTarget = Observable.shared.tempTarget
    @ObservedObject private var remoteCommands = Storage.shared.remoteCommands
    @State private var keyboardIsVisible = false

    var body: some View {
        currentScreen
            .id(viewModel.opening)
            .environmentObject(viewModel)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if !keyboardIsVisible {
                    switcher
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) { _ in
                keyboardIsVisible = true
            }
            .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in
                keyboardIsVisible = false
            }
            .navigationBarTitleDisplayMode(.inline)
    }

    @ViewBuilder
    private var currentScreen: some View {
        switch viewModel.screen {
        case .bolus: BolusView()
        case .meal: MealView()
        case .tempTarget: TempTargetView()
        case .overrides: OverrideView()
        }
    }

    private var switcher: some View {
        HStack(spacing: 10) {
            ForEach(viewModel.screen.others) { screen in
                Button {
                    viewModel.open(screen)
                } label: {
                    RemoteScreenButtonLabel(title: screen.title, icon: screen.icon, isActive: isActive(screen))
                }
            }
            if ProfileRemote.trio.supportsAny(in: remoteCommands.value) {
                NavigationLink(destination: TherapyProfilesView(remote: .trio)) {
                    RemoteScreenButtonLabel(title: "Profiles", icon: "arrow.triangle.2.circlepath", isActive: false)
                }
            }
        }
        .buttonStyle(.plain)
        .disabled(viewModel.isSending)
        .opacity(viewModel.isSending ? 0.5 : 1)
        .padding(.horizontal)
        .padding(.vertical, 10)
        .background(.bar)
        .overlay(alignment: .top) { Divider() }
    }

    private func isActive(_ screen: TrioRemoteScreen) -> Bool {
        switch screen {
        case .bolus, .meal: return false
        case .tempTarget: return activeTempTarget.value != nil
        case .overrides: return activeOverrideNote.value != nil
        }
    }
}

private struct RemoteScreenButtonLabel: View {
    let title: String
    let icon: String
    /// Outlined in green while the corresponding override or temp target is active.
    let isActive: Bool

    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .font(.title2)
                .frame(height: 26)
            Text(title)
                .font(.footnote.weight(.medium))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, minHeight: 64)
        .foregroundColor(.accentColor)
        .background(Color.accentColor.opacity(0.15))
        .cornerRadius(10)
        .overlay {
            if isActive {
                RoundedRectangle(cornerRadius: 10)
                    .stroke(Color.green, lineWidth: 2.5)
            }
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityValue(isActive ? "Active" : "")
    }
}

struct CommandButtonView<Destination: View>: View {
    let command: String
    let iconName: String
    let destination: Destination
    /// Lights the button up with a glow while the corresponding override /
    /// temp target is active.
    var isActive: Bool = false

    var body: some View {
        NavigationLink(destination: destination) {
            VStack {
                Image(systemName: iconName)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 50, height: 50)
                Text(command)
            }
            .frame(maxWidth: .infinity, minHeight: 100)
            .padding()
            .background(Color.blue)
            .foregroundColor(.white)
            .cornerRadius(8)
            .overlay {
                if isActive {
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(Color.green, lineWidth: 2.5)
                }
            }
            .shadow(color: isActive ? Color.green.opacity(0.7) : .clear, radius: isActive ? 9 : 0)
        }
        .buttonStyle(PlainButtonStyle())
    }
}
