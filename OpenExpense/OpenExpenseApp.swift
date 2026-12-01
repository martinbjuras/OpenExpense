import SwiftData
import SwiftUI

@main
struct OpenExpenseApp: App {
    @State private var themeManager = ThemeManager()

    init() {
        NotificationManager.configureDelegate()
    }

    var body: some Scene {
        WindowGroup {
            RootTabView()
                .environment(themeManager)
                .tint(Theme.textPrimary)
                .onAppear {
                    themeManager.applyToWindows(animated: false)
                }
        }
        .modelContainer(Persistence.sharedContainer)
    }
}
