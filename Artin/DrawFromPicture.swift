import SwiftUI

struct DrawFromPicture: View {
    @State private var isDrawingFinalized = false

    private let paper = Color(red: 0.97, green: 0.96, blue: 0.94)
    private let ink = Color(red: 0.30, green: 0.34, blue: 0.31)
    private let mutedInk = Color(red: 0.48, green: 0.50, blue: 0.47)
    private let leaf = Color(red: 0.37, green: 0.56, blue: 0.48)

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .topLeading) {
                DynamicIslandTest(
                    isDrawingEnabled: !isDrawingFinalized,
                    drawingBackgroundColor: paper,
                    accentColor: leaf,
                    onDrawingFinished: {
                        withAnimation(.easeInOut(duration: 0.35)) {
                            isDrawingFinalized = true
                        }
                    },
                    isDrawingFinalized: isDrawingFinalized
                )

                VStack(alignment: .leading, spacing: 12) {
                    referenceCard
                    drawingPrompt
                }
                .padding(.leading, 18)
                .padding(.top, max(geometry.safeAreaInsets.top, 12) + 58)
                .allowsHitTesting(false)
                .zIndex(6)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .ignoresSafeArea()
    }

    private var referenceCard: some View {
        HStack(spacing: 12) {
            Image("Coffee")
                .resizable()
                .scaledToFill()
                .frame(width: 82, height: 82)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(ink.opacity(0.08), lineWidth: 1)
                }
                .accessibilityLabel("Coffee reference picture")

            VStack(alignment: .leading, spacing: 5) {
                Text("PHOTO CHALLENGE")
                    .font(.caption2.weight(.bold))
                    .tracking(1.1)
                    .foregroundStyle(mutedInk)

                Text("Coffee break")
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundStyle(ink)

                Text("Draw it your way")
                    .font(.caption)
                    .foregroundStyle(mutedInk)
            }

            Spacer(minLength: 0)
        }
        .padding(12)
        .frame(width: 264, alignment: .leading)
        .background(.white, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(ink.opacity(0.07), lineWidth: 1)
        }
        .shadow(color: ink.opacity(0.10), radius: 14, y: 6)
    }

    private var drawingPrompt: some View {
        HStack(spacing: 8) {
            Image(systemName: "pencil.tip.crop.circle")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(leaf)

            Text("Try the cup, saucer, and swirly foam")
                .font(.caption.weight(.medium))
                .foregroundStyle(ink)
        }
        .padding(.horizontal, 13)
        .padding(.vertical, 10)
        .background(.white.opacity(0.9), in: Capsule())
        .overlay {
            Capsule()
                .stroke(ink.opacity(0.06), lineWidth: 1)
        }
    }
}

#Preview {
    DrawFromPicture()
}
