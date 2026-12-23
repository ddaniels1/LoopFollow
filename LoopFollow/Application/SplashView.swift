// LoopFollow
// SplashView.swift

import SwiftUI

/// Covers the app for a moment the first time it comes on screen after a launch. The app loads and runs its alarms
/// underneath, and a tap dismisses it early.
struct SplashOverlay: View {
    private static let duration: Duration = .milliseconds(3300)

    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isShowing = true

    var body: some View {
        ZStack {
            if isShowing {
                SplashView()
                    .transition(.opacity)
                    .onTapGesture { dismiss() }
            }
        }
        // A launch in the background does not use up the time on screen.
        .task(id: scenePhase) {
            guard scenePhase == .active, isShowing else { return }
            try? await Task.sleep(for: Self.duration)
            guard !Task.isCancelled else { return }
            dismiss()
        }
    }

    private func dismiss() {
        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.35)) { isShowing = false }
    }
}

struct SplashView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var pounce = 0

    /// Where the tiger is during its leap, relative to where it lands.
    private struct Leap {
        var x: CGFloat = -330
        var y: CGFloat = 170
        var angle = -25.0
        var stretchX: CGFloat = 1
        var stretchY: CGFloat = 1
    }

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(red: 1.0, green: 0.72, blue: 0.2), Color(red: 0.96, green: 0.42, blue: 0.08)],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            VStack(spacing: 20) {
                if reduceMotion {
                    tiger
                } else {
                    pouncingTiger
                }
                Text("Baby Tiger\nComing")
                    .font(.custom("MarkerFelt-Wide", size: 60, relativeTo: .largeTitle))
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.5)
                    .foregroundColor(.white)
                    .shadow(color: .black.opacity(0.35), radius: 0, x: 3, y: 4)
                Text("🐾 🐾 🐾")
                    .font(.largeTitle)
            }
            .padding()
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Baby Tiger Coming")
        .accessibilityAddTraits(.isButton)
        .onAppear { pounce += 1 }
    }

    private var tiger: some View {
        Text("🐯").font(.system(size: 130))
    }

    /// Peeks in from the edge, ducks back out, waits, then leaps in an arc, squashes on landing and settles with a hop.
    private var pouncingTiger: some View {
        // The leap starts once the peek, the retreat and the pause are over.
        let leapStart = 1.5
        return tiger.keyframeAnimator(initialValue: Leap(), trigger: pounce) { view, leap in
            view
                .scaleEffect(x: leap.stretchX, y: leap.stretchY, anchor: .bottom)
                .rotationEffect(.degrees(leap.angle))
                .offset(x: leap.x, y: leap.y)
        } keyframes: { _ in
            KeyframeTrack(\.x) {
                CubicKeyframe(-185, duration: 0.35)
                LinearKeyframe(-185, duration: 0.4)
                CubicKeyframe(-330, duration: 0.25)
                LinearKeyframe(-330, duration: 0.5)
                CubicKeyframe(0, duration: 0.45)
            }
            KeyframeTrack(\.y) {
                LinearKeyframe(170, duration: leapStart)
                CubicKeyframe(-150, duration: 0.25)
                CubicKeyframe(0, duration: 0.2)
                CubicKeyframe(-24, duration: 0.15)
                CubicKeyframe(0, duration: 0.15)
            }
            KeyframeTrack(\.angle) {
                CubicKeyframe(18, duration: 0.35)
                LinearKeyframe(18, duration: 0.4)
                CubicKeyframe(-10, duration: 0.25)
                LinearKeyframe(-22, duration: 0.5)
                CubicKeyframe(14, duration: 0.3)
                CubicKeyframe(0, duration: 0.15)
            }
            KeyframeTrack(\.stretchX) {
                LinearKeyframe(1, duration: leapStart)
                CubicKeyframe(0.9, duration: 0.2)
                LinearKeyframe(1, duration: 0.25)
                CubicKeyframe(1.25, duration: 0.08)
                SpringKeyframe(1, duration: 0.4)
            }
            KeyframeTrack(\.stretchY) {
                LinearKeyframe(1, duration: leapStart)
                CubicKeyframe(1.15, duration: 0.2)
                LinearKeyframe(1, duration: 0.25)
                CubicKeyframe(0.7, duration: 0.08)
                SpringKeyframe(1, duration: 0.4)
            }
        }
    }
}
