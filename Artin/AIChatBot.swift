import FoundationModels
import PhotosUI
import SwiftUI
import UIKit

struct AIChatBot: View {
    @Environment(\.colorScheme) private var colorScheme
    @State private var messages: [ChatMessage] = [
        ChatMessage(
            role: .assistant,
            text: "Hi! I’m your art buddy. Ask me about a drawing, or add a picture and I’ll share a few kind, practical ideas."
        )
    ]
    @State private var draft = ""
    @State private var selectedPhoto: PhotosPickerItem?
    @State private var selectedImagePreview: UIImage?
    @State private var selectedImageForModel: CGImage?
    @State private var isResponding = false
    @State private var isLoadingPhoto = false
    @State private var errorMessage: String?
    @State private var session: LanguageModelSession?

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

    var body: some View {
        ZStack {
            paper.ignoresSafeArea()

            if isModelAvailable {
                chatView
            } else {
                unavailableView
            }
        }
        .navigationTitle("Artin art buddy")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
        .task(id: selectedPhoto) {
            await loadSelectedPhoto()
        }
    }

    private var chatView: some View {
        VStack(spacing: 0) {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 14) {
                    ForEach(messages) { message in
                        ChatMessageBubble(message: message)
                    }

                    if isResponding {
                        HStack(spacing: 9) {
                            ProgressView()
                                .tint(leaf)
                            Text("Thinking of a few ideas…")
                                .font(.caption)
                                .foregroundStyle(mutedInk)
                        }
                        .padding(.horizontal, 15)
                        .padding(.vertical, 12)
                        .background(surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    }

                    if let errorMessage {
                        Text(errorMessage)
                            .font(.caption)
                            .foregroundStyle(.red)
                            .padding(.horizontal, 4)
                    }
                }
                .padding(.horizontal, 18)
                .padding(.top, 18)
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

            HStack(alignment: .bottom, spacing: 10) {
                PhotosPicker(selection: $selectedPhoto, matching: .images, photoLibrary: .shared()) {
                    Image(systemName: "plus")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(leaf)
                        .frame(width: 42, height: 42)
                        .background(ArtinTheme.leafSurface(colorScheme), in: Circle())
                }
                .disabled(isResponding || isLoadingPhoto)
                .accessibilityLabel("Add a picture")

                TextField("Ask about your art…", text: $draft, axis: .vertical)
                    .font(.body)
                    .lineLimit(1...4)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 11)
                    .foregroundStyle(ink)
                    .background(surface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .stroke(ink.opacity(0.08), lineWidth: 1)
                    }
                    .disabled(isResponding)

                Button(action: sendMessage) {
                    Image(systemName: isLoadingPhoto ? "hourglass" : "arrow.up")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 42, height: 42)
                        .background(canSend ? leaf : leaf.opacity(0.45), in: Circle())
                }
                .buttonStyle(.plain)
                .disabled(!canSend)
                .accessibilityLabel("Send message")
            }
        }
        .padding(.horizontal, 14)
        .padding(.top, 12)
        .padding(.bottom, 10)
        .background {
            surface
                .ignoresSafeArea(edges: .bottom)
                .overlay(alignment: .top) {
                    Rectangle()
                        .fill(ink.opacity(0.07))
                        .frame(height: 1)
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
    private func sendMessage() {
        let question = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        let image = selectedImageForModel
        let preview = selectedImagePreview

        guard canSend, isModelAvailable else { return }

        let promptText = question.isEmpty
            ? "Please give me kind, specific feedback on this picture and one beginner-friendly idea I could try next."
            : question

        messages.append(
            ChatMessage(
                role: .user,
                text: promptText,
                image: preview
            )
        )
        draft = ""
        selectedPhoto = nil
        selectedImagePreview = nil
        selectedImageForModel = nil
        errorMessage = nil
        isResponding = true

        Task {
            do {
                let activeSession: LanguageModelSession
                if let session {
                    activeSession = session
                } else {
                    let newSession = LanguageModelSession(instructions: """
                    You are Artin’s kind, beginner-friendly art coach. Give specific, encouraging feedback                     about drawings and visual art. Notice choices the artist made, explain one or two useful                     next steps in plain language, and never judge someone’s skill. When a picture is attached,                     discuss what is actually visible. Keep replies warm and concise.
                    """)
                    session = newSession
                    activeSession = newSession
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
            } catch {
                errorMessage = "I couldn’t get a reply just now. Please try again."
            }

            isResponding = false
        }
    }
}

private struct ChatMessage: Identifiable {
    enum Role {
        case user
        case assistant
    }

    let id = UUID()
    let role: Role
    let text: String
    var image: UIImage? = nil
}

private struct ChatMessageBubble: View {
    @Environment(\.colorScheme) private var colorScheme

    let message: ChatMessage

    private var isUser: Bool { message.role == .user }
    private var ink: Color { ArtinTheme.ink(colorScheme) }
    private var surface: Color { ArtinTheme.surface(colorScheme) }
    private var leaf: Color { ArtinTheme.leaf(colorScheme) }

    var body: some View {
        HStack {
            if isUser { Spacer(minLength: 38) }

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
            .padding(14)
            .background(
                isUser ? leaf : surface,
                in: RoundedRectangle(cornerRadius: 20, style: .continuous)
            )
            .overlay {
                if !isUser {
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .stroke(ink.opacity(0.06), lineWidth: 1)
                }
            }

            if !isUser { Spacer(minLength: 38) }
        }
        .frame(maxWidth: .infinity)
    }
}

#Preview {
    NavigationStack {
        AIChatBot()
    }
}
