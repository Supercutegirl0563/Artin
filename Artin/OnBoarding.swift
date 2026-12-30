import AVFoundation
import SwiftUI
import UIKit

struct OnBoarding: View {
    private let introButtonTitle = "Next"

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
                        Text("Welcome to your creative space")
                            .font(.system(size: 26, weight: .semibold, design: .rounded))
                            .foregroundStyle(Color(red: 0.97, green: 0.96, blue: 0.94))

                        Text("Art doesn't have to be perfect")
                            .font(.system(size: 16, weight: .regular, design: .rounded))
                            .foregroundStyle(Color(red: 0.97, green: 0.96, blue: 0.94).opacity(0.72))
                    }
                    .multilineTextAlignment(.center)
                    .shadow(color: .black.opacity(0.35), radius: 8, y: 2)
                    .position(
                        x: geometry.size.width / 2,
                        y: geometry.size.height * 0.70 - 24
                    )
                    .transition(.opacity)
                    .allowsHitTesting(false)

                    Button {
                        withAnimation(.spring(response: 0.55, dampingFraction: 0.9)) {
                            isShowingOnboarding = true
                        }
                    } label: {
                        Text(introButtonTitle)
                            .font(.system(size: 22, weight: .semibold, design: .rounded))
                            .frame(maxWidth: .infinity)
                            .frame(height: 56)
                    }
                    .buttonStyle(.glassProminent)
                    .tint(Color(red: 0.37, green: 0.56, blue: 0.48))
                    .accessibilityLabel(introButtonTitle)
                    .frame(width: max(0, geometry.size.width - 40), height: 56)
                    .position(
                        x: geometry.size.width / 2,
                        y: geometry.size.height - max(geometry.safeAreaInsets.bottom, 24) - 48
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
            title: "Doodle Away",
            description: "No one will judge. It is only your imagination from stopping you",
            buttonTitle: "Let's get creative"
        ),
        OnboardingPageContent(
            title: "Your art, together",
            description: "Save your sketches and postcards in one little journal.",
            buttonTitle: "Next up"
        ),
        OnboardingPageContent(
            title: "Tools for every doodle",
            description: "Choose a brush, pick a color, and make each sketch your own.",
            buttonTitle: "Start creating"
        )
    ]

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .bottom) {
                OnboardingTaskBackdrop(pageIndex: pageIndex)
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
    let buttonTitle: String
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

            VStack(spacing: 18) {
                OnboardingPageIndicator(pageIndex: pageIndex, pageCount: pageCount)

                Button(action: onNext) {
                    Text(page.buttonTitle)
                        .font(.system(size: 22, weight: .semibold, design: .rounded))
                        .frame(maxWidth: .infinity)
                        .frame(height: 56)
                }
                .buttonStyle(.glassProminent)
                .tint(Color(red: 0.37, green: 0.56, blue: 0.48))
                .accessibilityLabel(page.buttonTitle)
                .frame(maxWidth: .infinity, minHeight: 56, maxHeight: 56)
            }
            .padding(.bottom, max(safeAreaBottom, 34) + 20)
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
            .fill(Color(red: 0.97, green: 0.96, blue: 0.94))
        }
        .overlay {
            UnevenRoundedRectangle(
                topLeadingRadius: 22,
                bottomLeadingRadius: 0,
                bottomTrailingRadius: 0,
                topTrailingRadius: 22,
                style: .continuous
            )
            .stroke(Color(red: 0.30, green: 0.34, blue: 0.31).opacity(0.08), lineWidth: 1)
        }
        .clipped()
    }
}

private struct OnboardingPageCopy: View {
    let page: OnboardingPageContent

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(page.title)
                .font(.system(size: 26, weight: .bold, design: .rounded))
                .foregroundStyle(Color(red: 0.30, green: 0.34, blue: 0.31))

            Text(page.description)
                .font(.system(size: 17, weight: .regular))
                .foregroundStyle(Color(red: 0.48, green: 0.50, blue: 0.47))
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
                    .fill(index == pageIndex ? Color(red: 0.37, green: 0.56, blue: 0.48) : Color(red: 0.30, green: 0.34, blue: 0.31).opacity(0.18))
                    .frame(width: index == pageIndex ? 28 : 12, height: 7)
                    .animation(.easeInOut(duration: 0.2), value: pageIndex)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Page \(pageIndex + 1) of \(pageCount)")
    }
}

private struct OnboardingTaskBackdrop: View {
    let pageIndex: Int

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                LinearGradient(
                    colors: [
                        Color(red: 0.98, green: 0.97, blue: 0.95),
                        Color(red: 0.94, green: 0.95, blue: 0.90),
                        Color(red: 0.97, green: 0.96, blue: 0.94)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )

                RadialGradient(
                    colors: [Color(red: 0.76, green: 0.84, blue: 0.72).opacity(0.32), .clear],
                    center: .center,
                    startRadius: 10,
                    endRadius: geometry.size.width * 0.85
                )

                if pageIndex == 0 {
                    ChildlikeHouseDrawing()
                        .frame(width: min(geometry.size.width * 0.78, 360), height: geometry.size.height * 0.34)
                        .position(x: geometry.size.width / 2, y: geometry.size.height * 0.35)
                } else if pageIndex == 1 {
                    JournalShowcaseDrawing()
                        .frame(width: min(geometry.size.width * 0.78, 360), height: geometry.size.height * 0.34)
                        .position(x: geometry.size.width / 2, y: geometry.size.height * 0.35)
                } else {
                    DynamicIslandTest(isDrawingEnabled: false, isToolboxPreview: true)
                        .ignoresSafeArea()
                }
            }
        }
    }
}

private struct ChildlikeHouseDrawing: View {
    @State private var animationStartDate = Date.now
    @State private var isDrawing = false

    private let strokeCount = 26
    private let animationDuration = 5.8

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 30, paused: !isDrawing)) { timeline in
            let elapsed = timeline.date.timeIntervalSince(animationStartDate)
            let drawingProgress = min(max(elapsed / animationDuration, 0), 1) * Double(strokeCount)

            ZStack {
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(.white)

                Canvas { context, size in
                    let paths = houseStrokes(in: size)
                    let colors: [Color] = [
                        Color(red: 0.98, green: 0.48, blue: 0.40),
                        Color(red: 0.98, green: 0.56, blue: 0.40),
                        Color(red: 0.96, green: 0.70, blue: 0.36),
                        Color(red: 0.98, green: 0.79, blue: 0.40),
                        Color(red: 0.98, green: 0.76, blue: 0.38),
                        Color(red: 0.98, green: 0.82, blue: 0.46),
                        Color(red: 0.96, green: 0.52, blue: 0.40),
                        Color(red: 0.97, green: 0.64, blue: 0.38),
                        Color(red: 0.42, green: 0.72, blue: 0.98),
                        Color(red: 0.48, green: 0.76, blue: 0.98),
                        Color(red: 0.43, green: 0.68, blue: 1.0),
                        Color(red: 0.99, green: 0.79, blue: 0.35),
                        Color(red: 0.99, green: 0.79, blue: 0.35),
                        Color(red: 0.98, green: 0.48, blue: 0.40),
                        Color(red: 0.98, green: 0.78, blue: 0.40),
                        Color(red: 0.42, green: 0.72, blue: 0.98),
                        Color(red: 0.43, green: 0.78, blue: 0.66),
                        Color(red: 0.43, green: 0.78, blue: 0.66),
                        Color(red: 0.96, green: 0.48, blue: 0.52),
                        Color(red: 0.43, green: 0.78, blue: 0.66),
                        Color(red: 0.99, green: 0.79, blue: 0.35),
                        Color(red: 0.43, green: 0.72, blue: 0.98),
                        Color(red: 0.43, green: 0.78, blue: 0.66),
                        Color(red: 0.43, green: 0.78, blue: 0.66),
                        Color(red: 0.96, green: 0.48, blue: 0.52),
                        Color(red: 0.43, green: 0.72, blue: 0.98)
                    ]
                    let lineWidth = max(3, size.width * 0.014)

                    for (index, path) in paths.enumerated() {
                        let strokeProgress = min(max(drawingProgress - Double(index), 0), 1)
                        guard strokeProgress > 0 else { continue }

                        let partialPath = path.trimmedPath(from: 0, to: strokeProgress)
                        var crayonEdge = partialPath
                        crayonEdge = crayonEdge.applying(CGAffineTransform(translationX: 0.7, y: -0.45))
                        context.stroke(
                            partialPath,
                            with: .color(colors[index].opacity(0.24)),
                            style: StrokeStyle(lineWidth: lineWidth * 1.7, lineCap: .round, lineJoin: .round)
                        )
                        context.stroke(
                            crayonEdge,
                            with: .color(colors[index].opacity(0.42)),
                            style: StrokeStyle(lineWidth: lineWidth * 1.2, lineCap: .round, lineJoin: .round)
                        )
                        context.stroke(
                            partialPath,
                            with: .color(colors[index].opacity(0.88)),
                            style: StrokeStyle(lineWidth: lineWidth * 0.8, lineCap: .round, lineJoin: .round)
                        )
                    }
                }
                .padding(14)
            }
            .overlay {
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .stroke(Color(red: 0.30, green: 0.34, blue: 0.31).opacity(0.10), lineWidth: 1)
            }
        }
        .shadow(color: .black.opacity(0.24), radius: 16, y: 8)
        .accessibilityLabel("A childlike house drawing being sketched on a black canvas")
        .task {
            animationStartDate = .now
            isDrawing = true
            do {
                try await Task.sleep(nanoseconds: UInt64(animationDuration * 1_000_000_000))
            } catch {
                return
            }
            isDrawing = false
        }
    }

    private func houseStrokes(in size: CGSize) -> [Path] {
        func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: size.width * x, y: size.height * y)
        }

        func line(_ coordinates: [(CGFloat, CGFloat)]) -> Path {
            var path = Path()
            guard let first = coordinates.first else { return path }
            path.move(to: point(first.0, first.1))
            for coordinate in coordinates.dropFirst() {
                path.addLine(to: point(coordinate.0, coordinate.1))
            }
            return path
        }

        var door = Path()
        door.move(to: point(0.42, 0.84))
        door.addLine(to: point(0.42, 0.68))
        door.addQuadCurve(to: point(0.58, 0.68), control: point(0.50, 0.59))
        door.addLine(to: point(0.58, 0.84))

        var leftWindow = Path()
        leftWindow.move(to: point(0.29, 0.55))
        leftWindow.addLine(to: point(0.40, 0.55))
        leftWindow.addLine(to: point(0.40, 0.65))
        leftWindow.addLine(to: point(0.29, 0.64))
        leftWindow.closeSubpath()
        leftWindow.move(to: point(0.345, 0.55))
        leftWindow.addLine(to: point(0.345, 0.645))
        leftWindow.move(to: point(0.29, 0.60))
        leftWindow.addLine(to: point(0.40, 0.60))

        var rightWindow = Path()
        rightWindow.move(to: point(0.62, 0.55))
        rightWindow.addLine(to: point(0.71, 0.55))
        rightWindow.addLine(to: point(0.71, 0.64))
        rightWindow.addLine(to: point(0.62, 0.65))
        rightWindow.closeSubpath()
        rightWindow.move(to: point(0.665, 0.55))
        rightWindow.addLine(to: point(0.665, 0.645))
        rightWindow.move(to: point(0.62, 0.60))
        rightWindow.addLine(to: point(0.71, 0.60))

        var sun = Path()
        sun.addEllipse(in: CGRect(x: size.width * 0.06, y: size.height * 0.12, width: size.width * 0.09, height: size.width * 0.09))

        var sunRays = Path()
        sunRays.move(to: point(0.105, 0.08))
        sunRays.addLine(to: point(0.105, 0.045))
        sunRays.move(to: point(0.045, 0.165))
        sunRays.addLine(to: point(0.018, 0.165))
        sunRays.move(to: point(0.165, 0.165))
        sunRays.addLine(to: point(0.19, 0.15))
        sunRays.move(to: point(0.055, 0.095))
        sunRays.addLine(to: point(0.035, 0.075))

        let roofMarks = line([
            (0.25, 0.39), (0.29, 0.36), (0.33, 0.34),
            (0.39, 0.28), (0.43, 0.25), (0.51, 0.24),
            (0.59, 0.31), (0.64, 0.35), (0.69, 0.39)
        ])
        let wallCrayon = line([
            (0.28, 0.70), (0.32, 0.72), (0.36, 0.70),
            (0.64, 0.71), (0.68, 0.73), (0.72, 0.70)
        ])

        var knob = Path()
        knob.addEllipse(in: CGRect(x: size.width * 0.555, y: size.height * 0.755, width: size.width * 0.014, height: size.width * 0.014))

        let smoke = line([(0.75, 0.16), (0.79, 0.12), (0.83, 0.15), (0.80, 0.18), (0.77, 0.16)])
        let leftStem = line([(0.12, 0.84), (0.13, 0.78), (0.14, 0.74)])
        var leftFlower = Path()
        leftFlower.addEllipse(in: CGRect(x: size.width * 0.115, y: size.height * 0.70, width: size.width * 0.045, height: size.width * 0.045))
        leftFlower.addEllipse(in: CGRect(x: size.width * 0.105, y: size.height * 0.715, width: size.width * 0.045, height: size.width * 0.045))
        leftFlower.addEllipse(in: CGRect(x: size.width * 0.125, y: size.height * 0.715, width: size.width * 0.045, height: size.width * 0.045))
        leftFlower.addEllipse(in: CGRect(x: size.width * 0.118, y: size.height * 0.714, width: size.width * 0.022, height: size.width * 0.022))

        let rightStem = line([(0.86, 0.87), (0.87, 0.81), (0.85, 0.76)])
        var rightFlower = Path()
        rightFlower.addEllipse(in: CGRect(x: size.width * 0.835, y: size.height * 0.72, width: size.width * 0.05, height: size.width * 0.05))
        rightFlower.addEllipse(in: CGRect(x: size.width * 0.82, y: size.height * 0.735, width: size.width * 0.05, height: size.width * 0.05))
        rightFlower.addEllipse(in: CGRect(x: size.width * 0.85, y: size.height * 0.735, width: size.width * 0.05, height: size.width * 0.05))
        rightFlower.addEllipse(in: CGRect(x: size.width * 0.84, y: size.height * 0.738, width: size.width * 0.022, height: size.width * 0.022))

        var cloud = Path()
        cloud.move(to: point(0.77, 0.31))
        cloud.addQuadCurve(to: point(0.81, 0.27), control: point(0.77, 0.25))
        cloud.addQuadCurve(to: point(0.87, 0.29), control: point(0.86, 0.25))
        cloud.addQuadCurve(to: point(0.90, 0.33), control: point(0.92, 0.29))
        cloud.addLine(to: point(0.77, 0.33))

        let leftGrass = line([(0.16, 0.90), (0.14, 0.86), (0.12, 0.85), (0.17, 0.88), (0.19, 0.84)])
        let rightGrass = line([(0.82, 0.90), (0.80, 0.86), (0.78, 0.85), (0.84, 0.88), (0.87, 0.84)])
        let heart = line([(0.34, 0.38), (0.32, 0.36), (0.30, 0.37), (0.31, 0.40), (0.34, 0.42), (0.37, 0.40), (0.38, 0.37), (0.36, 0.36), (0.34, 0.38)])
        let skyMarks = line([(0.91, 0.18), (0.92, 0.16), (0.93, 0.18), (0.95, 0.19), (0.93, 0.20), (0.92, 0.22)])

        return [
            line([(0.14, 0.48), (0.22, 0.42), (0.48, 0.18)]),
            line([(0.48, 0.18), (0.61, 0.30), (0.86, 0.49)]),
            line([(0.18, 0.49), (0.33, 0.48), (0.50, 0.50), (0.68, 0.48), (0.83, 0.49)]),
            line([(0.23, 0.48), (0.22, 0.59), (0.24, 0.71), (0.23, 0.84)]),
            line([(0.23, 0.84), (0.38, 0.83), (0.54, 0.85), (0.77, 0.83)]),
            line([(0.77, 0.83), (0.78, 0.69), (0.76, 0.54), (0.78, 0.47)]),
            line([(0.67, 0.39), (0.67, 0.23), (0.77, 0.22), (0.78, 0.43)]),
            door,
            leftWindow,
            rightWindow,
            line([(0.08, 0.88), (0.25, 0.87), (0.39, 0.89), (0.57, 0.87), (0.73, 0.89), (0.91, 0.87)]),
            sun,
            sunRays,
            roofMarks,
            wallCrayon,
            knob,
            smoke,
            leftStem,
            leftFlower,
            rightStem,
            rightFlower,
            cloud,
            leftGrass,
            rightGrass,
            heart,
            skyMarks
        ]
    }
}

private struct JournalShowcaseDrawing: View {
    @State private var animationStartDate = Date.now
    @State private var isDrawing = false

    private let strokeCount = 12
    private let animationDuration = 4.2

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 30, paused: !isDrawing)) { timeline in
            let elapsed = timeline.date.timeIntervalSince(animationStartDate)
            let progress = min(max(elapsed / animationDuration, 0), 1) * Double(strokeCount)

            ZStack {
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(.white)

                VStack(spacing: 5) {
                    HStack(spacing: 7) {
                        Image(systemName: "book.closed.fill")
                            .font(.system(size: 11, weight: .semibold))
                        Text("MY JOURNAL")
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .tracking(1.4)
                        Spacer()
                        Image(systemName: "sparkle")
                            .font(.system(size: 12, weight: .semibold))
                    }
                    .foregroundStyle(Color(red: 0.30, green: 0.34, blue: 0.31).opacity(0.78))
                    .padding(.horizontal, 5)

                    Canvas { context, size in
                        let paths = journalStrokes(in: size)
                        let colors: [Color] = [
                            Color(red: 0.98, green: 0.78, blue: 0.40),
                            Color(red: 0.43, green: 0.72, blue: 0.98),
                            Color(red: 0.96, green: 0.48, blue: 0.52),
                            Color(red: 0.43, green: 0.78, blue: 0.66),
                            Color(red: 0.98, green: 0.78, blue: 0.40),
                            Color(red: 0.98, green: 0.78, blue: 0.40),
                            Color(red: 0.43, green: 0.72, blue: 0.98),
                            Color(red: 0.43, green: 0.78, blue: 0.66),
                            Color(red: 0.96, green: 0.48, blue: 0.52),
                            Color(red: 0.98, green: 0.78, blue: 0.40),
                            Color(red: 0.43, green: 0.72, blue: 0.98),
                            Color(red: 0.96, green: 0.48, blue: 0.52)
                        ]
                        let lineWidth = max(2.5, size.width * 0.012)

                        for (index, path) in paths.enumerated() {
                            let strokeProgress = min(max(progress - Double(index), 0), 1)
                            guard strokeProgress > 0 else { continue }

                            let partialPath = path.trimmedPath(from: 0, to: strokeProgress)
                            let crayonEdge = partialPath.applying(
                                CGAffineTransform(translationX: 0.6, y: -0.4)
                            )
                            let strokeStyle = StrokeStyle(lineWidth: lineWidth, lineCap: .round, lineJoin: .round)

                            context.stroke(
                                partialPath,
                                with: .color(colors[index].opacity(0.28)),
                                style: StrokeStyle(lineWidth: lineWidth * 1.7, lineCap: .round, lineJoin: .round)
                            )
                            context.stroke(
                                crayonEdge,
                                with: .color(colors[index].opacity(0.42)),
                                style: strokeStyle
                            )
                            context.stroke(
                                partialPath,
                                with: .color(colors[index].opacity(0.9)),
                                style: StrokeStyle(lineWidth: lineWidth * 0.72, lineCap: .round, lineJoin: .round)
                            )
                        }
                    }
                    .padding(.horizontal, 4)
                }
                .padding(14)
            }
            .overlay {
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .stroke(Color(red: 0.30, green: 0.34, blue: 0.31).opacity(0.10), lineWidth: 1)
            }
        }
        .shadow(color: .black.opacity(0.24), radius: 16, y: 8)
        .accessibilityLabel("A colorful crayon drawing of an open journal with sketches inside")
        .task {
            animationStartDate = .now
            isDrawing = true
            do {
                try await Task.sleep(nanoseconds: UInt64(animationDuration * 1_000_000_000))
            } catch {
                return
            }
            isDrawing = false
        }
    }

    private func journalStrokes(in size: CGSize) -> [Path] {
        func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: size.width * x, y: size.height * y)
        }

        func line(_ coordinates: [(CGFloat, CGFloat)]) -> Path {
            var path = Path()
            guard let first = coordinates.first else { return path }
            path.move(to: point(first.0, first.1))
            for coordinate in coordinates.dropFirst() {
                path.addLine(to: point(coordinate.0, coordinate.1))
            }
            return path
        }

        var leftPage = Path()
        leftPage.move(to: point(0.50, 0.20))
        leftPage.addQuadCurve(to: point(0.13, 0.29), control: point(0.31, 0.19))
        leftPage.addLine(to: point(0.15, 0.77))
        leftPage.addQuadCurve(to: point(0.50, 0.70), control: point(0.31, 0.68))

        var rightPage = Path()
        rightPage.move(to: point(0.50, 0.20))
        rightPage.addQuadCurve(to: point(0.87, 0.29), control: point(0.69, 0.19))
        rightPage.addLine(to: point(0.85, 0.77))
        rightPage.addQuadCurve(to: point(0.50, 0.70), control: point(0.69, 0.68))

        let spine = line([(0.50, 0.21), (0.49, 0.38), (0.50, 0.54), (0.50, 0.71)])
        let leftPageLines = line([(0.22, 0.49), (0.30, 0.47), (0.40, 0.49), (0.45, 0.48)])
        let leftPageLinesTwo = line([(0.22, 0.54), (0.30, 0.52), (0.40, 0.54), (0.45, 0.53)])

        var sun = Path()
        sun.addEllipse(in: CGRect(x: size.width * 0.25, y: size.height * 0.32, width: size.width * 0.12, height: size.height * 0.17))
        var sunRays = Path()
        sunRays.move(to: point(0.31, 0.28))
        sunRays.addLine(to: point(0.31, 0.24))
        sunRays.move(to: point(0.22, 0.39))
        sunRays.addLine(to: point(0.19, 0.39))
        sunRays.move(to: point(0.40, 0.39))
        sunRays.addLine(to: point(0.43, 0.37))

        let leftHill = line([(0.20, 0.66), (0.28, 0.61), (0.34, 0.64), (0.42, 0.58), (0.47, 0.62)])

        let flowerStem = line([(0.68, 0.64), (0.69, 0.53), (0.68, 0.43)])
        var flower = Path()
        flower.addEllipse(in: CGRect(x: size.width * 0.63, y: size.height * 0.34, width: size.width * 0.08, height: size.height * 0.10))
        flower.addEllipse(in: CGRect(x: size.width * 0.67, y: size.height * 0.30, width: size.width * 0.08, height: size.height * 0.10))
        flower.addEllipse(in: CGRect(x: size.width * 0.70, y: size.height * 0.35, width: size.width * 0.08, height: size.height * 0.10))
        flower.addEllipse(in: CGRect(x: size.width * 0.66, y: size.height * 0.36, width: size.width * 0.04, height: size.height * 0.05))

        let rightPageLines = line([(0.59, 0.54), (0.66, 0.56), (0.75, 0.54), (0.80, 0.55)])
        let pencil = line([(0.79, 0.73), (0.89, 0.57), (0.91, 0.59), (0.81, 0.75), (0.79, 0.73)])

        return [
            leftPage,
            rightPage,
            spine,
            leftPageLines,
            leftPageLinesTwo,
            sun,
            sunRays,
            leftHill,
            flowerStem,
            flower,
            rightPageLines,
            pencil
        ]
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
                        Capsule().stroke(Color(red: 0.30, green: 0.34, blue: 0.31).opacity(0.10), lineWidth: 1)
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
