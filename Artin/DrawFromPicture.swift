import SwiftUI

struct DrawFromPicture: View {
    @State private var selectedPicture: String? = "Coffee"
    @State private var hasStartedDrawing = false
    @State private var isDrawingFinalized = false

    private let pictures = [
        "Clouds",
        "Coffee",
        "Flowers",
        "Mountains",
        "Nature",
        "PottedPlant",
        "Scenic",
        "Stars",
        "Sunset",
        "Toast",
        "Waterfall"
    ]

    private let paper = Color(red: 0.97, green: 0.96, blue: 0.94)
    private let ink = Color(red: 0.30, green: 0.34, blue: 0.31)
    private let mutedInk = Color(red: 0.48, green: 0.50, blue: 0.47)
    private let leaf = Color(red: 0.37, green: 0.56, blue: 0.48)

    private let columns = [
        GridItem(.flexible(), spacing: 14),
        GridItem(.flexible(), spacing: 14)
    ]

    var body: some View {
        Group {
            if hasStartedDrawing, let selectedPicture {
                drawingScreen(pictureName: selectedPicture)
                    .transition(.move(edge: .trailing).combined(with: .opacity))
            } else {
                galleryScreen
                    .transition(.move(edge: .leading).combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.5, dampingFraction: 0.9), value: hasStartedDrawing)
        .preferredColorScheme(.light)
    }

    private var galleryScreen: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    galleryHeader

                    LazyVGrid(columns: columns, spacing: 14) {
                        ForEach(pictures, id: \.self) { picture in
                            pictureCard(picture)
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 20)
                .padding(.bottom, 18)
            }

            startDrawingButton
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 12)
                .background(paper)
        }
        .background(paper.ignoresSafeArea())
    }

    private var galleryHeader: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "scribble.variable")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(leaf)

                Text("DRAW FROM A PHOTO")
                    .font(.caption.weight(.bold))
                    .tracking(1.3)
                    .foregroundStyle(mutedInk)
            }

            Text("Pick your inspiration")
                .font(.system(size: 30, weight: .bold, design: .rounded))
                .tracking(-0.6)
                .foregroundStyle(ink)

            Text("Choose a picture to draw. You can make it your own.")
                .font(.subheadline)
                .foregroundStyle(mutedInk)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.bottom, 2)
    }

    private func pictureCard(_ picture: String) -> some View {
        let isSelected = selectedPicture == picture

        return Button {
            withAnimation(.easeInOut(duration: 0.18)) {
                selectedPicture = picture
            }
        } label: {
            VStack(alignment: .leading, spacing: 10) {
                GeometryReader { geometry in
                    Image(imageAssetName(for: picture))
                        .resizable()
                        .scaledToFill()
                        .frame(width: geometry.size.width, height: 132)
                        .clipped()
                }
                    .frame(height: 132)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(alignment: .topTrailing) {
                        if isSelected {
                            Image(systemName: "checkmark")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundStyle(.white)
                                .frame(width: 27, height: 27)
                                .background(leaf, in: Circle())
                                .padding(8)
                        }
                    }

                Text(displayName(for: picture))
                    .font(.system(size: 16, weight: .semibold, design: .rounded))
                    .foregroundStyle(ink)
                    .lineLimit(1)
                    .padding(.horizontal, 2)
                    .padding(.bottom, 1)
            }
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.white, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(isSelected ? leaf : ink.opacity(0.06), lineWidth: isSelected ? 2 : 1)
            }
            .shadow(color: ink.opacity(isSelected ? 0.10 : 0.045), radius: isSelected ? 12 : 8, y: 4)
            .contentShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(displayName(for: picture))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityHint(isSelected ? "Selected as your drawing reference." : "Selects this picture as your drawing reference.")
    }

    private var startDrawingButton: some View {
        Button {
            guard selectedPicture != nil else { return }
            hasStartedDrawing = true
        } label: {
            HStack(spacing: 10) {
                Text("Start drawing")
                    .font(.system(size: 17, weight: .semibold, design: .rounded))

                Image(systemName: "arrow.right")
                    .font(.system(size: 15, weight: .semibold))
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 54)
            .background(leaf, in: Capsule())
            .shadow(color: leaf.opacity(0.22), radius: 10, y: 4)
        }
        .buttonStyle(.plain)
        .disabled(selectedPicture == nil)
        .opacity(selectedPicture == nil ? 0.55 : 1)
        .accessibilityHint("Opens the drawing canvas with your selected picture.")
    }

    private func drawingScreen(pictureName: String) -> some View {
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
                    referenceCard(pictureName: pictureName)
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

    private func referenceCard(pictureName: String) -> some View {
        HStack(spacing: 12) {
            Image(imageAssetName(for: pictureName))
                .resizable()
                .scaledToFill()
                .frame(width: 82, height: 82)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(ink.opacity(0.08), lineWidth: 1)
                }
                .accessibilityLabel("\(displayName(for: pictureName)) reference picture")

            VStack(alignment: .leading, spacing: 5) {
                Text("PHOTO CHALLENGE")
                    .font(.caption2.weight(.bold))
                    .tracking(1.1)
                    .foregroundStyle(mutedInk)

                Text("\(displayName(for: pictureName)) sketch")
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundStyle(ink)
                    .lineLimit(1)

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

            Text("Try the shapes, colors, and little details")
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

    private func imageAssetName(for picture: String) -> String {
        picture == "Mountains" ? "Moutains" : picture
    }

    private func displayName(for picture: String) -> String {
        picture == "PottedPlant" ? "Potted Plant" : picture
    }
}

#Preview {
    DrawFromPicture()
}
