import SwiftUI
import HandDrawnFont

struct HomePage: View {
    @Binding var isDarkMode: Bool
    @Environment(\.colorScheme) private var colorScheme


    private let activities = [
        Activity(title: "Draw from a photo", subtitle: "See how closely you can match it", symbol: "photo.on.rectangle.angled", tint: Color(red: 0.49, green: 0.69, blue: 0.88)),
        Activity(title: "Postcard studio", subtitle: "Make a little note to send", symbol: "envelope.open.fill", tint: Color(red: 0.91, green: 0.55, blue: 0.57)),
        Activity(title: "5-minute drawing", subtitle: "Make a small sketch in five minutes", symbol: "timer", tint: Color(red: 0.37, green: 0.56, blue: 0.48)),
        Activity(title: "Sketch something new", subtitle: "Begin with a blank page", symbol: "pencil.tip.crop.circle", tint: Color(red: 0.96, green: 0.72, blue: 0.36)),
        Activity(title: "Drawing journal", subtitle: "Keep your sketches together", symbol: "book.closed.fill", tint: Color(red: 0.57, green: 0.72, blue: 0.55)),
        Activity(title: "Art buddy", subtitle: "Get kind feedback on your art", symbol: "sparkles", tint: Color(red: 0.64, green: 0.56, blue: 0.80))
    ]

    private let columns = [
        GridItem(.flexible(), spacing: 14),
        GridItem(.flexible(), spacing: 14)
    ]

    var body: some View {
        NavigationStack {
            ZStack {
                ArtinTheme.page(colorScheme)
                    .ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: 28) {
                        greeting
                        dailySession
                        postcardFeature
                        suggestedActivities
                        journalPreview
                    }
                    .padding(.horizontal, 22)
                    .padding(.top, 28)
                    .padding(.bottom, 36)
                }
            }
            .toolbar(.hidden, for: .navigationBar)
        }
        .preferredColorScheme(isDarkMode ? .dark : .light)
        .animation(.easeInOut(duration: 0.2), value: isDarkMode)
    }

    private var greeting: some View {
        HStack(alignment: .center) {
            HandDrawnText(
                "\(timeBasedSalutation) User",
                style: HandDrawnTextStyle(
                    glyphHeight: 38,
                    color: ArtinTheme.ink(colorScheme),
                    lineWidth: 2
                ),
                animation: HandDrawnAnimation(speedMultiplier: 4)
            )
            .frame(maxWidth: .infinity, minHeight: 58, alignment: .leading)

            NavigationLink {
                Settings(isDarkMode: $isDarkMode)
            } label: {
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 21, weight: .medium))
                    .foregroundStyle(ArtinTheme.ink(colorScheme))
                    .frame(width: 52, height: 52)
                    .background(ArtinTheme.surface(colorScheme), in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Settings")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var timeBasedSalutation: String {
        let hour = Calendar.current.component(.hour, from: .now)

        switch hour {
        case 5..<12:
            return "Good morning,"
        case 12..<17:
            return "Good afternoon,"
        case 17..<21:
            return "Good evening,"
        default:
            return "Good night,"
        }
    }

    private var dailySession: some View {
        HStack(spacing: 16) {
            ZStack {
                Circle()
                    .stroke(.white.opacity(0.28), lineWidth: 5)

                Image(systemName: "timer")
                    .font(.system(size: 25, weight: .medium))
                    .foregroundStyle(.white)
            }
            .frame(width: 58, height: 58)

            VStack(alignment: .leading, spacing: 5) {
                Text("YOUR DAILY PAUSE")
                    .font(.caption.weight(.bold))
                    .tracking(1.1)
                    .foregroundStyle(.white.opacity(0.78))

                Text("5-minute drawing")
                    .font(.title3.bold())
                    .foregroundStyle(.white)

                Text("A small sketch, just for today.")
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.85))
            }

            Spacer(minLength: 0)

            Image(systemName: "arrow.up.right")
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 34, height: 34)
                .background(.white.opacity(0.2), in: Circle())
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [Color(red: 0.37, green: 0.56, blue: 0.48), Color(red: 0.25, green: 0.42, blue: 0.37)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
        }
    }

    private var postcardFeature: some View {
        NavigationLink {
            PostCardMaking()
        } label: {
            HStack(spacing: 16) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(Color(red: 0.98, green: 0.88, blue: 0.70))
                        .frame(width: 78, height: 78)
                        .rotationEffect(.degrees(-5))

                    Image(systemName: "sun.max.fill")
                        .font(.system(size: 30))
                        .foregroundStyle(Color(red: 0.90, green: 0.56, blue: 0.32))
                        .offset(x: -3, y: -2)

                    Image(systemName: "water.waves")
                        .font(.system(size: 27, weight: .medium))
                        .foregroundStyle(Color(red: 0.39, green: 0.65, blue: 0.72))
                        .offset(y: 17)
                }
                .frame(width: 86, height: 86)

                VStack(alignment: .leading, spacing: 6) {
                    Text("MAKE SOMETHING TO SHARE")
                        .font(.caption2.weight(.bold))
                        .tracking(0.8)
                        .foregroundStyle(.secondary)

                    Text("Draw a postcard")
                        .font(.headline)
                        .foregroundStyle(Color.primary)

                    Text("Create a tiny hello for someone.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                Spacer(minLength: 0)
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(ArtinTheme.surface(colorScheme), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .stroke(ArtinTheme.ink(colorScheme).opacity(0.08), lineWidth: 1)
            }
            .contentShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityHint("Opens the postcard studio.")
    }

    private var suggestedActivities: some View {
        VStack(alignment: .leading, spacing: 15) {
            VStack(alignment: .leading, spacing: 5) {
                Text("Suggested activities")
                    .font(.title2.bold())
                    .foregroundStyle(Color.primary)

                Text("Pick an idea and make it your own")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            LazyVGrid(columns: columns, spacing: 14) {
                ForEach(activities) { activity in
                    if activity.title == "Draw from a photo" {
                        NavigationLink {
                            DrawFromPicture()
                        } label: {
                            ActivityCard(activity: activity)
                        }
                        .buttonStyle(.plain)
                        .accessibilityHint("Opens a coffee drawing challenge.")
                    } else if activity.title == "Postcard studio" {
                        NavigationLink {
                            PostCardMaking()
                        } label: {
                            ActivityCard(activity: activity)
                        }
                        .buttonStyle(.plain)
                        .accessibilityHint("Opens the postcard studio.")
                    } else if activity.title == "5-minute drawing" {
                        NavigationLink {
                            FiveMinuteDrawing()
                        } label: {
                            ActivityCard(activity: activity)
                        }
                        .buttonStyle(.plain)
                        .accessibilityHint("Starts a five-minute drawing.")
                    } else if activity.title == "Art buddy" {
                        NavigationLink {
                            AIChatBot()
                        } label: {
                            ActivityCard(activity: activity)
                        }
                        .buttonStyle(.plain)
                        .accessibilityHint("Opens the on-device art chatbot.")
                    } else {
                        ActivityCard(activity: activity)
                    }
                }
            }
        }
    }

    private var journalPreview: some View {
        NavigationLink {
            Journal()
                .toolbar(.visible, for: .navigationBar)
        } label: {
            HStack(spacing: 14) {
                Image(systemName: "book.closed.fill")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(Color(red: 0.48, green: 0.61, blue: 0.45))
                    .frame(width: 46, height: 46)
                    .background(Color(red: 0.89, green: 0.93, blue: 0.86), in: RoundedRectangle(cornerRadius: 14, style: .continuous))

                VStack(alignment: .leading, spacing: 4) {
                    Text("Your drawing journal")
                        .font(.headline)
                        .foregroundStyle(Color.primary)

                    Text("Save ideas and look back on what you made.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer(minLength: 0)

                Image(systemName: "chevron.right")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.tertiary)
            }
            .padding(16)
            .background(ArtinTheme.surface(colorScheme), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .contentShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityHint("Opens your saved drawings and postcards.")
    }
}

private struct Activity: Identifiable {
    let title: String
    let subtitle: String
    let symbol: String
    let tint: Color

    var id: String { title }
}

private struct ActivityCard: View {
    @Environment(\.colorScheme) private var colorScheme
    let activity: Activity

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Image(systemName: activity.symbol)
                .font(.system(size: 22, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 46, height: 46)
                .background(activity.tint, in: RoundedRectangle(cornerRadius: 15, style: .continuous))

            VStack(alignment: .leading, spacing: 5) {
                Text(activity.title)
                    .font(.headline)
                    .foregroundStyle(Color.primary)

                Text(activity.subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)
        }
        .padding(16)
        .frame(maxWidth: .infinity, minHeight: 150, alignment: .leading)
        .background(ArtinTheme.surface(colorScheme), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(ArtinTheme.ink(colorScheme).opacity(0.08), lineWidth: 1)
        }
        .shadow(color: .black.opacity(0.035), radius: 10, y: 4)
    }
}

#Preview {
    HomePage(isDarkMode: .constant(false))
}
