import FoundationModels
import Observation
import PhotosUI
import SwiftUI
import UIKit

struct AIChatBot: View {
    @Environment(\.colorScheme) private var colorScheme
    @State private var historyStore = ChatHistoryStore.shared
    @State private var activeConversationID: UUID?
    @State private var sessions: [UUID: LanguageModelSession] = [:]
    @State private var messages: [ChatMessage] = []
    @State private var searchText = ""
    @State private var draft = ""
    @State private var selectedPhoto: PhotosPickerItem?
    @State private var selectedImagePreview: UIImage?
    @State private var selectedImageForModel: CGImage?
    @State private var isInChat = false
    @State private var isResponding = false
    @State private var isLoadingPhoto = false
    @State private var errorMessage: String?

    private var paper: Color { ArtinTheme.page(colorScheme) }
    private var surface: Color { ArtinTheme.surface(colorScheme) }
    private var ink: Color { ArtinTheme.ink(colorScheme) }
    private var mutedInk: Color { ArtinTheme.mutedInk(colorScheme) }
    private var leaf: Color { ArtinTheme.leaf(colorScheme) }

    private var isModelAvailable: Bool {
        if case .available = SystemLanguageModel.default.availability {
            return true
        }
        return false
    }

    private var canSend: Bool {
        !isResponding && !isLoadingPhoto &&
        (!draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || selectedImageForModel != nil)
    }

    private var filteredConversations: [ChatConversation] {
        guard !searchText.isEmpty else { return historyStore.conversations }
        return historyStore.conversations.filter {
            $0.title.localizedCaseInsensitiveContains(searchText) ||
            ($0.messages.last?.text.localizedCaseInsensitiveContains(searchText) ?? false)
        }
    }

    var body: some View {
        ZStack {
            paper.ignoresSafeArea()

            if !isModelAvailable {
                unavailableView
            } else if isInChat {
                chatView
            } else {
                landingView
            }
        }
        .navigationTitle("Artin art buddy")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(isInChat ? .hidden : .visible, for: .navigationBar)
        .task(id: selectedPhoto) {
            await loadSelectedPhoto()
        }
    }

    private var landingView: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 23) {
                VStack(alignment: .leading, spacing: 7) {
                    Text("YOUR CREATIVE SIDEKICK")
                        .font(.caption.weight(.bold))
                        .tracking(1.4)
                        .foregroundStyle(leaf)

                    Text("Create, explore,\nbe inspired")
                        .font(.system(size: 34, weight: .bold, design: .rounded))
                        .tracking(-0.7)
                        .foregroundStyle(ink)
                        .fixedSize(horizontal: false, vertical: true)

                    Text("A friendly place to talk through your art ideas.")
                        .font(.subheadline)
                        .foregroundStyle(mutedInk)
                }
                .padding(.top, 20)

                HStack(spacing: 10) {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(mutedInk)
                    TextField("Search your chats", text: $searchText)
                        .font(.body)
                        .foregroundStyle(ink)
                        .autocorrectionDisabled()
                }
                .padding(.horizontal, 16)
                .frame(height: 52)
                .background(surface, in: Capsule())
                .overlay {
                    Capsule().stroke(ink.opacity(0.12), lineWidth: 1)
                }

                Button(action: startNewConversation) {
                    HStack(alignment: .top, spacing: 14) {
                        Image(systemName: "sparkles")
                            .font(.system(size: 21, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(width: 48, height: 48)
                            .background(.white.opacity(0.18), in: RoundedRectangle(cornerRadius: 16, style: .continuous))

                        VStack(alignment: .leading, spacing: 5) {
                            Text("Start a new conversation")
                                .font(.headline)
                                .foregroundStyle(.white)
                            Text("Ask a question or share a picture of your art")
                                .font(.subheadline)
                                .foregroundStyle(.white.opacity(0.83))
                                .multilineTextAlignment(.leading)
                                .fixedSize(horizontal: false, vertical: true)
                        }

                        Spacer(minLength: 0)

                        Image(systemName: "arrow.up.right")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(.white)
                            .padding(10)
                            .background(.white.opacity(0.16), in: Circle())
                    }
                    .padding(17)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background {
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [
                                        Color(red: 0.39, green: 0.58, blue: 0.49),
                                        Color(red: 0.25, green: 0.42, blue: 0.37)
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                    }
                }
                .buttonStyle(.plain)
                .accessibilityHint("Starts a new conversation with your art buddy.")

                HStack(alignment: .firstTextBaseline) {
                    Text("Chat history")
                        .font(.title3.bold())
                        .foregroundStyle(ink)

                    Spacer()

                    if !historyStore.conversations.isEmpty {
                        Text("\(filteredConversations.count) chats")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(mutedInk)
                    }
                }
                .padding(.top, 2)

                if filteredConversations.isEmpty {
                    historyEmptyState
                } else {
                    LazyVStack(spacing: 4) {
                        ForEach(filteredConversations) { conversation in
                            Button {
                                openConversation(conversation)
                            } label: {
                                ChatHistoryRow(conversation: conversation)
                            }
                            .buttonStyle(.plain)
                            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                Button(role: .destructive) {
                                    deleteConversation(conversation.id)
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 30)
        }
        .scrollDismissesKeyboard(.interactively)
        .swipeActionsContainer()
    }

    private var historyEmptyState: some View {
        HStack(spacing: 13) {
            Image(systemName: searchText.isEmpty ? "bubble.left.and.bubble.right" : "magnifyingglass")
                .font(.system(size: 18, weight: .medium))
                .foregroundStyle(leaf)
                .frame(width: 44, height: 44)
                .background(ArtinTheme.leafSurface(colorScheme), in: Circle())

            VStack(alignment: .leading, spacing: 4) {
                Text(searchText.isEmpty ? "Your chats will show up here" : "No matching chats")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(ink)
                Text(searchText.isEmpty ? "Start a conversation whenever you need an idea or a little feedback." : "Try another search.")
                    .font(.caption)
                    .foregroundStyle(mutedInk)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)
        }
        .padding(15)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(surface, in: RoundedRectangle(cornerRadius: 19, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 19, style: .continuous)
                .stroke(ink.opacity(0.07), lineWidth: 1)
        }
    }

    private var activeConversationTitle: String {
        guard let activeConversationID,
              let conversation = historyStore.conversations.first(where: { $0.id == activeConversationID }) else {
            return "New conversation"
        }
        return conversation.title
    }

    private var chatView: some View {
        VStack(spacing: 0) {
            ChatThreadHeader(
                conversationTitle: activeConversationTitle,
                isResponding: isResponding,
                onBack: {
                    isInChat = false
                    clearSelectedPhoto()
                }
            )
            .padding(.horizontal, 16)
            .padding(.vertical, 11)

            ScrollView {
                LazyVStack(alignment: .leading, spacing: 14) {
                    ForEach(messages) { message in
                        ChatMessageBubble(message: message)
                    }

                    if isResponding {
                        ChatTypingBubble()
                            .transition(.move(edge: .leading).combined(with: .opacity))
                    }

                    if let errorMessage {
                        Text(errorMessage)
                            .font(.caption)
                            .foregroundStyle(.red)
                            .padding(.horizontal, 4)
                    }
                }
                .padding(.horizontal, 18)
                .padding(.top, 12)
                .padding(.bottom, 14)
            }
            .scrollDismissesKeyboard(.interactively)

            composer
        }
        .background(paper)
    }

    private var composer: some View {
        VStack(spacing: 10) {
            if let selectedImagePreview {
                HStack(spacing: 10) {
                    Image(uiImage: selectedImagePreview)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 54, height: 54)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                    Text("Picture ready for feedback")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(mutedInk)

                    Spacer()

                    Button {
                        clearSelectedPhoto()
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.title3)
                            .foregroundStyle(mutedInk)
                    }
                    .accessibilityLabel("Remove picture")
                }
                .padding(10)
                .background(surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            }

            HStack(alignment: .bottom, spacing: 9) {
                PhotosPicker(selection: $selectedPhoto, matching: .images, photoLibrary: .shared()) {
                    Image(systemName: "plus")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(leaf)
                        .frame(width: 38, height: 38)
                        .background(ArtinTheme.leafSurface(colorScheme), in: Circle())
                }
                .disabled(isResponding || isLoadingPhoto)
                .accessibilityLabel("Add a picture")

                TextField("Message your art buddy…", text: $draft, axis: .vertical)
                    .font(.body)
                    .lineLimit(1...4)
                    .padding(.vertical, 9)
                    .foregroundStyle(ink)
                    .disabled(isResponding)

                Button(action: sendMessage) {
                    Image(systemName: isLoadingPhoto ? "hourglass" : "arrow.up")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 38, height: 38)
                        .background(canSend ? leaf : leaf.opacity(0.45), in: Circle())
                }
                .buttonStyle(.plain)
                .disabled(!canSend)
                .accessibilityLabel("Send message")
            }
            .padding(.horizontal, 9)
            .padding(.vertical, 7)
            .background(surface, in: Capsule())
            .overlay {
                Capsule().stroke(ink.opacity(0.14), lineWidth: 1)
            }
        }
        .padding(.horizontal, 14)
        .padding(.top, 12)
        .padding(.bottom, 10)
        .background {
            surface
                .ignoresSafeArea(edges: .bottom)
                .overlay(alignment: .top) {
                    Rectangle().fill(ink.opacity(0.07)).frame(height: 1)
                }
        }
    }

    private var unavailableView: some View {
        VStack(spacing: 16) {
            Image(systemName: "sparkles")
                .font(.system(size: 30, weight: .medium))
                .foregroundStyle(leaf)
                .frame(width: 72, height: 72)
                .background(ArtinTheme.leafSurface(colorScheme), in: RoundedRectangle(cornerRadius: 24, style: .continuous))

            Text("Chatbot isn’t available")
                .font(.title2.bold())
                .foregroundStyle(ink)
                .multilineTextAlignment(.center)

            Text("The chatbot feature isn’t available on this iPhone. It needs a compatible device with Apple Intelligence ready.")
                .font(.subheadline)
                .foregroundStyle(mutedInk)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(surface, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
        .padding(22)
    }

    @MainActor
    private func loadSelectedPhoto() async {
        guard let selectedPhoto else { return }

        isLoadingPhoto = true
        errorMessage = nil
        defer { isLoadingPhoto = false }

        do {
            guard let data = try await selectedPhoto.loadTransferable(type: Data.self),
                  let image = UIImage(data: data) else {
                errorMessage = "I couldn’t open that picture. Please try another one."
                return
            }

            let imageSize = image.size
            guard imageSize.width > 0, imageSize.height > 0 else {
                errorMessage = "I couldn’t open that picture. Please try another one."
                return
            }

            let normalizedImage = UIGraphicsImageRenderer(size: imageSize).image { _ in
                image.draw(in: CGRect(origin: .zero, size: imageSize))
            }

            guard let cgImage = normalizedImage.cgImage else {
                errorMessage = "I couldn’t prepare that picture. Please try another one."
                return
            }

            selectedImagePreview = normalizedImage
            selectedImageForModel = cgImage
        } catch {
            errorMessage = "I couldn’t load that picture. Please try again."
        }
    }

    private func clearSelectedPhoto() {
        selectedPhoto = nil
        selectedImagePreview = nil
        selectedImageForModel = nil
        errorMessage = nil
    }

    @MainActor
    private func startNewConversation() {
        let id = UUID()
        let conversation = ChatConversation(
            id: id,
            title: "New conversation",
            updatedAt: .now,
            messages: []
        )

        historyStore.insert(conversation)
        activeConversationID = id
        messages = []
        sessions[id] = makeSession()
        draft = ""
        clearSelectedPhoto()
        errorMessage = nil
        isInChat = true
        isResponding = true

        Task {
            do {
                guard let activeSession = sessions[id] else {
                    throw ChatError.missingSession
                }

                let response = try await activeSession.respond(
                    to: "Greet the artist warmly in one short sentence and invite them to ask about their art or share a picture."
                )
                guard activeConversationID == id else { return }
                messages.append(ChatMessage(role: .assistant, text: response.content))
                updateActiveConversation()
            } catch {
                errorMessage = "I couldn’t start the conversation just now. Please try again."
            }

            isResponding = false
        }
    }

    @MainActor
    private func openConversation(_ conversation: ChatConversation) {
        activeConversationID = conversation.id
        messages = conversation.messages
        draft = ""
        clearSelectedPhoto()
        if sessions[conversation.id] == nil {
            sessions[conversation.id] = makeSession(context: conversation.messages)
        }
        errorMessage = nil
        isInChat = true
    }

    private func deleteConversation(_ id: UUID) {
        withAnimation(.easeInOut(duration: 0.2)) {
            historyStore.delete(id: id)
        }
        sessions[id] = nil
    }

    private func makeSession(context: [ChatMessage] = []) -> LanguageModelSession {
        let priorConversation = context
            .map { message in
                let speaker = message.role == .user ? "Artist" : "Art buddy"
                let pictureNote = message.imageData == nil ? "" : " [picture attached]"
                return "\(speaker): \(message.text)\(pictureNote)"
            }
            .joined(separator: "\n")

        return LanguageModelSession(instructions: """
        You are Artin’s kind, beginner-friendly art coach. Give specific, encouraging feedback about drawings and visual art. Notice choices the artist made, explain one or two useful next steps in plain language, and never judge someone’s skill. When a picture is attached, discuss what is actually visible. Keep replies warm and concise.
        \(priorConversation.isEmpty ? "" : "\nEarlier chat context:\n\(priorConversation)")
        """)
    }

    private func updateActiveConversation() {
        guard let activeConversationID,
              let index = historyStore.conversations.firstIndex(where: { $0.id == activeConversationID }) else {
            return
        }

        var conversation = historyStore.conversations[index]
        conversation.messages = messages
        conversation.updatedAt = .now
        if conversation.title == "New conversation",
           let firstUserMessage = messages.first(where: { $0.role == .user }) {
            conversation.title = String(firstUserMessage.text.prefix(44))
        }
        historyStore.update(conversation)
    }

    @MainActor
    private func sendMessage() {
        let question = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        let image = selectedImageForModel
        let preview = selectedImagePreview

        guard canSend, isModelAvailable, let conversationID = activeConversationID else { return }

        let promptText = question.isEmpty
            ? "Please give me kind, specific feedback on this picture and one beginner-friendly idea I could try next."
            : question

        messages.append(ChatMessage(role: .user, text: promptText, image: preview))
        updateActiveConversation()
        draft = ""
        selectedPhoto = nil
        selectedImagePreview = nil
        selectedImageForModel = nil
        errorMessage = nil
        isResponding = true

        Task {
            do {
                guard let activeSession = sessions[conversationID] else {
                    throw ChatError.missingSession
                }

                let response = try await activeSession.respond {
                    if let image {
                        promptText
                        Attachment(image)
                    } else {
                        promptText
                    }
                }
                messages.append(ChatMessage(role: .assistant, text: response.content))
                updateActiveConversation()
            } catch {
                errorMessage = "I couldn’t get a reply just now. Please try again."
            }

            isResponding = false
        }
    }
}

private struct ChatConversation: Identifiable, Codable {
    let id: UUID
    var title: String
    var updatedAt: Date
    var messages: [ChatMessage]
}

private enum ChatError: Error {
    case missingSession
}

@MainActor
@Observable
private final class ChatHistoryStore {
    static let shared = ChatHistoryStore()

    private(set) var conversations: [ChatConversation] = []
    private let historyURL: URL

    private init() {
        let supportDirectory = FileManager.default.urls(
            for: .applicationSupportDirectory,
            in: .userDomainMask
        ).first ?? FileManager.default.temporaryDirectory
        let directory = supportDirectory.appendingPathComponent("ArtinChatHistory", isDirectory: true)
        historyURL = directory.appendingPathComponent("conversations.json")

        guard let data = try? Data(contentsOf: historyURL),
              let savedConversations = try? JSONDecoder().decode([ChatConversation].self, from: data) else {
            return
        }
        conversations = savedConversations.sorted { $0.updatedAt > $1.updatedAt }
    }

    func insert(_ conversation: ChatConversation) {
        conversations.insert(conversation, at: 0)
        save()
    }

    func update(_ conversation: ChatConversation) {
        guard let index = conversations.firstIndex(where: { $0.id == conversation.id }) else { return }
        conversations[index] = conversation
        conversations.sort { $0.updatedAt > $1.updatedAt }
        save()
    }

    func delete(id: UUID) {
        conversations.removeAll { $0.id == id }
        save()
    }

    private func save() {
        do {
            try FileManager.default.createDirectory(
                at: historyURL.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            let data = try JSONEncoder().encode(conversations)
            try data.write(to: historyURL, options: .atomic)
        } catch {
            // Keep the current session usable if local history can’t be written.
        }
    }
}

private struct ChatTypingBubble: View {
    @Environment(\.colorScheme) private var colorScheme
    @State private var activeDot = 0

    private var leaf: Color { ArtinTheme.leaf(colorScheme) }
    private var ink: Color { ArtinTheme.ink(colorScheme) }
    private var surface: Color { ArtinTheme.surface(colorScheme) }

    var body: some View {
        HStack(alignment: .bottom, spacing: 8) {
            Image(systemName: "sparkles")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(leaf)
                .frame(width: 27, height: 27)
                .background(ArtinTheme.leafSurface(colorScheme), in: Circle())
                .accessibilityHidden(true)

            HStack(spacing: 5) {
                ForEach(0..<3, id: \.self) { index in
                    Circle()
                        .fill(leaf)
                        .frame(width: 7, height: 7)
                        .scaleEffect(activeDot == index ? 1.15 : 0.72)
                        .opacity(activeDot == index ? 1 : 0.52)
                }
            }
            .padding(.horizontal, 15)
            .padding(.vertical, 15)
            .background(surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(ink.opacity(0.07), lineWidth: 1)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Artin art buddy is typing")

            Spacer(minLength: 34)
        }
        .task {
            while !Task.isCancelled {
                do {
                    try await Task.sleep(for: .milliseconds(260))
                } catch {
                    return
                }

                guard !Task.isCancelled else { return }
                withAnimation(.easeInOut(duration: 0.18)) {
                    activeDot = (activeDot + 1) % 3
                }
            }
        }
    }
}

private struct ChatThreadHeader: View {
    @Environment(\.colorScheme) private var colorScheme

    let conversationTitle: String
    let isResponding: Bool
    let onBack: () -> Void

    private var ink: Color { ArtinTheme.ink(colorScheme) }
    private var mutedInk: Color { ArtinTheme.mutedInk(colorScheme) }
    private var leaf: Color { ArtinTheme.leaf(colorScheme) }

    var body: some View {
        HStack(spacing: 11) {
            Button(action: onBack) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(ink)
                    .frame(width: 34, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .disabled(isResponding)
            .accessibilityLabel("Back to chat history")

            Image(systemName: "sparkles")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(leaf)
                .frame(width: 44, height: 44)
                .background(ArtinTheme.leafSurface(colorScheme), in: Circle())

            VStack(alignment: .leading, spacing: 3) {
                Text("Artin art buddy")
                    .font(.headline)
                    .foregroundStyle(ink)

                Text(conversationTitle)
                    .font(.caption)
                    .foregroundStyle(mutedInk)
                    .lineLimit(1)
            }

            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 9)
        .padding(.vertical, 8)
        .background(ArtinTheme.surface(colorScheme), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(ink.opacity(0.06), lineWidth: 1)
        }
    }
}

private struct ChatHistoryRow: View {
    @Environment(\.colorScheme) private var colorScheme

    let conversation: ChatConversation

    private var ink: Color { ArtinTheme.ink(colorScheme) }
    private var mutedInk: Color { ArtinTheme.mutedInk(colorScheme) }
    private var leaf: Color { ArtinTheme.leaf(colorScheme) }
    private var surface: Color { ArtinTheme.surface(colorScheme) }

    private var previewText: String {
        conversation.messages.last?.text ?? "A conversation about your art"
    }

    var body: some View {
        HStack(spacing: 13) {
            Image(systemName: "sparkles")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(leaf)
                .frame(width: 42, height: 42)
                .background(ArtinTheme.leafSurface(colorScheme), in: Circle())
                .overlay {
                    Circle().stroke(leaf.opacity(0.15), lineWidth: 1)
                }

            VStack(alignment: .leading, spacing: 4) {
                Text(conversation.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(ink)
                    .lineLimit(1)

                Text(previewText)
                    .font(.caption)
                    .foregroundStyle(mutedInk)
                    .lineLimit(1)
            }

            Spacer(minLength: 4)

            VStack(alignment: .trailing, spacing: 5) {
                Text(conversation.updatedAt, format: .dateTime.month(.abbreviated).day())
                    .font(.caption2)
                    .foregroundStyle(mutedInk)

                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(mutedInk)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 11)
        .background(surface.opacity(colorScheme == .dark ? 0.72 : 0.72), in: RoundedRectangle(cornerRadius: 17, style: .continuous))
        .contentShape(RoundedRectangle(cornerRadius: 17, style: .continuous))
    }
}

private struct ChatMessage: Identifiable, Codable {
    enum Role: String, Codable {
        case user
        case assistant
    }

    let id: UUID
    let role: Role
    let text: String
    let imageData: Data?

    var image: UIImage? {
        imageData.flatMap(UIImage.init(data:))
    }

    init(id: UUID = UUID(), role: Role, text: String, image: UIImage? = nil) {
        self.id = id
        self.role = role
        self.text = text
        imageData = image?.jpegData(compressionQuality: 0.72)
    }
}

private struct ChatMessageBubble: View {
    @Environment(\.colorScheme) private var colorScheme

    let message: ChatMessage

    private var isUser: Bool { message.role == .user }
    private var ink: Color { ArtinTheme.ink(colorScheme) }
    private var surface: Color { ArtinTheme.surface(colorScheme) }
    private var leaf: Color { ArtinTheme.leaf(colorScheme) }

    var body: some View {
        HStack(alignment: .bottom, spacing: 8) {
            if isUser {
                Spacer(minLength: 44)
            } else {
                Image(systemName: "sparkles")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(leaf)
                    .frame(width: 27, height: 27)
                    .background(ArtinTheme.leafSurface(colorScheme), in: Circle())
                    .accessibilityHidden(true)
            }

            VStack(alignment: .leading, spacing: 9) {
                if let image = message.image {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                        .frame(maxHeight: 190)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                }

                Text(message.text)
                    .font(.body)
                    .foregroundStyle(isUser ? .white : ink)
                    .fixedSize(horizontal: false, vertical: true)
                    .textSelection(.enabled)
            }
            .padding(.horizontal, 15)
            .padding(.vertical, 12)
            .frame(maxWidth: 320, alignment: .leading)
            .background {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(isUser ? AnyShapeStyle(LinearGradient(
                        colors: [leaf.opacity(0.88), leaf],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )) : AnyShapeStyle(surface))
            }
            .overlay {
                if !isUser {
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .stroke(ink.opacity(0.07), lineWidth: 1)
                }
            }

            if !isUser {
                Spacer(minLength: 34)
            }
        }
        .frame(maxWidth: .infinity, alignment: isUser ? .trailing : .leading)
    }
}

#Preview {
    NavigationStack {
        AIChatBot()
    }
}
