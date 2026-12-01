import SwiftUI

struct EnvelopeView: View {
    var body: some View {
        GeometryReader { geometry in
            let letterWidth = min(geometry.size.width - 48, 560)

            AirmailLetter()
                .frame(width: letterWidth)
                .aspectRatio(2.15, contentMode: .fit)
                .shadow(color: .black.opacity(0.16), radius: 18, x: 0, y: 11)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color.white.ignoresSafeArea())
        }
        .ignoresSafeArea()
    }
}

private struct AirmailLetter: View {
    var body: some View {
        GeometryReader { geometry in
            let size = geometry.size
            let border = min(size.width, size.height) * 0.055

            ZStack {
                Rectangle()
                    .fill(Color(red: 0.82, green: 0.16, blue: 0.19))

                AirmailBorderPattern()
                    .clipShape(Rectangle())

                Rectangle()
                    .fill(Color(red: 0.99, green: 0.99, blue: 0.98))
                    .padding(border)

                Rectangle()
                    .stroke(Color.black.opacity(0.06), lineWidth: 1)
                    .padding(border)
            }
        }
        .accessibilityLabel("Airmail letter with red and blue striped border")
    }
}

private struct AirmailBorderPattern: View {
    var body: some View {
        Canvas { context, size in
            let stripeColors = [
                Color(red: 0.78, green: 0.16, blue: 0.19),
                Color(red: 0.12, green: 0.28, blue: 0.53)
            ]
            let band = min(size.width, size.height) * 0.055
            let stripeLength = band * 1.8
            let stripeSpacing = band * 1.45

            // Repeating diagonal bands are clipped to a narrow frame around the paper.
            let borderPath = Path(CGRect(origin: .zero, size: size)).subtracting(
                Path(CGRect(
                    x: band,
                    y: band,
                    width: size.width - band * 2,
                    height: size.height - band * 2
                ))
            )
            context.clip(to: borderPath)

            let diagonalStep = stripeSpacing
            let count = Int(ceil((size.width + size.height) / diagonalStep)) + 4
            for index in -2..<count {
                let x = CGFloat(index) * diagonalStep - size.height
                var stripe = Path()
                stripe.move(to: CGPoint(x: x, y: size.height))
                stripe.addLine(to: CGPoint(x: x + stripeLength, y: size.height))
                stripe.addLine(to: CGPoint(x: x + size.height + stripeLength, y: 0))
                stripe.addLine(to: CGPoint(x: x + size.height, y: 0))
                stripe.closeSubpath()
                context.fill(stripe, with: .color(stripeColors[(index + 2) % stripeColors.count]))
            }
        }
    }
}

#Preview {
    EnvelopeView()
}
