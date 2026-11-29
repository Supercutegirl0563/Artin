import SwiftUI

struct HomePage: View {
    private let activities = [
        Activity(title: "Quick sketch", subtitle: "Start with a blank page", symbol: "pencil.tip.crop.circle", tint: Color(red: 0.96, green: 0.72, blue: 0.36)),
        Activity(title: "Color study", subtitle: "Explore a new palette", symbol: "paintpalette.fill", tint: Color(red: 0.49, green: 0.69, blue: 0.88)),
        Activity(title: "Shape practice", subtitle: "Play with simple forms", symbol: "square.on.circle.fill", tint: Color(red: 0.73, green: 0.61, blue: 0.83)),
        Activity(title: "Daily prompt", subtitle: "Find a little inspiration", symbol: "sparkles", tint: Color(red: 0.91, green: 0.55, blue: 0.57))
    ]

    private let columns = [
        GridItem(.flexible(), spacing: 14),
        GridItem(.flexible(), spacing: 14)
    ]

    var body: some View {
        ZStack {
            Color(red: 0.97, green: 0.96, blue: 0.94)
                .ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 30) {
                    greeting

                    VStack(alignment: .leading, spacing: 16) {
                        VStack(alignment: .leading, spacing: 5) {
                            Text("Suggested activities")
                                .font(.title2.bold())
                                .foregroundStyle(Color.primary)

                            Text("A few ideas to get you creating")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }

                        LazyVGrid(columns: columns, spacing: 14) {
                            ForEach(activities) { activity in
                                ActivityCard(activity: activity)
                            }
                        }
                    }
                }
                .padding(.horizontal, 22)
                .padding(.top, 28)
                .padding(.bottom, 32)
            }
        }
    }

    private var greeting: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Good morning,")
                .font(.title3)
                .foregroundStyle(.secondary)

            Text("User")
                .font(.system(size: 36, weight: .bold, design: .rounded))
                .foregroundStyle(Color.primary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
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
    let activity: Activity

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Image(systemName: activity.symbol)
                .font(.system(size: 23, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 48, height: 48)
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
        .background(.white, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(Color.black.opacity(0.04), lineWidth: 1)
        }
        .shadow(color: .black.opacity(0.04), radius: 12, y: 5)
    }
}

#Preview {
    HomePage()
}
