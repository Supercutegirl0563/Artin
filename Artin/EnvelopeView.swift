import SwiftUI

struct EnvelopeView: View {
    var body: some View {
        GeometryReader { geometry in
            let envelopeWidth = min(geometry.size.width - 40, 560)

            AirmailEnvelopeArtwork()
                .frame(width: envelopeWidth)
                .aspectRatio(1.7, contentMode: .fit)
                .shadow(color: .black.opacity(0.16), radius: 18, x: 0, y: 11)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color.white.ignoresSafeArea())
        }
        .ignoresSafeArea()
    }
}

struct AirmailEnvelopeArtwork: View {
    var body: some View {
        GeometryReader { geometry in
            let border = min(geometry.size.width, geometry.size.height) * 0.09

            Rectangle()
                .fill(Color(red: 0.99, green: 0.99, blue: 0.98))
                .overlay {
                    AirmailBorderPattern()
                        .clipShape(Rectangle())
                }
                .overlay {
                    Rectangle()
                        .stroke(Color.black.opacity(0.08), lineWidth: 1)
                        .padding(border)
                }
                .overlay(alignment: .center) {
                    VStack(spacing: 16) {
                        addressLine(label: "To:")
                        addressLine(label: "From:")
                    }
                    .frame(width: geometry.size.width * 0.58)
                    .padding(.leading, geometry.size.width * 0.12)
                }
                .overlay(alignment: .bottomLeading) {
                    Image("Artin")
                        .resizable()
                        .scaledToFit()
                        .frame(width: geometry.size.width * 0.18)
                        .padding(.leading, border * 1.5)
                        .padding(.bottom, border * 1.5)
                        .offset(x: -5, y: 15)
                }
        }
    }

    private func addressLine(label: String) -> some View {
        HStack(spacing: 8) {
            Text(label)
                .font(.system(size: 14, weight: .medium, design: .serif))
                .foregroundStyle(Color.black.opacity(0.72))
                .fixedSize(horizontal: true, vertical: false)
                .frame(width: 52, alignment: .leading)

            Rectangle()
                .fill(Color.black.opacity(0.22))
                .frame(height: 1)
        }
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
