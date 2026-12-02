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

/// Represents the active time window across Overview, Spending, and Income.
enum DateRangeFilter: Equatable {
    case month(Date)
    case last3Months
    case last6Months
    case year(Int)
    case allTime
    case custom(start: Date, end: Date)

    static var currentMonth: DateRangeFilter {
        .month(.now)
    }

    var isSingleMonth: Bool {
        if case .month = self { return true }
        return false
    }

    var shortTitle: String {
        let cal = Calendar.current
        switch self {
        case .month(let date):
            let f = DateFormatter()
            f.dateFormat = "MMMM yyyy"
            return f.string(from: date)
        case .last3Months:
            return "Last 3 Months"
        case .last6Months:
            return "Last 6 Months"
        case .year(let yr):
            return "\(yr)"
        case .allTime:
            return "All Time"
        case .custom(let start, let end):
            let f = DateFormatter()
            f.dateFormat = cal.isDate(start, equalTo: end, toGranularity: .year) ? "MMM d" : "MMM d, yy"
            return "\(f.string(from: start)) – \(f.string(from: end))"
        }
    }

    var periodCaption: String {
        switch self {
        case .month: "THIS MONTH"
        case .last3Months: "LAST 3 MONTHS"
        case .last6Months: "LAST 6 MONTHS"
        case .year(let yr): "YEAR \(yr)"
        case .allTime: "ALL TIME"
        case .custom: "CUSTOM RANGE"
        }
    }

    func contains(_ date: Date) -> Bool {
        let cal = Calendar.current
        switch self {
        case .month(let target):
            return cal.isDate(date, equalTo: target, toGranularity: .month)
        case .last3Months:
            let start = cal.date(byAdding: .month, value: -2, to: cal.startOfMonth(for: .now)) ?? .distantPast
            return date >= start && date <= .now
        case .last6Months:
            let start = cal.date(byAdding: .month, value: -5, to: cal.startOfMonth(for: .now)) ?? .distantPast
            return date >= start && date <= .now
        case .year(let yr):
            return cal.component(.year, from: date) == yr
        case .allTime:
            return true
        case .custom(let start, let end):
            let s = cal.startOfDay(for: min(start, end))
            let e = cal.date(byAdding: DateComponents(day: 1, second: -1), to: cal.startOfDay(for: max(start, end))) ?? max(start, end)
            return date >= s && date <= e
        }
    }

    var canStep: Bool {
        switch self {
        case .month, .year: return true
        default: return false
        }
    }

    var canStepForward: Bool {
        let cal = Calendar.current
        switch self {
        case .month(let date):
            return !cal.isDate(date, equalTo: .now, toGranularity: .month)
        case .year(let yr):
            return yr < cal.component(.year, from: .now)
        default:
            return false
        }
    }

    func stepped(by delta: Int) -> DateRangeFilter {
        let cal = Calendar.current
        switch self {
        case .month(let date):
            let next = cal.date(byAdding: .month, value: delta, to: date) ?? date
            return .month(next)
        case .year(let yr):
            return .year(yr + delta)
        default:
            return self
        }
    }

    var referenceYear: Int {
        let cal = Calendar.current
        switch self {
        case .month(let d): return cal.component(.year, from: d)
        case .year(let yr): return yr
        case .custom(_, let end): return cal.component(.year, from: end)
        default: return cal.component(.year, from: .now)
        }
    }
}

private extension Calendar {
    func startOfMonth(for date: Date) -> Date {
        let comps = dateComponents([.year, .month], from: date)
        return self.date(from: comps) ?? date
    }
}

/// Interactive date range switcher: step with arrows or tap the full date label to pick longer ranges or custom dates.
struct DateRangeSwitcher: View {
    @Binding var range: DateRangeFilter
    @State private var showPickerSheet = false

    var body: some View {
        HStack(spacing: 10) {
            if range.canStep {
                Button {
                    Haptics.selection()
                    withAnimation(Theme.springSnappy) {
                        range = range.stepped(by: -1)
                    }
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Theme.textSecondary)
                        .frame(width: 30, height: 30)
                        .background(Theme.surfaceElevated, in: Circle())
                }
                .buttonStyle(PressableButtonStyle())
            }

            Button {
                Haptics.light()
                showPickerSheet = true
            } label: {
                Text(range.shortTitle)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
                    .contentTransition(.numericText())
            }
            .buttonStyle(.plain)

            if range.canStep {
                Button {
                    Haptics.selection()
                    withAnimation(Theme.springSnappy) {
                        range = range.stepped(by: 1)
                    }
                } label: {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(range.canStepForward ? Theme.textSecondary : Theme.textTertiary)
                        .frame(width: 30, height: 30)
                        .background(Theme.surfaceElevated, in: Circle())
                }
                .buttonStyle(PressableButtonStyle())
                .disabled(!range.canStepForward)
            }
        }
        .sheet(isPresented: $showPickerSheet) {
            DateRangePickerSheet(range: $range)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
                .presentationBackground(Theme.background)
        }
    }
}

struct DateRangePickerSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var range: DateRangeFilter

    @State private var customStart: Date
    @State private var customEnd: Date
    @State private var showCustomDates = false

    init(range: Binding<DateRangeFilter>) {
        _range = range
        if case .custom(let s, let e) = range.wrappedValue {
            _customStart = State(initialValue: s)
            _customEnd = State(initialValue: e)
            _showCustomDates = State(initialValue: true)
        } else {
            let start = Calendar.current.date(byAdding: .day, value: -30, to: .now) ?? .now
            _customStart = State(initialValue: start)
            _customEnd = State(initialValue: .now)
        }
    }

    private var currentYear: Int {
        Calendar.current.component(.year, from: .now)
    }

    private var lastMonthDate: Date {
        Calendar.current.date(byAdding: .month, value: -1, to: .now) ?? .now
    }

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 20) {
                    Text("QUICK RANGES")
                        .font(.system(size: 11, weight: .semibold))
                        .tracking(1.1)
                        .foregroundStyle(Theme.textSecondary)
                        .padding(.leading, 4)

                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                        presetButton("This Month", isSelected: isThisMonth) {
                            apply(.month(.now))
                        }
                        presetButton("Last Month", isSelected: isLastMonth) {
                            apply(.month(lastMonthDate))
                        }
                        presetButton("Last 3 Months", isSelected: range == .last3Months) {
                            apply(.last3Months)
                        }
                        presetButton("Last 6 Months", isSelected: range == .last6Months) {
                            apply(.last6Months)
                        }
                        presetButton("Year \(currentYear)", isSelected: range == .year(currentYear)) {
                            apply(.year(currentYear))
                        }
                        presetButton("All Time", isSelected: range == .allTime) {
                            apply(.allTime)
                        }
                    }

                    MinimalCard(padding: 16, cornerRadius: 18) {
                        VStack(alignment: .leading, spacing: 14) {
                            HStack {
                                Text("Custom Date Range")
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundStyle(Theme.textPrimary)
                                Spacer()
                                Toggle("", isOn: $showCustomDates.animation(Theme.springSnappy))
                                    .labelsHidden()
                                    .tint(Theme.accentPositive)
                            }

                            if showCustomDates {
                                Divider().background(Theme.borderSubtle)
                                DatePicker("From", selection: $customStart, in: ...Date.now, displayedComponents: [.date])
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundStyle(Theme.textSecondary)

                                Divider().background(Theme.borderSubtle)
                                DatePicker("To", selection: $customEnd, in: customStart...Date.now, displayedComponents: [.date])
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundStyle(Theme.textSecondary)

                                Button {
                                    apply(.custom(start: customStart, end: customEnd))
                                } label: {
                                    Text("Apply Custom Range")
                                        .font(.system(size: 14, weight: .semibold))
                                        .foregroundStyle(Theme.buttonPrimaryFg)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 12)
                                        .background(Theme.buttonPrimaryBg, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                                }
                                .buttonStyle(PressableButtonStyle())
                                .padding(.top, 4)
                            }
                        }
                    }
                }
                .padding(20)
            }
            .background(Theme.background)
            .navigationTitle("Time Period")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                        .foregroundStyle(Theme.textSecondary)
                }
            }
        }
    }

    private var isThisMonth: Bool {
        if case .month(let d) = range {
            return Calendar.current.isDate(d, equalTo: .now, toGranularity: .month)
        }
        return false
    }

    private var isLastMonth: Bool {
        if case .month(let d) = range {
            return Calendar.current.isDate(d, equalTo: lastMonthDate, toGranularity: .month)
        }
        return false
    }

    private func presetButton(_ title: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(isSelected ? Theme.buttonPrimaryFg : Theme.textPrimary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 13)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(isSelected ? Theme.buttonPrimaryBg : Theme.surface)
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .strokeBorder(isSelected ? Color.clear : Theme.border, lineWidth: 0.75)
                        )
                )
        }
        .buttonStyle(PressableButtonStyle())
    }

    private func apply(_ newRange: DateRangeFilter) {
        Haptics.selection()
        withAnimation(Theme.springSnappy) {
            range = newRange
        }
        dismiss()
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
