import SwiftUI
import PencilKit
import HandDrawnFont

struct FiveMinuteDrawing: View {
    @State private var drawing = PKDrawing()
    @State private var secondsRemaining = 5 * 60
    @State private var deadline = Date.now.addingTimeInterval(5 * 60)
    @State private var timerID = 0
    @State private var isSessionComplete = false

    private let inkColor = Color(red: 0.25, green: 0.42, blue: 0.37)
    private let pageColor = Color(red: 0.97, green: 0.96, blue: 0.94)

    var body: some View {
        ZStack {
            pageColor
                .ignoresSafeArea()

            VStack(spacing: 16) {
                VStack(spacing: 5) {
                    Text("FIVE MINUTE DRAWING")
                        .font(.caption.weight(.bold))
                        .tracking(1.8)
                        .foregroundStyle(inkColor.opacity(0.75))

                    HandDrawnText(
                        formattedTime,
                        style: HandDrawnTextStyle(
                            glyphHeight: 52,
                            color: inkColor,
                            lineWidth: 2.2
                        ),
                        animation: nil
                    )
                    .frame(height: 68)
                    .accessibilityLabel("Time remaining: \(secondsRemaining / 60) minutes, \(secondsRemaining % 60) seconds")

                    Text(isSessionComplete ? "Time is up. Nice work." : "Draw anything you like.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .contentTransition(.opacity)
                }
                .padding(.top, 16)

                ProgressView(value: Double(secondsRemaining), total: 5 * 60)
                    .tint(inkColor)
                    .scaleEffect(y: 1.4)
                    .padding(.horizontal, 4)
                    .accessibilityLabel("Session time remaining")

                FiveMinutePencilCanvas(
                    drawing: $drawing,
                    isDrawingEnabled: !isSessionComplete
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(.white)
                .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .stroke(inkColor.opacity(0.12), lineWidth: 1)
                }
                .shadow(color: .black.opacity(0.06), radius: 14, y: 6)

                HStack {
                    Label("Finger or Apple Pencil", systemImage: "pencil.tip.crop.circle")
                        .font(.footnote)
                        .foregroundStyle(.secondary)

                    Spacer()

                    if isSessionComplete {
                        Button(action: restartSession) {
                            Label("Draw again", systemImage: "arrow.counterclockwise")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 15)
                                .padding(.vertical, 10)
                                .background(inkColor, in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
                .frame(minHeight: 42)
                .padding(.bottom, 8)
            }
            .padding(.horizontal, 20)
        }
        .task(id: timerID) {
            await runCountdown()
        }
    }

    private var formattedTime: String {
        String(format: "%02d:%02d", secondsRemaining / 60, secondsRemaining % 60)
    }

    private func runCountdown() async {
        while !Task.isCancelled, secondsRemaining > 0 {
            do {
                try await Task.sleep(nanoseconds: 1_000_000_000)
            } catch {
                return
            }

            guard !Task.isCancelled else { return }
            secondsRemaining = max(0, Int(ceil(deadline.timeIntervalSinceNow)))
        }

        if !Task.isCancelled {
            isSessionComplete = true
        }
    }

    private func restartSession() {
        drawing = PKDrawing()
        secondsRemaining = 5 * 60
        deadline = Date.now.addingTimeInterval(5 * 60)
        isSessionComplete = false
        timerID += 1
    }
}

private struct FiveMinutePencilCanvas: UIViewRepresentable {
    @Binding var drawing: PKDrawing
    let isDrawingEnabled: Bool

    func makeCoordinator() -> Coordinator {
        Coordinator(drawing: $drawing)
    }

    func makeUIView(context: Context) -> PKCanvasView {
        let canvas = PKCanvasView()
        canvas.backgroundColor = .clear
        canvas.isOpaque = false
        canvas.drawingPolicy = .anyInput
        canvas.drawing = drawing
        canvas.isScrollEnabled = false
        canvas.delegate = context.coordinator

        let toolPicker = context.coordinator.toolPicker
        toolPicker.addObserver(canvas)
        toolPicker.setVisible(isDrawingEnabled, forFirstResponder: canvas)

        DispatchQueue.main.async {
            canvas.becomeFirstResponder()
        }
        return canvas
    }

    func updateUIView(_ canvas: PKCanvasView, context: Context) {
        context.coordinator.drawing = $drawing
        if canvas.drawing != drawing {
            canvas.drawing = drawing
        }

        if context.coordinator.isDrawingEnabled != isDrawingEnabled {
            context.coordinator.isDrawingEnabled = isDrawingEnabled
            canvas.isUserInteractionEnabled = isDrawingEnabled
            context.coordinator.toolPicker.setVisible(isDrawingEnabled, forFirstResponder: canvas)
            if isDrawingEnabled {
                DispatchQueue.main.async {
                    canvas.becomeFirstResponder()
                }
            } else {
                canvas.resignFirstResponder()
            }
        }
    }

    final class Coordinator: NSObject, PKCanvasViewDelegate {
        var drawing: Binding<PKDrawing>
        var isDrawingEnabled = true
        let toolPicker = PKToolPicker()

        init(drawing: Binding<PKDrawing>) {
            self.drawing = drawing
        }

        func canvasViewDrawingDidChange(_ canvasView: PKCanvasView) {
            drawing.wrappedValue = canvasView.drawing
        }
    }
}

#Preview {
    FiveMinuteDrawing()
}
