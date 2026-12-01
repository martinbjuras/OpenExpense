import SwiftUI

/// Minimal pitch-black surface card with razor-thin border.
struct MinimalCard<Content: View>: View {
    var padding: CGFloat = 16
    var cornerRadius: CGFloat = 20
    @ViewBuilder let content: Content

    var body: some View {
        content
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(Theme.surface)
                    .overlay(
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .strokeBorder(Theme.border, lineWidth: 0.75)
                    )
            )
    }
}

/// Tactile circular badge for category icons.
struct CategoryBadge: View {
    let icon: String
    let color: Color
    var size: CGFloat = 40

    var body: some View {
        ZStack {
            Circle()
                .fill(color.opacity(0.14))
                .frame(width: size, height: size)
                .overlay(
                    Circle()
                        .strokeBorder(color.opacity(0.28), lineWidth: 0.75)
                )

            Image(systemName: icon)
                .font(.system(size: size * 0.42, weight: .semibold))
                .foregroundStyle(color)
        }
    }
}

/// Clean month switcher pill (e.g. "< November 2026 >").
struct MonthSwitcher: View {
    @Binding var selectedMonth: Date

    private var title: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMMM yyyy"
        return formatter.string(from: selectedMonth)
    }

    private var isCurrentMonth: Bool {
        Calendar.current.isDate(selectedMonth, equalTo: .now, toGranularity: .month)
    }

    var body: some View {
        HStack(spacing: 12) {
            Button {
                Haptics.selection()
                withAnimation(Theme.springSnappy) {
                    if let prev = Calendar.current.date(byAdding: .month, value: -1, to: selectedMonth) {
                        selectedMonth = prev
                    }
                }
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Theme.textSecondary)
                    .frame(width: 30, height: 30)
                    .background(Theme.surfaceElevated, in: Circle())
            }
            .buttonStyle(PressableButtonStyle())

            Text(title)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Theme.textPrimary)
                .contentTransition(.numericText())
                .frame(minWidth: 118)
                .onTapGesture {
                    guard !isCurrentMonth else { return }
                    Haptics.light()
                    withAnimation(Theme.springSnappy) {
                        selectedMonth = .now
                    }
                }

            Button {
                Haptics.selection()
                withAnimation(Theme.springSnappy) {
                    if let next = Calendar.current.date(byAdding: .month, value: 1, to: selectedMonth) {
                        selectedMonth = next
                    }
                }
            } label: {
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(isCurrentMonth ? Theme.textTertiary : Theme.textSecondary)
                    .frame(width: 30, height: 30)
                    .background(Theme.surfaceElevated, in: Circle())
            }
            .buttonStyle(PressableButtonStyle())
            .disabled(isCurrentMonth)
        }
    }
}

/// Ultra-fast custom numeric keypad for one-thumb transaction entry.
struct MinimalNumpad: View {
    @Binding var amountText: String

    private let rows: [[String]] = [
        ["1", "2", "3"],
        ["4", "5", "6"],
        ["7", "8", "9"],
        [".", "0", "⌫"]
    ]

    var body: some View {
        VStack(spacing: 10) {
            ForEach(rows, id: \.self) { row in
                HStack(spacing: 10) {
                    ForEach(row, id: \.self) { key in
                        Button {
                            handleKey(key)
                        } label: {
                            Group {
                                if key == "⌫" {
                                    Image(systemName: "delete.left")
                                        .font(.system(size: 20, weight: .medium))
                                } else {
                                    Text(key)
                                        .font(.system(size: 24, weight: .medium, design: .rounded))
                                }
                            }
                            .foregroundStyle(Theme.textPrimary)
                            .frame(maxWidth: .infinity)
                            .frame(height: 54)
                            .background(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .fill(Theme.surfaceElevated)
                            )
                        }
                        .buttonStyle(PressableButtonStyle())
                    }
                }
            }
        }
    }

    private func handleKey(_ key: String) {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
        Haptics.light()
        if key == "⌫" {
            if !amountText.isEmpty {
                amountText.removeLast()
            }
            return
        }

        if key == "." {
            if amountText.contains(".") { return }
            if amountText.isEmpty {
                amountText = "0."
            } else {
                amountText.append(".")
            }
            return
        }

        // Prevent > 2 decimal places
        if let dotIndex = amountText.firstIndex(of: ".") {
            let decimals = amountText[amountText.index(after: dotIndex)...]
            if decimals.count >= 2 { return }
        }

        // Prevent absurd length
        if amountText.count >= 9 { return }

        if amountText == "0" {
            amountText = key
        } else {
            amountText.append(key)
        }
    }
}

/// Subtle empty state for clean black screens.
struct MinimalEmptyState: View {
    let icon: String
    let title: String
    let subtitle: String

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 28, weight: .light))
                .foregroundStyle(Theme.textTertiary)
                .padding(.bottom, 2)

            Text(title)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(Theme.textPrimary)

            Text(subtitle)
                .font(.system(size: 14))
                .foregroundStyle(Theme.textSecondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 260)
        }
        .padding(.vertical, 48)
        .frame(maxWidth: .infinity)
    }
}
