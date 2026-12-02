import SwiftUI

/// Minimal hand-drawn style curved line arrow with an open chevron tip.
private struct CurvedArrow: View {
    let from: CGPoint
    let to: CGPoint
    let control: CGPoint
    var color: Color = .white

    var body: some View {
        ZStack {
            // Curved shaft
            Path { path in
                path.move(to: from)
                path.addQuadCurve(to: to, control: control)
            }
            .stroke(
                color,
                style: StrokeStyle(lineWidth: 2.2, lineCap: .round, lineJoin: .round)
            )

            // Open minimal arrowhead aligned to the curve's tangent at `to`
            Path { path in
                let dx = to.x - control.x
                let dy = to.y - control.y
                let angle = atan2(dy, dx)
                let headLength: CGFloat = 12
                let spread: CGFloat = .pi / 5.5

                let leftWing = CGPoint(
                    x: to.x - headLength * cos(angle - spread),
                    y: to.y - headLength * sin(angle - spread)
                )
                let rightWing = CGPoint(
                    x: to.x - headLength * cos(angle + spread),
                    y: to.y - headLength * sin(angle + spread)
                )

                path.move(to: leftWing)
                path.addLine(to: to)
                path.addLine(to: rightWing)
            }
            .stroke(
                color,
                style: StrokeStyle(lineWidth: 2.2, lineCap: .round, lineJoin: .round)
            )
        }
        .shadow(color: .black.opacity(0.6), radius: 4, y: 2)
    }
}

/// Interactive cross-tab coach-mark overlay with minimal curved line arrows pointing at live UI elements.
struct OnboardingView: View {
    @Binding var selectedTab: AppTab
    let onFinish: () -> Void

    @AppStorage(CurrencyFormatter.currencyKey) private var selectedCurrency = CurrencyFormatter.currentCurrencyCode
    @State private var stepIndex = 0
    @State private var floatOffset: CGFloat = 0

    private struct TutorialStep: Identifiable {
        let id: Int
        let tab: AppTab
        let icon: String
        let accent: Color
        let title: String
        let detail: String
    }

    private var steps: [TutorialStep] {
        [
            TutorialStep(
                id: 0,
                tab: .overview,
                icon: "dollarsign.circle.fill",
                accent: Theme.accentPositive,
                title: "Choose Your Main Currency",
                detail: "Pick the currency you budget in. Foreign purchases automatically convert to your home currency."
            ),
            TutorialStep(
                id: 1,
                tab: .overview,
                icon: "calendar",
                accent: Color(hex: "3B82F6"),
                title: "Tap the Date for More Ranges",
                detail: "Step month by month with the arrows, or tap the month name to view 3 Months, 6 Months, Year, All Time, or custom dates."
            ),
            TutorialStep(
                id: 2,
                tab: .overview,
                icon: "square.grid.2x2.fill",
                accent: Theme.accentPositive,
                title: "Overview at a Glance",
                detail: "Net Balance, Income vs. Spending, Spend by Card, and Categories all live here. Tap any card or category to filter Spending."
            ),
            TutorialStep(
                id: 3,
                tab: .spending,
                icon: "plus",
                accent: Color(hex: "F59E0B"),
                title: "Log in 2 Seconds",
                detail: "Tap + to log an expense with the one-thumb numpad, multi-currency travel picker, and monthly recurring toggle."
            ),
            TutorialStep(
                id: 4,
                tab: .income,
                icon: "arrow.down.left",
                accent: Theme.accentPositive,
                title: "Separate Income Ledger",
                detail: "Track paychecks, freelance work, or transfers here—optionally linked to a card—without cluttering your daily spending."
            ),
            TutorialStep(
                id: 5,
                tab: .settings,
                icon: "wave.3.right",
                accent: Color(hex: "8B5CF6"),
                title: "Automate Apple Pay & More",
                detail: "Set up 1-step Apple Pay auto-logging, Bank SMS parsing, custom cards, recurring bills, and Light/Dark themes right here."
            )
        ]
    }

    private var current: TutorialStep {
        steps[min(stepIndex, steps.count - 1)]
    }

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let safeTop = geo.safeAreaInsets.top
            let safeBottom = geo.safeAreaInsets.bottom

            ZStack {
                // Dimmed backdrop keeping the live tab clearly visible
                Color.black.opacity(0.62)
                    .ignoresSafeArea()
                    .onTapGesture {
                        advance()
                    }

                // Step-specific minimal curved arrow + positioned tooltip card
                arrowAndCard(w: w, h: h, safeTop: safeTop, safeBottom: safeBottom)
                    .animation(Theme.springSnappy, value: stepIndex)
            }
        }
        .onAppear {
            syncTab(to: current.tab)
            withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) {
                floatOffset = 5
            }
        }
        .onChange(of: stepIndex) { _, _ in
            syncTab(to: current.tab)
        }
    }

    @ViewBuilder
    private func arrowAndCard(w: CGFloat, h: CGFloat, safeTop: CGFloat, safeBottom: CGFloat) -> some View {
        switch stepIndex {
        case 0:
            // Step 1 (Welcome): Centered currency picker card
            tooltipCard
                .frame(width: w - 40)
                .position(x: w / 2, y: h / 2)

        case 1:
            // Step 2 (Overview): Point curved arrow directly up-right to the Date Switcher
            let cardCenterY = safeTop + 210
            let arrowFrom = CGPoint(x: w * 0.64, y: cardCenterY - 96 + floatOffset)
            let arrowTo = CGPoint(x: w - 96, y: safeTop + 48)
            let control = CGPoint(x: w * 0.72, y: safeTop + 82)

            CurvedArrow(from: arrowFrom, to: arrowTo, control: control)
                .allowsHitTesting(false)

            tooltipCard
                .frame(width: w - 40)
                .position(x: w / 2, y: cardCenterY)

        case 2:
            // Step 3 (Overview): Point curved arrow up to the Overview Hero / Spend by Card area
            let cardCenterY = h * 0.62
            let arrowFrom = CGPoint(x: w * 0.42, y: cardCenterY - 102 + floatOffset)
            let arrowTo = CGPoint(x: w * 0.50, y: safeTop + 255)
            let control = CGPoint(x: w * 0.36, y: (cardCenterY - 102 + safeTop + 255) / 2)

            CurvedArrow(from: arrowFrom, to: arrowTo, control: control)
                .allowsHitTesting(false)

            tooltipCard
                .frame(width: w - 40)
                .position(x: w / 2, y: cardCenterY)

        case 3:
            // Step 4 (Spending): Point curved arrow down-right directly to the floating "+" button
            let plusCenterX = min(w - 46, w / 2 + 126)
            let plusTopY = h - safeBottom - 76
            let cardCenterY = h - safeBottom - 265
            let arrowFrom = CGPoint(x: w * 0.72, y: cardCenterY + 96 - floatOffset)
            let arrowTo = CGPoint(x: plusCenterX - 6, y: plusTopY)
            let control = CGPoint(x: plusCenterX + 12, y: (cardCenterY + 96 + plusTopY) / 2)

            CurvedArrow(from: arrowFrom, to: arrowTo, control: control)
                .allowsHitTesting(false)

            tooltipCard
                .frame(width: w - 40)
                .position(x: w / 2, y: cardCenterY)

        case 4:
            // Step 5 (Income): Point curved arrow up to the Income hero card
            let cardCenterY = h * 0.58
            let arrowFrom = CGPoint(x: w * 0.56, y: cardCenterY - 100 + floatOffset)
            let arrowTo = CGPoint(x: w * 0.46, y: safeTop + 235)
            let control = CGPoint(x: w * 0.62, y: (cardCenterY - 100 + safeTop + 235) / 2)

            CurvedArrow(from: arrowFrom, to: arrowTo, control: control)
                .allowsHitTesting(false)

            tooltipCard
                .frame(width: w - 40)
                .position(x: w / 2, y: cardCenterY)

        default:
            // Step 6 (Settings): Point curved arrow up to the Apple Pay Auto-Logging card at top of Settings
            let cardCenterY = h * 0.50
            let arrowFrom = CGPoint(x: w * 0.48, y: cardCenterY - 100 + floatOffset)
            let arrowTo = CGPoint(x: w * 0.52, y: safeTop + 158)
            let control = CGPoint(x: w * 0.38, y: (cardCenterY - 100 + safeTop + 158) / 2)

            CurvedArrow(from: arrowFrom, to: arrowTo, control: control)
                .allowsHitTesting(false)

            tooltipCard
                .frame(width: w - 40)
                .position(x: w / 2, y: cardCenterY)
        }
    }

    private var tooltipCard: some View {
        MinimalCard(padding: 18, cornerRadius: 22) {
            VStack(alignment: .leading, spacing: 13) {
                HStack(spacing: 12) {
                    CategoryBadge(icon: current.icon, color: current.accent, size: 36)

                    VStack(alignment: .leading, spacing: 2) {
                        Text("STEP \(stepIndex + 1) OF \(steps.count) • \(current.tab.title.uppercased())")
                            .font(.system(size: 10, weight: .bold))
                            .tracking(1.0)
                            .foregroundStyle(Theme.textTertiary)
                        Text(current.title)
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                            .foregroundStyle(Theme.textPrimary)
                    }

                    Spacer()

                    Button {
                        Haptics.light()
                        finishTutorial()
                    } label: {
                        Text("Skip")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(Theme.textSecondary)
                    }
                }

                Text(current.detail)
                    .font(.system(size: 13.5))
                    .foregroundStyle(Theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)

                if stepIndex == 0 {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(CurrencyFormatter.commonCurrencies, id: \.code) { item in
                                let isChosen = selectedCurrency.uppercased() == item.code
                                Button {
                                    Haptics.selection()
                                    selectedCurrency = item.code
                                } label: {
                                    Text(item.name)
                                        .font(.system(size: 13, weight: .semibold))
                                        .foregroundStyle(isChosen ? Theme.buttonPrimaryFg : Theme.textSecondary)
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 8)
                                        .background(
                                            isChosen ? Theme.buttonPrimaryBg : Theme.surfaceElevated,
                                            in: Capsule()
                                        )
                                }
                                .buttonStyle(PressableButtonStyle())
                            }
                        }
                    }
                }

                HStack {
                    HStack(spacing: 6) {
                        ForEach(steps) { s in
                            Capsule()
                                .fill(stepIndex == s.id ? Theme.textPrimary : Theme.border)
                                .frame(width: stepIndex == s.id ? 18 : 6, height: 6)
                        }
                    }

                    Spacer()

                    if stepIndex > 0 {
                        Button {
                            Haptics.selection()
                            withAnimation(Theme.springSnappy) {
                                stepIndex -= 1
                            }
                        } label: {
                            Text("Back")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(Theme.textSecondary)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 8)
                        }
                    }

                    Button {
                        advance()
                    } label: {
                        Text(stepIndex == steps.count - 1 ? "Done" : "Next")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(Theme.buttonPrimaryFg)
                            .padding(.horizontal, 18)
                            .padding(.vertical, 9)
                            .background(Theme.buttonPrimaryBg, in: Capsule())
                    }
                    .buttonStyle(PressableButtonStyle())
                }
            }
        }
        .shadow(color: .black.opacity(0.45), radius: 24, y: 10)
    }

    private func syncTab(to target: AppTab) {
        guard selectedTab != target else { return }
        if abs(target.rawValue - selectedTab.rawValue) == 1 {
            withAnimation(.easeInOut(duration: 0.25)) {
                selectedTab = target
            }
        } else {
            selectedTab = target
        }
    }

    private func advance() {
        Haptics.selection()
        if stepIndex < steps.count - 1 {
            withAnimation(Theme.springSnappy) {
                stepIndex += 1
            }
        } else {
            Haptics.success()
            finishTutorial()
        }
    }

    private func finishTutorial() {
        selectedTab = .overview
        onFinish()
    }
}
