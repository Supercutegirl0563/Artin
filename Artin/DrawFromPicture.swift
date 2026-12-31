import SwiftUI

struct DrawFromPicture: View {
    @State private var isDrawingFinalized = false

    private let ink = Color(red: 0.30, green: 0.34, blue: 0.31)
    private let mutedInk = Color(red: 0.48, green: 0.50, blue: 0.47)

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .topLeading) {
                DynamicIslandTest(
                    isDrawingEnabled: !isDrawingFinalized,
                    onDrawingFinished: {
                        withAnimation(.easeInOut(duration: 0.35)) {
                            isDrawingFinalized = true
                        }
                    },
                    isDrawingFinalized: isDrawingFinalized
                )

                referenceCard
                    .padding(.leading, 18)
                    .padding(.top, max(geometry.safeAreaInsets.top, 12) + 14)
                    .allowsHitTesting(false)
                    .zIndex(6)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .ignoresSafeArea()
    }

    private var referenceCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("DRAW THIS")
                .font(.caption2.weight(.bold))
                .tracking(1.2)
                .foregroundStyle(mutedInk)

            Image("Coffee")
                .resizable()
                .scaledToFit()
                .frame(width: 106, height: 118)
                .background(Color(red: 0.97, green: 0.96, blue: 0.94), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(ink.opacity(0.10), lineWidth: 1)
                }
                .accessibilityLabel("Coffee reference picture")
        }
        .padding(10)
        .background(.white, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(ink.opacity(0.08), lineWidth: 1)
        }
        .shadow(color: .black.opacity(0.10), radius: 12, y: 5)
    }
}

#Preview {
    DrawFromPicture()
}
