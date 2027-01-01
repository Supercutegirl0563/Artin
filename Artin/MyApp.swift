import SwiftUI

@main struct MyApp: App {
    @AppStorage(ArtinTheme.appearanceKey) private var isDarkMode = false

    var body: some Scene {
        WindowGroup {
            HomePage()
                .preferredColorScheme(isDarkMode ? .dark : .light)
        }
    }
}
