import SwiftUI

struct PostCardMaking: View {
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        DynamicIslandTest(
            postcardMode: true,
            drawingBackgroundColor: ArtinTheme.page(colorScheme),
            accentColor: ArtinTheme.leaf(colorScheme)
        )
    }
}

#Preview {
    PostCardMaking()
}
