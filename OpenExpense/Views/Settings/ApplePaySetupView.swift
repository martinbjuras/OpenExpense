import SwiftData
import SwiftUI
import UserNotifications

struct ApplePaySetupView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var testStatus: String?
    @State private var notificationStatus: UNAuthorizationStatus = .notDetermined

    private let steps: [(number: String, title: String, detail: String)] = [
        (
            "1",
            "Open Apple Shortcuts",
            "Go to the Automation tab at the bottom and tap + to create a new personal automation."
        ),
        (
            "2",
            "Choose \"Transaction\"",
            "Select the Wallet card(s) you use with Apple Pay, and choose \"Run Immediately\" so it logs silently without confirmation."
        ),
        (
            "3",
            "Add OpenExpense Action",
            "Tap \"New Blank Automation\", search for OpenExpense, and pick \"Log Card Transaction\"."
        ),
        (
            "4",
            "Wire Amount, Merchant & Card",
            "Tap Amount → Select Variable → Transaction → tap Transaction → choose Amount. Repeat for Merchant (choose Merchant), then tap the arrow (>) to set Card (choose Card or Pass). Leave Category empty for auto-categorization."
        ),
        (
            "5",
            "Import Detected Cards",
            "The first time you tap each card in real life, its exact Apple Wallet name appears in Settings → Cards so you can import or link it with one tap."
        )
    ]

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Automatic Apple Pay")
                        .font(.system(size: 26, weight: .bold, design: .rounded))
                        .foregroundStyle(Theme.textPrimary)
                    Text("Every time you tap your iPhone or Apple Watch, iOS runs this 1-step automation, categorizes it silently, and sends you an OpenExpense notification.")
                        .font(.system(size: 14))
                        .foregroundStyle(Theme.textSecondary)
                }

                MinimalCard(padding: 16, cornerRadius: 18) {
                    HStack(spacing: 12) {
                        Image(systemName: notificationStatus == .authorized ? "bell.badge.fill" : "bell.slash")
                            .font(.system(size: 18))
                            .foregroundStyle(notificationStatus == .authorized ? Theme.accentPositive : Theme.accentWarning)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(notificationStatus == .authorized ? "Notifications Active" : "Enable Alert Notifications")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(Theme.textPrimary)
                            Text(notificationStatus == .authorized
                                 ? "You'll get a quiet banner whenever Apple Pay logs a purchase."
                                 : "Allow notifications so OpenExpense confirms each logged tap.")
                                .font(.system(size: 12))
                                .foregroundStyle(Theme.textSecondary)
                        }
                        Spacer()
                        if notificationStatus != .authorized {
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
                                    .padding(.vertical, 7)
                                    .background(Theme.buttonPrimaryBg, in: Capsule())
                            }
                            .buttonStyle(PressableButtonStyle())
                        }
                    }
                }

                VStack(spacing: 12) {
                    ForEach(steps, id: \.number) { step in
                        MinimalCard(padding: 16, cornerRadius: 18) {
                            HStack(alignment: .top, spacing: 14) {
                                Text(step.number)
                                    .font(.system(size: 14, weight: .bold, design: .rounded))
                                    .foregroundStyle(Theme.buttonPrimaryFg)
                                    .frame(width: 28, height: 28)
                                    .background(Theme.buttonPrimaryBg, in: Circle())

                                VStack(alignment: .leading, spacing: 4) {
                                    Text(step.title)
                                        .font(.system(size: 15, weight: .semibold))
                                        .foregroundStyle(Theme.textPrimary)
                                    Text(step.detail)
                                        .font(.system(size: 13))
                                        .foregroundStyle(Theme.textSecondary)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                            }
                        }
                    }
                }

                MinimalCard(padding: 16, cornerRadius: 18) {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("TEST AUTO-CATEGORIZATION")
                            .font(.system(size: 11, weight: .semibold))
                            .tracking(1.1)
                            .foregroundStyle(Theme.textSecondary)

                        Text("Simulate an Apple Pay tap right now to verify how OpenExpense matches merchants and logs transactions.")
                            .font(.system(size: 13))
                            .foregroundStyle(Theme.textSecondary)

                        Button {
                            simulateApplePayTap()
                        } label: {
                            HStack {
                                Image(systemName: "wave.3.right")
                                Text("Simulate Apple Pay Tap ($5.75 at Starbucks)")
                            }
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(Theme.buttonPrimaryFg)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 13)
                            .background(Theme.buttonPrimaryBg, in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                        }
                        .buttonStyle(PressableButtonStyle())

                        if let testStatus {
                            Text(testStatus)
                                .font(.system(size: 13, weight: .medium))
                                .foregroundStyle(Theme.accentPositive)
                                .transition(.opacity)
                        }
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
