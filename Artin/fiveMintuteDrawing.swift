import SwiftUI
import UIKit
import HandDrawnFont

struct FiveMinuteDrawing: View {
    @Environment(\.colorScheme) private var colorScheme
    @State private var secondsRemaining = 5 * 60
    @State private var deadline = Date.now.addingTimeInterval(5 * 60)
    @State private var sessionID = 0
    @State private var isSessionComplete = false
    @State private var isToolboxExpanded = false
    @State private var isDrawingFinalized = false

    private var inkColor: Color { ArtinTheme.ink(colorScheme) }

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                DynamicIslandTest(
                    isDrawingEnabled: !isSessionComplete && !isDrawingFinalized,
                    drawingBackgroundColor: ArtinTheme.page(colorScheme),
                    accentColor: ArtinTheme.leaf(colorScheme),
                    sessionTimerText: formattedTime,
                    onExpandedChanged: { isToolboxExpanded = $0 },
                    onDrawingFinished: {
                        secondsRemaining = max(0, Int(ceil(deadline.timeIntervalSinceNow)))
                        withAnimation(.easeInOut(duration: 0.4)) {
                            isDrawingFinalized = true
                        }
                    },
                    isDrawingFinalized: isDrawingFinalized
                )
                .id(sessionID)

                if !isToolboxExpanded {
                    VStack(spacing: 0) {
                        timerCard
                            .padding(.top, geometry.safeAreaInsets.top - 24)
                            .offset(y: isDrawingFinalized ? -180 : 0)
                            .opacity(isDrawingFinalized ? 0 : 1)
                            .allowsHitTesting(false)
                            .animation(.easeInOut(duration: 0.45), value: isDrawingFinalized)

                        Spacer()

                        if isSessionComplete {
                            Button(action: restartSession) {
                                Label("Draw again", systemImage: "arrow.counterclockwise")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(inkColor)
                                    .padding(.horizontal, 18)
                                    .padding(.vertical, 12)
                                    .background(.white, in: Capsule())
                                    .shadow(color: .black.opacity(0.12), radius: 12, y: 5)
                            }
                            .buttonStyle(.plain)
                            .padding(.bottom, max(geometry.safeAreaInsets.bottom, 16) + 18)
                        }
                    }
                    .padding(.horizontal, 24)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .zIndex(10)

                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .task(id: sessionID) {
            await runCountdown()
        }
    }

    private var timerCard: some View {
        VStack(spacing: 3) {
            Text("FIVE MINUTE DRAWING")
                .font(.caption2.weight(.bold))
                .tracking(1.6)
                .foregroundStyle(inkColor.opacity(0.72))

            HandDrawnText(
                formattedTime,
                style: HandDrawnTextStyle(
                    glyphHeight: 42,
                    color: inkColor,
                    lineWidth: 1.8
                ),
                animation: nil
            )
            .frame(height: 56)
            .accessibilityLabel("Time remaining: \(secondsRemaining / 60) minutes, \(secondsRemaining % 60) seconds")

            Text(isSessionComplete ? "Time is up. Nice work." : "Draw anything you like.")
                .font(.caption)
                .foregroundStyle(inkColor.opacity(0.78))
                .contentTransition(.opacity)

            ProgressView(value: Double(secondsRemaining), total: 5 * 60)
                .tint(Color(red: 0.37, green: 0.56, blue: 0.48))
                .padding(.top, 7)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 13)
        .background(ArtinTheme.surface(colorScheme), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(inkColor.opacity(0.08), lineWidth: 1)
        }
        .shadow(color: inkColor.opacity(0.10), radius: 14, y: 6)
        .frame(maxWidth: 270)
    }

    private var formattedTime: String {
        String(format: "%02d:%02d", secondsRemaining / 60, secondsRemaining % 60)
    }

    private func runCountdown() async {
        while !Task.isCancelled, !isDrawingFinalized, secondsRemaining > 0 {
            do {
                try await Task.sleep(nanoseconds: 1_000_000_000)
            } catch {
                return
            }

            guard !Task.isCancelled else { return }
            secondsRemaining = max(0, Int(ceil(deadline.timeIntervalSinceNow)))
        }

        if !Task.isCancelled, !isDrawingFinalized {
            isSessionComplete = true
        }
    }

    private func restartSession() {
        secondsRemaining = 5 * 60
        deadline = Date.now.addingTimeInterval(5 * 60)
        isSessionComplete = false
        isToolboxExpanded = false
        sessionID += 1
    }
}

#Preview {
    FiveMinuteDrawing()
}
