import SwiftUI

struct PostCardMaking: View {
    var body: some View {
        DynamicIslandTest(
            postcardMode: true,
            drawingBackgroundColor: Color(red: 0.97, green: 0.96, blue: 0.94),
            accentColor: Color(red: 0.37, green: 0.56, blue: 0.48)
        )
    }
}

#Preview {
    PostCardMaking()
}
