import AppIntents

struct OpenExpenseShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: LogApplePayIntent(),
            phrases: [
                "Log an expense in \(.applicationName)",
                "Log a card transaction in \(.applicationName)"
            ],
            shortTitle: "Log Transaction",
            systemImageName: "wave.3.right.circle.fill"
        )
        AppShortcut(
            intent: ParseBankMessageIntent(),
            phrases: [
                "Log bank message in \(.applicationName)",
                "Parse bank SMS in \(.applicationName)"
            ],
            shortTitle: "Log Bank SMS",
            systemImageName: "message.badge.filled.fill"
        )
    }
}
