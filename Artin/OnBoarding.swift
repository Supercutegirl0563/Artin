import AVFoundation
import SwiftUI
import UIKit

struct OnBoarding: View {
    @State private var player: AVPlayer?
    @State private var hasVideoEnded = false
    @State private var endObserver: NSObjectProtocol?

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                Color.black

                if let player {
                    OnBoardingVideoView(player: player)
                }

                if hasVideoEnded {
                    Text("Welcome to Artin")
                        .font(.system(size: 26, weight: .medium, design: .rounded))
                        .foregroundStyle(.white)
                        .shadow(color: .black.opacity(0.35), radius: 8, y: 2)
                        .position(
                            x: geometry.size.width / 2,
                            y: geometry.size.height * 0.68
                        )
                        .transition(.opacity)
                        .allowsHitTesting(false)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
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
