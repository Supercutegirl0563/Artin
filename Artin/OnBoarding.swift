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

                if hasVideoEnded {
                    Text("Welcome to Artin")
                        .font(.system(size: 26, weight: .medium, design: .rounded))
                        .foregroundStyle(.white)
                        .shadow(color: .black.opacity(0.35), radius: 8, y: 2)
                        .position(
                            x: geometry.size.width / 2,
                            y: geometry.size.height * 0.68 - 24
                        )
                        .transition(.opacity)
                        .allowsHitTesting(false)

                    Button {
                        withAnimation(.spring(response: 0.55, dampingFraction: 0.9)) {
                            isShowingOnboarding = true
                        }
                    } label: {
                        Text("Next")
                            .font(.system(size: 18, weight: .semibold, design: .rounded))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 64)
                            .contentShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .glassEffect(.regular.tint(.blue).interactive(), in: Capsule())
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
                        .background(.black, in: Circle())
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
            .fill(.white)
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
                .foregroundStyle(.black)

            Text(page.description)
                .font(.system(size: 17, weight: .regular))
                .foregroundStyle(Color(white: 0.28))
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
                    .fill(index == pageIndex ? Color(white: 0.5) : Color(white: 0.82))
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
                        Color(red: 0.83, green: 0.92, blue: 0.99),
                        Color(red: 0.66, green: 0.83, blue: 0.98),
                        Color(red: 0.79, green: 0.90, blue: 0.99)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )

                RadialGradient(
                    colors: [.white.opacity(0.42), .clear],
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
                    .foregroundStyle(Color(white: 0.36))
                    .padding(.horizontal, 21)
                    .padding(.vertical, 11)
                    .background(.white.opacity(0.86), in: Capsule())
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
