import SwiftUI

@main struct MyApp: App {
    @State private var isDarkMode = UserDefaults.standard.bool(forKey: ArtinTheme.appearanceKey)

    var body: some Scene {
        WindowGroup {
            HomePage(isDarkMode: $isDarkMode)
                .preferredColorScheme(isDarkMode ? .dark : .light)
                .onChange(of: isDarkMode) { _, newValue in
                    UserDefaults.standard.set(newValue, forKey: ArtinTheme.appearanceKey)
                }
        }
    }
}
