import AVFoundation
import SwiftUI
import UIKit

struct OnBoarding: View {
    @State private var player: AVPlayer?
    @State private var hasVideoEnded = false
    @State private var isShowingOnboarding = false
    @State private var endObserver: NSObjectProtocol?

    var body: some View {
        ZStack {
            if isShowingOnboarding {
                OnboardingCarousel()
                    .transition(.move(edge: .trailing).combined(with: .opacity))
            } else {
                introScreen
                    .transition(.opacity)
            }
        }
        .ignoresSafeArea()
        .task {
            if let player {
                if !hasVideoEnded {
                    player.play()
                }
                return
            }

            guard let videoURL = Bundle.main.url(forResource: "ArtinAnimation", withExtension: "mp4") else {
                return
            }

            let item = AVPlayerItem(url: videoURL)
            endObserver = NotificationCenter.default.addObserver(
                forName: .AVPlayerItemDidPlayToEndTime,
                object: item,
                queue: .main
            ) { _ in
                withAnimation(.easeInOut(duration: 0.8)) {
                    hasVideoEnded = true
                }
            }

            let videoPlayer = AVPlayer(playerItem: item)
            videoPlayer.actionAtItemEnd = .pause
            player = videoPlayer
            videoPlayer.play()
        }
        .onDisappear {
            player?.pause()
            if let endObserver {
                NotificationCenter.default.removeObserver(endObserver)
                self.endObserver = nil
            }
        }
    }

    private var introScreen: some View {
        GeometryReader { geometry in
            ZStack {
                Color.black

                if let player {
                    OnBoardingVideoView(player: player)
                        .scaleEffect(1.08)
                        .offset(y: -24)
                }

                LinearGradient(
                    colors: [
                        Color(red: 0.075, green: 0.085, blue: 0.11),
                        Color(red: 0.025, green: 0.03, blue: 0.045),
                        Color(red: 0.035, green: 0.055, blue: 0.09)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .blendMode(.screen)
                .allowsHitTesting(false)

                RadialGradient(
                    colors: [Color.blue.opacity(0.12), .clear],
                    center: .bottomTrailing,
                    startRadius: 20,
                    endRadius: geometry.size.width * 1.1
                )
                .blendMode(.screen)
                .allowsHitTesting(false)

                if hasVideoEnded {
                    VStack(spacing: 12) {
                        Text("Welcome to Artin")
                            .font(.system(size: 26, weight: .semibold, design: .rounded))
                            .foregroundStyle(.white)

                        Text("Discover, curate, and share visual craft")
                            .font(.system(size: 16, weight: .regular, design: .rounded))
                            .foregroundStyle(.white.opacity(0.64))
                    }
                    .multilineTextAlignment(.center)
                    .shadow(color: .black.opacity(0.35), radius: 8, y: 2)
                    .position(
                        x: geometry.size.width / 2,
                        y: geometry.size.height * 0.70 - 24
                    )
                    .transition(.opacity)
                    .allowsHitTesting(false)

                    HStack(spacing: 10) {
                        Circle()
                            .fill(Color(red: 0.58, green: 0.75, blue: 1))
                        Circle()
                            .fill(.white.opacity(0.22))
                        Circle()
                            .fill(.white.opacity(0.22))
                    }
                    .frame(width: 42, height: 8)
                    .position(
                        x: geometry.size.width / 2,
                        y: geometry.size.height * 0.855 - 12
                    )
                    .accessibilityLabel("Page 1 of 3")
                    .transition(.opacity)

                    Button {
                        withAnimation(.spring(response: 0.55, dampingFraction: 0.9)) {
                            isShowingOnboarding = true
                        }
                    } label: {
                        Text("Next")
                            .font(.system(size: 18, weight: .semibold, design: .rounded))
                            .frame(maxWidth: .infinity)
                            .frame(height: 64)
                    }
                    .buttonStyle(.glassProminent)
                    .tint(.blue)
                    .accessibilityLabel("Next")
                    .frame(width: max(0, geometry.size.width - 40), height: 64)
                    .position(
                        x: geometry.size.width / 2,
                        y: geometry.size.height - max(geometry.safeAreaInsets.bottom, 24) - 52
                    )
                    .transition(.opacity)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

private struct OnboardingCarousel: View {
    @State private var pageIndex = 0

    private let pages = [
        OnboardingPageContent(
            title: "Get.Things.Done.",
            description: "All your tasks, priorities, and goals in one place."
        ),
        OnboardingPageContent(
            title: "Stay.On.Track.",
            description: "Keep your plans, priorities, and progress easy to see."
        ),
        OnboardingPageContent(
            title: "Make.It.Happen.",
            description: "Bring your ideas together and move toward what matters."
        )
    ]

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .bottom) {
                OnboardingTaskBackdrop()
                    .ignoresSafeArea()

                OnboardingPageCard(
                    page: pages[pageIndex],
                    pageIndex: pageIndex,
                    pageCount: pages.count,
                    safeAreaBottom: geometry.safeAreaInsets.bottom,
                    onNext: advancePage
                )
                .frame(height: geometry.size.height * 0.39)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .ignoresSafeArea()
    }

    private func advancePage() {
        guard pageIndex < pages.count - 1 else { return }
        withAnimation(.spring(response: 0.48, dampingFraction: 0.9)) {
            pageIndex += 1
        }
    }
}

private struct OnboardingPageContent {
    let title: String
    let description: String
}

private struct OnboardingPageCard: View {
    let page: OnboardingPageContent
    let pageIndex: Int
    let pageCount: Int
    let safeAreaBottom: CGFloat
    let onNext: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            OnboardingPageCopy(page: page)
                .id(pageIndex)
                .transition(
                    .asymmetric(
                        insertion: .move(edge: .trailing).combined(with: .opacity),
                        removal: .move(edge: .leading).combined(with: .opacity)
                    )
                )

            Spacer(minLength: 12)

            HStack(spacing: 0) {
                OnboardingPageIndicator(pageIndex: pageIndex, pageCount: pageCount)

                Spacer()

                Button(action: onNext) {
                    Image(systemName: "arrow.up.right")
                        .font(.system(size: 32, weight: .regular))
                        .foregroundStyle(.white)
                        .frame(width: 72, height: 72)
                        .background(Color(red: 0.16, green: 0.43, blue: 0.9), in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Next")
            }
            .padding(.bottom, max(safeAreaBottom, 34) + 60)
        }
        .padding(.horizontal, 20)
        .padding(.top, 72)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background {
            UnevenRoundedRectangle(
                topLeadingRadius: 22,
                bottomLeadingRadius: 0,
                bottomTrailingRadius: 0,
                topTrailingRadius: 22,
                style: .continuous
            )
            .fill(Color(red: 0.075, green: 0.085, blue: 0.11))
        }
        .overlay {
            UnevenRoundedRectangle(
                topLeadingRadius: 22,
                bottomLeadingRadius: 0,
                bottomTrailingRadius: 0,
                topTrailingRadius: 22,
                style: .continuous
            )
            .stroke(.white.opacity(0.08), lineWidth: 1)
        }
        .clipped()
    }
}

private struct OnboardingPageCopy: View {
    let page: OnboardingPageContent

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(page.title)
                .font(.system(size: 24, weight: .bold))
                .foregroundStyle(.white)

            Text(page.description)
                .font(.system(size: 17, weight: .regular))
                .foregroundStyle(.white.opacity(0.72))
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

private struct OnboardingPageIndicator: View {
    let pageIndex: Int
    let pageCount: Int

    var body: some View {
        HStack(spacing: 5) {
            ForEach(0..<pageCount, id: \.self) { index in
                Capsule()
                    .fill(index == pageIndex ? Color.blue : Color.white.opacity(0.24))
                    .frame(width: index == pageIndex ? 28 : 12, height: 7)
                    .animation(.easeInOut(duration: 0.2), value: pageIndex)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Page \(pageIndex + 1) of \(pageCount)")
    }
}

private struct OnboardingTaskBackdrop: View {
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                LinearGradient(
                    colors: [
                        Color(red: 0.035, green: 0.055, blue: 0.09),
                        Color(red: 0.07, green: 0.12, blue: 0.2),
                        Color(red: 0.025, green: 0.035, blue: 0.06)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )

                RadialGradient(
                    colors: [Color.blue.opacity(0.2), .clear],
                    center: .center,
                    startRadius: 10,
                    endRadius: geometry.size.width * 0.85
                )

                VStack(spacing: 14) {
                    OnboardingTaskPillRow(labels: ["Design", "Work", "Tasks", "Priority"], offset: -58)
                    OnboardingTaskPillRow(labels: ["Fitness", "Research", "User survey"], offset: 16)
                    OnboardingTaskPillRow(labels: ["Health", "Fitness", "Shopping", "Review"], offset: -35)
                }
                .position(x: geometry.size.width / 2, y: geometry.size.height * 0.35)
                .clipped()
            }
        }
    }
}

private struct OnboardingTaskPillRow: View {
    let labels: [String]
    let offset: CGFloat

    var body: some View {
        HStack(spacing: 12) {
            ForEach(labels, id: \.self) { label in
                Text(label)
                    .font(.system(size: 17, weight: .medium))
                    .foregroundStyle(.white.opacity(0.9))
                    .padding(.horizontal, 21)
                    .padding(.vertical, 11)
                    .background(Color.white.opacity(0.1), in: Capsule())
                    .overlay {
                        Capsule().stroke(.white.opacity(0.12), lineWidth: 1)
                    }
            }
        }
        .fixedSize()
        .offset(x: offset)
    }
}

private struct OnBoardingVideoView: UIViewRepresentable {
    let player: AVPlayer

    func makeUIView(context: Context) -> PlayerLayerView {
        let view = PlayerLayerView()
        view.playerLayer.videoGravity = .resizeAspectFill
        view.playerLayer.player = player
        view.isUserInteractionEnabled = false
        return view
    }

    func updateUIView(_ uiView: PlayerLayerView, context: Context) {
        uiView.playerLayer.player = player
    }
}

private final class PlayerLayerView: UIView {
    override class var layerClass: AnyClass {
        AVPlayerLayer.self
    }

    var playerLayer: AVPlayerLayer {
        layer as! AVPlayerLayer
    }
}

#Preview {
    OnBoarding()
}
