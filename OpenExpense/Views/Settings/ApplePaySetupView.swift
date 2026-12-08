import SwiftData
import SwiftUI
import UserNotifications

private enum ShortcutsVersion: String, CaseIterable, Identifiable {
    case ios17To26 = "iOS 17–26"
    case ios27Plus = "iOS 27+"

    var id: String { rawValue }

    static var detected: ShortcutsVersion {
        ProcessInfo.processInfo.operatingSystemVersion.majorVersion >= 27 ? .ios27Plus : .ios17To26
    }
}

struct ApplePaySetupView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var testStatus: String?
    @State private var notificationStatus: UNAuthorizationStatus = .notDetermined
    @State private var showTroubleshooting = false
    @State private var version: ShortcutsVersion = .detected

    private var steps: [(number: String, title: String, detail: String)] {
        switch version {
        case .ios17To26:
            return [
                (
                    "1",
                    "Shortcuts → Automation → +",
                    "Open Apple Shortcuts, go to the Automation tab, and tap +."
                ),
                (
                    "2",
                    "Choose Transaction",
                    "Select your card(s) if needed, choose Run Immediately, and tap Next."
                ),
                (
                    "3",
                    "Create New Shortcut",
                    "Tap Create New Shortcut (or New Blank Automation), search OpenExpense, and add Log Card Transaction."
                ),
                (
                    "4",
                    "Check \"Receive Transaction\"",
                    "The top should say \"Receive Transaction as Input\". If not, delete and start again from Automation → +."
                ),
                (
                    "5",
                    "Link Amount, Merchant & Card",
                    "Tap Amount → Select Variable → Shortcut Input → tap it again → Amount. Repeat for Merchant, then tap (>) → Card → Select Variable → Shortcut Input → Card or Pass."
                ),
                (
                    "6",
                    "Tap Done",
                    "Leave Category empty for auto-categorization, and don't tap Play (▶) during setup."
                )
            ]
        case .ios27Plus:
            return [
                (
                    "1",
                    "Open Shortcuts → +",
                    "Open Apple Shortcuts and tap +."
                ),
                (
                    "2",
                    "Add Wallet Trigger",
                    "Tap the Automation filter or search \"Wallet\", then tap \"When I tap a Wallet Card or Pass\". Select your card(s) if needed."
                ),
                (
                    "3",
                    "Add OpenExpense Action",
                    "Search OpenExpense and tap Log Card Transaction."
                ),
                (
                    "4",
                    "Link Amount & Merchant",
                    "Tap Amount → Select Variable → Transaction → tap Transaction → Amount. Repeat for Merchant."
                ),
                (
                    "5",
                    "Link Card & Save",
                    "Tap (>) → Card → Select Variable → Transaction → tap Transaction → Card or Pass. Leave Category empty and tap Done (don't tap Play ▶)."
                )
            ]
        }
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                // Compact Header
                VStack(alignment: .leading, spacing: 6) {
                    Text("Apple Pay Auto-Logging")
                        .font(.system(size: 26, weight: .bold, design: .rounded))
                        .foregroundStyle(Theme.textPrimary)
                    Text("Auto-log in-person card taps in 60 seconds. Make sure Apple Wallet notifications are ON for your card.")
                        .font(.system(size: 13.5))
                        .foregroundStyle(Theme.textSecondary)
                }

                // Compact Notification Status Banner (only prominent when off)
                if notificationStatus != .authorized {
                    MinimalCard(padding: 14, cornerRadius: 16) {
                        HStack(spacing: 12) {
                            Image(systemName: "bell.badge")
                                .font(.system(size: 17))
                                .foregroundStyle(Theme.accentWarning)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Enable OpenExpense Alerts")
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundStyle(Theme.textPrimary)
                                Text("Confirm each logged tap with a quiet banner.")
                                    .font(.system(size: 12))
                                    .foregroundStyle(Theme.textSecondary)
                            }
                            Spacer()
                            Button {
                                Task {
                                    _ = await NotificationManager.requestPermission()
                                    notificationStatus = await NotificationManager.authorizationStatus()
                                }
                            } label: {
                                Text("Enable")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(Theme.buttonPrimaryFg)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6)
                                    .background(Theme.buttonPrimaryBg, in: Capsule())
                            }
                            .buttonStyle(PressableButtonStyle())
                        }
                    }
                }

                // Compact iOS Version Pill Toggle
                HStack(spacing: 4) {
                    ForEach(ShortcutsVersion.allCases) { option in
                        let selected = version == option
                        Button {
                            Haptics.selection()
                            withAnimation(Theme.springSnappy) {
                                version = option
                            }
                        } label: {
                            Text(option.rawValue)
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(selected ? Theme.buttonPrimaryFg : Theme.textSecondary)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 8)
                                .background(selected ? Theme.buttonPrimaryBg : Color.clear, in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(4)
                .background(Theme.surfaceElevated, in: Capsule())

                // Single Clean Steps Card
                MinimalCard(padding: 0, cornerRadius: 20) {
                    VStack(spacing: 0) {
                        ForEach(Array(steps.enumerated()), id: \.element.number) { index, step in
                            HStack(alignment: .top, spacing: 12) {
                                Text(step.number)
                                    .font(.system(size: 12, weight: .bold, design: .rounded))
                                    .foregroundStyle(Theme.buttonPrimaryFg)
                                    .frame(width: 24, height: 24)
                                    .background(Theme.buttonPrimaryBg, in: Circle())
                                    .padding(.top, 1)

                                VStack(alignment: .leading, spacing: 3) {
                                    Text(step.title)
                                        .font(.system(size: 14.5, weight: .semibold))
                                        .foregroundStyle(Theme.textPrimary)
                                    Text(step.detail)
                                        .font(.system(size: 12.5))
                                        .foregroundStyle(Theme.textSecondary)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                                Spacer(minLength: 0)
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 13)

                            if index < steps.count - 1 {
                                Divider()
                                    .background(Theme.borderSubtle)
                                    .padding(.leading, 52)
                            }
                        }
                    }
                }

                // Collapsible Troubleshooting (collapsed by default to keep screen light)
                MinimalCard(padding: 0, cornerRadius: 18) {
                    VStack(spacing: 0) {
                        Button {
                            Haptics.selection()
                            withAnimation(Theme.springSnappy) {
                                showTroubleshooting.toggle()
                            }
                        } label: {
                            HStack {
                                Text("Troubleshooting & Notes")
                                    .font(.system(size: 13.5, weight: .semibold))
                                    .foregroundStyle(Theme.textPrimary)
                                Spacer()
                                Image(systemName: "chevron.down")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundStyle(Theme.textTertiary)
                                    .rotationEffect(.degrees(showTroubleshooting ? 0 : -90))
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 13)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)

                        if showTroubleshooting {
                            Divider().background(Theme.borderSubtle)
                            VStack(alignment: .leading, spacing: 10) {
                                noteRow(
                                    title: "No Amount / Merchant options?",
                                    detail: "Delete the automation and start fresh from Automation → + so it shows \"Receive Transaction as Input\"."
                                )
                                noteRow(
                                    title: "Taps not registering?",
                                    detail: "Make sure Apple Wallet notifications are ON (Settings → Notifications → Wallet & on your card) and Wi-Fi or Data is on."
                                )
                                noteRow(
                                    title: "Online or in-app Apple Pay?",
                                    detail: "iOS only triggers for physical NFC terminal taps. Use Bank SMS Parser or + for online orders."
                                )
                                noteRow(
                                    title: "Linking cards automatically",
                                    detail: "After your first real tap with each card, import it in one tap under Settings → Cards."
                                )
                            }
                            .padding(16)
                        }
                    }
                }

                // Compact Test Tap Button
                VStack(alignment: .leading, spacing: 8) {
                    Button {
                        simulateApplePayTap()
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "wave.3.right")
                                .font(.system(size: 14, weight: .semibold))
                            Text("Test Tap ($5.75 at Starbucks)")
                                .font(.system(size: 14, weight: .semibold))
                        }
                        .foregroundStyle(Theme.buttonPrimaryFg)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 13)
                        .background(Theme.buttonPrimaryBg, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                    .buttonStyle(PressableButtonStyle())

                    if let testStatus {
                        Text(testStatus)
                            .font(.system(size: 12.5, weight: .medium))
                            .foregroundStyle(Theme.accentPositive)
                            .padding(.horizontal, 4)
                            .transition(.opacity)
                    }
                }
            }
            .padding(20)
            .padding(.bottom, 60)
        }
        .background(Theme.background)
        .navigationTitle("Apple Pay Setup")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            notificationStatus = await NotificationManager.authorizationStatus()
        }
    }

    private func noteRow(title: String, detail: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Theme.textPrimary)
            Text(detail)
                .font(.system(size: 12.5))
                .foregroundStyle(Theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func simulateApplePayTap() {
        let category = CategorizationEngine.matchCategory(for: "Starbucks", in: modelContext)
        let expense = Expense(
            amount: 5.75,
            merchant: "Starbucks",
            date: .now,
            note: "Simulated Apple Pay tap",
            cardName: nil,
            isFromApplePay: true,
            isRecurring: false,
            category: category,
            card: nil
        )
        modelContext.insert(expense)
        try? modelContext.save()
        Haptics.success()

        let catName = category?.name ?? "Other"
        withAnimation(Theme.springSnappy) {
            testStatus = "Logged \(CurrencyFormatter.format(5.75)) at Starbucks → \(catName)"
        }

        Task {
            if await NotificationManager.authorizationStatus() == .notDetermined {
                _ = await NotificationManager.requestPermission()
                notificationStatus = await NotificationManager.authorizationStatus()
            }
            NotificationManager.sendApplePayLoggedNotification(
                merchant: "Starbucks",
                amount: 5.75,
                categoryName: catName,
                cardName: expense.displayCardName
            )
        }
    }
}
