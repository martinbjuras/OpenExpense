import SwiftData
import SwiftUI
import UserNotifications

private enum ShortcutsGuideVersion: String, CaseIterable, Identifiable {
    case ios17To26 = "ios17_26"
    case ios27Plus = "ios27_plus"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .ios17To26: "iOS 17–26"
        case .ios27Plus: "iOS 27+"
        }
    }

    var variableName: String {
        switch self {
        case .ios17To26: "Shortcut Input"
        case .ios27Plus: "Transaction"
        }
    }

    static var detectedDefault: ShortcutsGuideVersion {
        ProcessInfo.processInfo.operatingSystemVersion.majorVersion >= 27 ? .ios27Plus : .ios17To26
    }
}

struct ApplePaySetupView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var testStatus: String?
    @State private var notificationStatus: UNAuthorizationStatus = .notDetermined
    @State private var guideVersion: ShortcutsGuideVersion = .detectedDefault

    @AppStorage("checkWalletNotificationsOn") private var checkWalletNotifications = false
    @AppStorage("checkRunImmediately") private var checkRunImmediately = false
    @AppStorage("checkVariablesMapped") private var checkVariablesMapped = false

    private var steps: [(number: String, title: String, detail: String)] {
        let step4Detail: String = switch guideVersion {
        case .ios17To26:
            "Tap Amount → tap \"Shortcut Input\" above the keyboard (or Select Variable → Shortcut Input) → tap the blue Shortcut Input pill → choose Amount. Repeat for Merchant (choose Merchant/Name), then tap (>) to set Card (choose Card or Pass). Leave Category empty and tap Done — do not press Play (▶)."
        case .ios27Plus:
            "Tap Amount → Select Variable → Transaction → tap Transaction → choose Amount. Repeat for Merchant (choose Merchant), then tap (>) to set Card (choose Card or Pass). Leave Category empty and tap Done — do not press Play (▶)."
        }

        return [
            (
                "1",
                "Open Apple Shortcuts",
                "Go to the Automation tab at the bottom and tap + to create a new personal automation."
            ),
            (
                "2",
                "Choose \"Transaction\"",
                "Select the Wallet card(s) you use with Apple Pay, choose \"Run Immediately\", and turn off \"Notify When Run\" if you only want OpenExpense's alert."
            ),
            (
                "3",
                "Create New Shortcut & Add Action",
                "Tap \"Create New Shortcut\" (or \"New Blank Automation\") first — then tap Add Action, search for OpenExpense, and pick \"Log Card Transaction\"."
            ),
            (
                "4",
                "Link \(guideVersion.variableName) Fields",
                step4Detail
            ),
            (
                "5",
                "Import Detected Cards",
                "After your first real tap with each card, its exact Apple Wallet name appears in Settings → Cards so you can import or link it in one tap."
            )
        ]
    }

    private var completedChecksCount: Int {
        var count = 0
        if notificationStatus == .authorized { count += 1 }
        if checkWalletNotifications { count += 1 }
        if checkRunImmediately { count += 1 }
        if checkVariablesMapped { count += 1 }
        return count
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Automatic Apple Pay")
                        .font(.system(size: 26, weight: .bold, design: .rounded))
                        .foregroundStyle(Theme.textPrimary)
                    Text("Every time you tap your iPhone or Apple Watch at a terminal, iOS runs this 1-step automation, categorizes it silently, and sends you an OpenExpense notification.")
                        .font(.system(size: 14))
                        .foregroundStyle(Theme.textSecondary)
                }

                // Interactive Setup Checklist
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("SETUP CHECKLIST")
                            .font(.system(size: 11, weight: .semibold))
                            .tracking(1.1)
                            .foregroundStyle(Theme.textSecondary)
                        Spacer()
                        Text("\(completedChecksCount)/4 ready")
                            .font(.system(size: 11, weight: .semibold, design: .rounded))
                            .foregroundStyle(completedChecksCount == 4 ? Theme.accentPositive : Theme.textTertiary)
                    }
                    .padding(.horizontal, 4)

                    MinimalCard(padding: 0, cornerRadius: 18) {
                        VStack(spacing: 0) {
                            // Check 1: OpenExpense Notifications (live status)
                            HStack(spacing: 12) {
                                Image(systemName: notificationStatus == .authorized ? "checkmark.circle.fill" : "bell.slash")
                                    .font(.system(size: 18))
                                    .foregroundStyle(notificationStatus == .authorized ? Theme.accentPositive : Theme.accentWarning)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("OpenExpense Alerts Enabled")
                                        .font(.system(size: 14, weight: .semibold))
                                        .foregroundStyle(Theme.textPrimary)
                                    Text(notificationStatus == .authorized
                                         ? "Active — confirms each logged tap or missing amount."
                                         : "Allow notifications so OpenExpense confirms logged taps.")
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
                                            .padding(.vertical, 6)
                                            .background(Theme.buttonPrimaryBg, in: Capsule())
                                    }
                                    .buttonStyle(PressableButtonStyle())
                                }
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 13)

                            Divider().background(Theme.borderSubtle).padding(.leading, 46)

                            // Check 2: Apple Wallet Notifications
                            checklistToggleRow(
                                isChecked: $checkWalletNotifications,
                                title: "Apple Wallet Notifications ON",
                                subtitle: "Required for taps to register. Check Settings → Notifications → Wallet and each card's notification toggle in Wallet."
                            )

                            Divider().background(Theme.borderSubtle).padding(.leading, 46)

                            // Check 3: Run Immediately
                            checklistToggleRow(
                                isChecked: $checkRunImmediately,
                                title: "Automation Set to \"Run Immediately\"",
                                subtitle: "Prevents iOS from asking permission before running your shortcut."
                            )

                            Divider().background(Theme.borderSubtle).padding(.leading, 46)

                            // Check 4: Variables Mapped
                            checklistToggleRow(
                                isChecked: $checkVariablesMapped,
                                title: "Amount & Merchant Linked to \(guideVersion.variableName)",
                                subtitle: "If Shortcuts pops up asking you to type Amount/Merchant, re-link both fields instead of leaving them blank."
                            )
                        }
                    }
                }

                // iOS Version Selector
                VStack(alignment: .leading, spacing: 8) {
                    Text("SHORTCUTS GUIDE VERSION")
                        .font(.system(size: 11, weight: .semibold))
                        .tracking(1.1)
                        .foregroundStyle(Theme.textSecondary)
                        .padding(.horizontal, 4)

                    HStack(spacing: 4) {
                        ForEach(ShortcutsGuideVersion.allCases) { version in
                            let isSelected = guideVersion == version
                            Button {
                                Haptics.selection()
                                withAnimation(Theme.springSnappy) {
                                    guideVersion = version
                                }
                            } label: {
                                Text(version.title)
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(isSelected ? Theme.buttonPrimaryFg : Theme.textSecondary)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 9)
                                    .background(
                                        isSelected ? Theme.buttonPrimaryBg : Color.clear,
                                        in: Capsule()
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(4)
                    .background(Theme.surfaceElevated, in: Capsule())
                }

                // Step-by-Step Instructions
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

                // Known iOS Limitations & Tips
                MinimalCard(padding: 16, cornerRadius: 18) {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("GOOD TO KNOW")
                            .font(.system(size: 11, weight: .semibold))
                            .tracking(1.1)
                            .foregroundStyle(Theme.textSecondary)

                        limitationRow(
                            icon: "wave.3.right",
                            text: "In-person NFC taps only: Apple's Transaction trigger fires for physical POS and transit taps. Online & in-app Apple Pay checkouts don't trigger it — use Bank SMS Parser or + for those."
                        )
                        limitationRow(
                            icon: "wifi.slash",
                            text: "Needs connectivity: If Wi-Fi and Cellular Data are both off during a tap, Apple Wallet won't fire the trigger even after reconnecting."
                        )
                        limitationRow(
                            icon: "exclamationmark.bubble",
                            text: "Seeing a pop-up for Amount/Merchant? Open your automation in Shortcuts and make sure Amount and Merchant are bound to \(guideVersion.variableName), not \"Ask Each Time\"."
                        )
                    }
                }

                // Simulator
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

    private func checklistToggleRow(
        isChecked: Binding<Bool>,
        title: String,
        subtitle: String
    ) -> some View {
        Button {
            Haptics.selection()
            withAnimation(Theme.springSnappy) {
                isChecked.wrappedValue.toggle()
            }
        } label: {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: isChecked.wrappedValue ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 18))
                    .foregroundStyle(isChecked.wrappedValue ? Theme.accentPositive : Theme.textTertiary)
                    .padding(.top, 1)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Theme.textPrimary)
                        .multilineTextAlignment(.leading)
                    Text(subtitle)
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.textSecondary)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 4)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 13)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func limitationRow(icon: String, text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Theme.textSecondary)
                .frame(width: 18, alignment: .center)
                .padding(.top, 2)
            Text(text)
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
