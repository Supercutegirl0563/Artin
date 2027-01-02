import SwiftUI

struct DrawFromPicture: View {
    @Environment(\.colorScheme) private var colorScheme
    @State private var selectedPicture: String? = "Coffee"
    @State private var hasStartedDrawing = false
    @State private var isDrawingFinalized = false
    @State private var isToolboxExpanded = false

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

    private var paper: Color { ArtinTheme.page(colorScheme) }
    private var ink: Color { ArtinTheme.ink(colorScheme) }
    private var mutedInk: Color { ArtinTheme.mutedInk(colorScheme) }
    private var leaf: Color { ArtinTheme.leaf(colorScheme) }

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
            .background(ArtinTheme.surface(colorScheme), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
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
                    onExpandedChanged: { isToolboxExpanded = $0 },
                    onDrawingFinished: {
                        withAnimation(.easeInOut(duration: 0.35)) {
                            isDrawingFinalized = true
                        }
                    },
                    isDrawingFinalized: isDrawingFinalized
                )

                if !isToolboxExpanded {
                    VStack(alignment: .leading, spacing: 12) {
                        referenceCard(
                            pictureName: pictureName,
                            width: min(max(geometry.size.width - 36, 264), 390)
                        )
                        if !isDrawingFinalized {
                            drawingPrompt
                                .transition(.opacity.combined(with: .move(edge: .top)))
                        }
                    }
                    .padding(.leading, 18)
                    .padding(.top, max(geometry.safeAreaInsets.top, 12) + 58)
                    .animation(.easeInOut(duration: 0.25), value: isDrawingFinalized)
                    .allowsHitTesting(false)
                    .zIndex(6)
                    .transition(.opacity)
                }
            }
            .animation(.easeInOut(duration: 0.2), value: isToolboxExpanded)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .ignoresSafeArea()
    }

    private func referenceCard(pictureName: String, width: CGFloat) -> some View {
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
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)

                Text("Draw it your way")
                    .font(.caption)
                    .foregroundStyle(mutedInk)
            }

            Spacer(minLength: 0)
        }
        .padding(12)
        .frame(width: width, alignment: .leading)
        .background(ArtinTheme.surface(colorScheme), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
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
        .background(ArtinTheme.surface(colorScheme).opacity(0.96), in: Capsule())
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
