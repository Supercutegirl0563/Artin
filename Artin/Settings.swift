import SwiftUI

enum ArtinTheme {
    static let appearanceKey = "artin.darkMode"

    static func page(_ scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color(red: 0.12, green: 0.14, blue: 0.13)
            : Color(red: 0.97, green: 0.96, blue: 0.94)
    }

    static func surface(_ scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color(red: 0.19, green: 0.21, blue: 0.20)
            : .white
    }

    static func ink(_ scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color(red: 0.91, green: 0.92, blue: 0.88)
            : Color(red: 0.30, green: 0.34, blue: 0.31)
    }

    static func mutedInk(_ scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color(red: 0.68, green: 0.71, blue: 0.67)
            : Color(red: 0.48, green: 0.50, blue: 0.47)
    }

    static func leaf(_ scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color(red: 0.54, green: 0.72, blue: 0.61)
            : Color(red: 0.37, green: 0.56, blue: 0.48)
    }

    static func leafSurface(_ scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color(red: 0.25, green: 0.31, blue: 0.27)
            : Color(red: 0.89, green: 0.93, blue: 0.86)
    }
}

struct Settings: View {
    @AppStorage(ArtinTheme.appearanceKey) private var isDarkMode = false
    @Environment(\.colorScheme) private var colorScheme

    private var page: Color { ArtinTheme.page(colorScheme) }
    private var surface: Color { ArtinTheme.surface(colorScheme) }
    private var ink: Color { ArtinTheme.ink(colorScheme) }
    private var mutedInk: Color { ArtinTheme.mutedInk(colorScheme) }
    private var leaf: Color { ArtinTheme.leaf(colorScheme) }

    var body: some View {
        ZStack {
            page.ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("SETTINGS")
                            .font(.caption.weight(.bold))
                            .tracking(1.5)
                            .foregroundStyle(leaf)

                        Text("Make it yours")
                            .font(.system(size: 32, weight: .bold, design: .rounded))
                            .tracking(-0.7)
                            .foregroundStyle(ink)

                        Text("A few little things to make Artin feel comfortable.")
                            .font(.subheadline)
                            .foregroundStyle(mutedInk)
                    }

                    VStack(alignment: .leading, spacing: 16) {
                        Text("LOOK & FEEL")
                            .font(.caption.weight(.bold))
                            .tracking(1.2)
                            .foregroundStyle(mutedInk)

                        Toggle(isOn: $isDarkMode) {
                            HStack(spacing: 13) {
                                Image(systemName: isDarkMode ? "moon.stars.fill" : "sun.max.fill")
                                    .font(.system(size: 19, weight: .semibold))
                                    .foregroundStyle(leaf)
                                    .frame(width: 46, height: 46)
                                    .background(ArtinTheme.leafSurface(colorScheme), in: RoundedRectangle(cornerRadius: 15, style: .continuous))

                                VStack(alignment: .leading, spacing: 4) {
                                    Text("Dark mode")
                                        .font(.headline)
                                        .foregroundStyle(ink)

                                    Text("A softer palette for drawing in low light.")
                                        .font(.caption)
                                        .foregroundStyle(mutedInk)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                            }
                        }
                        .tint(leaf)
                        .accessibilityLabel("Dark mode")
                        .accessibilityHint("Changes the appearance of Artin.")
                    }
                    .padding(18)
                    .background(surface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .stroke(ink.opacity(0.07), lineWidth: 1)
                    }
                    .shadow(color: .black.opacity(colorScheme == .dark ? 0.12 : 0.035), radius: 12, y: 5)
                }
                .padding(.horizontal, 22)
                .padding(.top, 24)
                .padding(.bottom, 36)
            }
        }
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
        .preferredColorScheme(isDarkMode ? .dark : .light)
        .animation(.easeInOut(duration: 0.2), value: isDarkMode)
    }
}

#Preview {
    NavigationStack {
        Settings()
    }
}
