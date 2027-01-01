import Observation
import SwiftUI
import UIKit

struct Journal: View {
    @Environment(\.colorScheme) private var colorScheme
    @State private var selectedFilter: JournalFilter = .all
    @State private var journalStore = JournalStore.shared

    private var ink: Color { ArtinTheme.ink(colorScheme) }
    private var mutedInk: Color { ArtinTheme.mutedInk(colorScheme) }
    private var page: Color { ArtinTheme.page(colorScheme) }
    private var leaf: Color { ArtinTheme.leaf(colorScheme) }

    private var visibleEntries: [JournalEntry] {
        switch selectedFilter {
        case .all:
            journalStore.entries
        case .sketches:
            journalStore.entries.filter { $0.source == .fiveMinuteDrawing }
        case .postcards:
            journalStore.entries.filter { $0.source == .postcard }
        }
    }

    private var recentItems: [JournalRecentItem] {
        let entries = visibleEntries.sorted { $0.createdAt > $1.createdAt }
        var emittedGroups = Set<UUID>()

        return entries.compactMap { entry in
            guard let groupID = entry.groupID else {
                return JournalRecentItem(id: entry.id, primary: entry, secondary: nil)
            }
            guard emittedGroups.insert(groupID).inserted else { return nil }

            let groupEntries = entries.filter { $0.groupID == groupID }
            let postcard = groupEntries.first(where: { $0.title == "Postcard" }) ?? entry
            let envelope = groupEntries.first(where: { $0.title == "Envelope" })
            return JournalRecentItem(id: groupID, primary: postcard, secondary: envelope)
        }
        .sorted { $0.primary.createdAt > $1.primary.createdAt }
    }

    var body: some View {
        ZStack {
            page.ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 26) {
                    header
                    filterPicker
                    journalContents
                }
                .padding(.horizontal, 22)
                .padding(.top, 22)
                .padding(.bottom, 36)
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                HStack(spacing: 10) {
                    Image(systemName: "book.closed.fill")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(leaf)
                        .frame(width: 44, height: 44)
                        .background(Color(red: 0.89, green: 0.93, blue: 0.86), in: RoundedRectangle(cornerRadius: 15, style: .continuous))

                    Text("MY JOURNAL")
                        .font(.caption.weight(.bold))
                        .tracking(1.5)
                        .foregroundStyle(mutedInk)
                }

                Spacer()

                Text("\(journalStore.entries.count) pages")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(leaf)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(Color(red: 0.89, green: 0.93, blue: 0.86), in: Capsule())
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("Your little\ncollection of art.")
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                    .tracking(-0.8)
                    .foregroundStyle(ink)
                    .fixedSize(horizontal: false, vertical: true)

                Text("A place for every sketch and postcard you save.")
                    .font(.subheadline)
                    .foregroundStyle(mutedInk)
            }
        }
    }

    private var filterPicker: some View {
        HStack(spacing: 8) {
            ForEach(JournalFilter.allCases) { filter in
                Button {
                    withAnimation(.easeInOut(duration: 0.18)) {
                        selectedFilter = filter
                    }
                } label: {
                    Text(filter.title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(selectedFilter == filter ? .white : ink)
                        .padding(.horizontal, 15)
                        .padding(.vertical, 11)
                        .background {
                            Capsule()
                                .fill(selectedFilter == filter ? leaf : .white)
                        }
                        .overlay {
                            Capsule()
                                .stroke(selectedFilter == filter ? .clear : Color.black.opacity(0.05), lineWidth: 1)
                        }
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selectedFilter == filter ? .isSelected : [])
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var journalContents: some View {
        VStack(alignment: .leading, spacing: 22) {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .firstTextBaseline) {
                    Text(selectedFilter == .all ? "YOUR PAGES" : selectedFilter.sectionTitle.uppercased())
                        .font(.caption.weight(.bold))
                        .tracking(1.3)
                        .foregroundStyle(mutedInk)

                    Spacer()

                    Text("\(visibleEntries.count) saved")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(mutedInk.opacity(0.8))
                }

                if selectedFilter == .all {
                    VStack(spacing: 12) {
                        JournalEmptyCollectionCard(
                            title: "5-minute sketches",
                            subtitle: "Quick ideas, little experiments",
                            symbol: "timer",
                            tint: Color(red: 0.39, green: 0.58, blue: 0.49),
                            background: Color(red: 0.90, green: 0.94, blue: 0.89),
                            count: journalStore.entries.filter { $0.source == .fiveMinuteDrawing }.count
                        )
                        JournalEmptyCollectionCard(
                            title: "Postcards",
                            subtitle: "Small notes made by you",
                            symbol: "envelope",
                            tint: Color(red: 0.80, green: 0.43, blue: 0.43),
                            background: Color(red: 0.98, green: 0.90, blue: 0.86),
                            count: journalStore.entries.filter { $0.source == .postcard }.count
                        )
                    }
                } else {
                    JournalEmptyCollectionCard(
                        title: selectedFilter.sectionTitle,
                        subtitle: selectedFilter.emptySubtitle,
                        symbol: selectedFilter.symbol,
                        tint: selectedFilter.tint,
                        background: selectedFilter.background,
                        count: visibleEntries.count
                    )
                }
            }

            recentSection
        }
    }

    private var recentSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text("RECENT")
                    .font(.caption.weight(.bold))
                    .tracking(1.3)
                    .foregroundStyle(mutedInk)

                Spacer()

                Text("\(recentItems.count) items")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(mutedInk.opacity(0.8))
            }

            if recentItems.isEmpty {
                emptyHint
            } else {
                ForEach(recentItems) { item in
                    JournalRecentCard(
                        item: item,
                        primaryImage: journalStore.image(for: item.primary),
                        secondaryImage: item.secondary.flatMap { journalStore.image(for: $0) }
                    )
                }
            }
        }
    }

    private var emptyHint: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "sparkle")
                .font(.system(size: 17, weight: .medium))
                .foregroundStyle(Color(red: 0.78, green: 0.55, blue: 0.28))
                .padding(.top, 2)

            VStack(alignment: .leading, spacing: 4) {
                Text("Your first page is waiting")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(ink)

                Text("Save a drawing or postcard and it will find a home here.")
                    .font(.caption)
                    .foregroundStyle(mutedInk)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(red: 0.98, green: 0.95, blue: 0.88), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

@MainActor
@Observable
final class JournalStore {
    static let shared = JournalStore()

    private(set) var entries: [JournalEntry] = []
    private let directoryURL: URL
    private let indexURL: URL

    private init() {
        let applicationSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        directoryURL = applicationSupport.appendingPathComponent("ArtinJournal", isDirectory: true)
        indexURL = directoryURL.appendingPathComponent("journal.json")
        loadEntries()
    }

    func save(image: UIImage, source: JournalEntrySource) throws {
        let title = source == .fiveMinuteDrawing ? "5-minute sketch" : "Postcard"
        try save(images: [(image: image, title: title)], source: source)
    }

    func save(images: [(image: UIImage, title: String)], source: JournalEntrySource) throws {
        guard !images.isEmpty else { return }
        try FileManager.default.createDirectory(at: directoryURL, withIntermediateDirectories: true)

        let groupID = images.count > 1 ? UUID() : nil
        var newEntries: [JournalEntry] = []
        var writtenURLs: [URL] = []

        do {
            for item in images {
                guard let imageData = item.image.pngData() else {
                    throw JournalStoreError.couldNotEncodeImage
                }

                let entry = JournalEntry(
                    id: UUID(),
                    source: source,
                    createdAt: .now,
                    imageFileName: "\(UUID().uuidString).png",
                    title: item.title,
                    groupID: groupID
                )
                let imageURL = directoryURL.appendingPathComponent(entry.imageFileName)
                try imageData.write(to: imageURL, options: .atomic)
                writtenURLs.append(imageURL)
                newEntries.append(entry)
            }

            let updatedEntries = newEntries + entries
            let data = try JSONEncoder().encode(updatedEntries)
            try data.write(to: indexURL, options: .atomic)
            entries = updatedEntries
        } catch {
            for url in writtenURLs {
                try? FileManager.default.removeItem(at: url)
            }
            throw error
        }
    }

    func image(for entry: JournalEntry) -> UIImage? {
        UIImage(contentsOfFile: directoryURL.appendingPathComponent(entry.imageFileName).path)
    }

    private func loadEntries() {
        guard let data = try? Data(contentsOf: indexURL),
              let savedEntries = try? JSONDecoder().decode([JournalEntry].self, from: data) else {
            entries = []
            return
        }

        entries = savedEntries.filter {
            FileManager.default.fileExists(atPath: directoryURL.appendingPathComponent($0.imageFileName).path)
        }
    }
}

private enum JournalStoreError: LocalizedError {
    case couldNotEncodeImage

    var errorDescription: String? {
        "The drawing image could not be prepared."
    }
}

struct JournalEntry: Identifiable, Codable {
    let id: UUID
    let source: JournalEntrySource
    let createdAt: Date
    let imageFileName: String
    let title: String?
    let groupID: UUID?
}

private struct JournalRecentItem: Identifiable {
    let id: UUID
    let primary: JournalEntry
    let secondary: JournalEntry?
}

enum JournalEntrySource: String, Codable {
    case fiveMinuteDrawing
    case postcard
}

private enum JournalFilter: String, CaseIterable, Identifiable {
    case all
    case sketches
    case postcards

    var id: Self { self }

    var title: String {
        switch self {
        case .all: "All"
        case .sketches: "5-min"
        case .postcards: "Postcards"
        }
    }

    var sectionTitle: String {
        switch self {
        case .all: "All creations"
        case .sketches: "5-minute sketches"
        case .postcards: "Postcards"
        }
    }

    var emptySubtitle: String {
        switch self {
        case .all: "Your saved drawings will appear here"
        case .sketches: "Quick ideas, little experiments"
        case .postcards: "Small notes made by you"
        }
    }

    var symbol: String {
        switch self {
        case .all: "book.closed"
        case .sketches: "timer"
        case .postcards: "envelope"
        }
    }

    var tint: Color {
        switch self {
        case .all, .sketches: Color(red: 0.39, green: 0.58, blue: 0.49)
        case .postcards: Color(red: 0.80, green: 0.43, blue: 0.43)
        }
    }

    var background: Color {
        switch self {
        case .all, .sketches: Color(red: 0.90, green: 0.94, blue: 0.89)
        case .postcards: Color(red: 0.98, green: 0.90, blue: 0.86)
        }
    }
}

private struct JournalEmptyCollectionCard: View {
    let title: String
    let subtitle: String
    let symbol: String
    let tint: Color
    let background: Color
    let count: Int

    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: symbol)
                .font(.system(size: 21, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: 52, height: 52)
                .background(background, in: RoundedRectangle(cornerRadius: 17, style: .continuous))

            VStack(alignment: .leading, spacing: 5) {
                Text(title)
                    .font(.headline)
                    .foregroundStyle(ArtinTheme.ink(colorScheme))

                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(ArtinTheme.mutedInk(colorScheme))
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)

            Text("\(count)")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(tint)
                .frame(width: 30, height: 30)
                .background(background, in: Circle())
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(ArtinTheme.surface(colorScheme), in: RoundedRectangle(cornerRadius: 21, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 21, style: .continuous)
                .stroke(Color.black.opacity(0.045), lineWidth: 1)
        }
        .shadow(color: .black.opacity(0.025), radius: 9, y: 4)
    }
}

private struct JournalRecentCard: View {
    @Environment(\.colorScheme) private var colorScheme
    let item: JournalRecentItem
    let primaryImage: UIImage?
    let secondaryImage: UIImage?

    private var title: String {
        if item.secondary != nil {
            return "Postcard & envelope"
        }
        return item.primary.title ?? (item.primary.source == .fiveMinuteDrawing ? "5-minute sketch" : "Postcard")
    }

    var body: some View {
        HStack(spacing: 14) {
            if item.secondary != nil {
                VStack(spacing: 5) {
                    JournalThumbnail(image: primaryImage, height: 57)
                    JournalThumbnail(image: secondaryImage, height: 57)
                }
                .frame(width: 104)
            } else {
                JournalThumbnail(image: primaryImage, height: 119)
                    .frame(width: 104)
            }

            VStack(alignment: .leading, spacing: 7) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(ArtinTheme.ink(colorScheme))
                    .fixedSize(horizontal: false, vertical: true)

                Text(item.primary.createdAt.formatted(date: .abbreviated, time: .shortened))
                    .font(.caption)
                    .foregroundStyle(ArtinTheme.mutedInk(colorScheme))

                if item.secondary != nil {
                    Label("Postcard + envelope", systemImage: "square.stack.3d.up")
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(Color(red: 0.80, green: 0.43, blue: 0.43))
                } else {
                    Label("5-minute drawing", systemImage: "timer")
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(Color(red: 0.39, green: 0.58, blue: 0.49))
                }
            }

            Spacer(minLength: 0)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(ArtinTheme.surface(colorScheme), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(Color.black.opacity(0.045), lineWidth: 1)
        }
        .shadow(color: .black.opacity(0.025), radius: 9, y: 4)
    }
}

private struct JournalThumbnail: View {
    let image: UIImage?
    let height: CGFloat

    var body: some View {
        Group {
            if let image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                Rectangle()
                    .fill(Color.black.opacity(0.08))
                    .overlay {
                        Image(systemName: "photo")
                            .foregroundStyle(.secondary)
                    }
            }
        }
        .frame(width: 104, height: height)
        .clipped()
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

#Preview {
    Journal()
}
