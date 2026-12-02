import SwiftData
import SwiftUI

enum CardFilter: Equatable {
    case all
    case card(UUID)
    case unassigned
}

enum AppTab: Int, CaseIterable {
    case overview
    case spending
    case income
    case settings

    var title: String {
        switch self {
        case .overview: "Overview"
        case .spending: "Spending"
        case .income: "Income"
        case .settings: "Settings"
        }
    }

    var icon: String {
        switch self {
        case .overview: "square.grid.2x2"
        case .spending: "arrow.up.right"
        case .income: "arrow.down.left"
        case .settings: "slider.horizontal.3"
        }
    }
}

struct RootTabView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false

    @State private var selectedTab: AppTab = .overview
    @State private var dateRange: DateRangeFilter = .currentMonth
    @State private var spendingCategoryFilter: UUID?
    @State private var spendingCardFilter: CardFilter = .all
    @State private var showAddExpense = false
    @State private var showAddIncome = false
    @Namespace private var tabNamespace

    var body: some View {
        ZStack(alignment: .bottom) {
            Theme.background.ignoresSafeArea()

            TabView(selection: $selectedTab) {
                OverviewView(
                    dateRange: $dateRange,
                    onSelectCardFilter: { filter in
                        spendingCardFilter = filter
                        spendingCategoryFilter = nil
                        switchTab(to: .spending)
                    },
                    onSelectCategory: { categoryID in
                        spendingCategoryFilter = categoryID
                        spendingCardFilter = .all
                        switchTab(to: .spending)
                    }
                )
                .tag(AppTab.overview)

                SpendingView(
                    dateRange: $dateRange,
                    selectedCategoryID: $spendingCategoryFilter,
                    cardFilter: $spendingCardFilter
                )
                .tag(AppTab.spending)

                IncomeView(dateRange: $dateRange)
                    .tag(AppTab.income)

                SettingsView(onReplayTutorial: {
                    selectedTab = .overview
                    withAnimation(Theme.springSnappy) {
                        hasCompletedOnboarding = false
                    }
                })
                .tag(AppTab.settings)
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .ignoresSafeArea(edges: .bottom)
            .onChange(of: selectedTab) { _, _ in
                Haptics.selection()
            }

            floatingDock
                .padding(.horizontal, 20)
                .padding(.bottom, 10)

            if !hasCompletedOnboarding {
                OnboardingView(selectedTab: $selectedTab) {
                    withAnimation(Theme.springSnappy) {
                        hasCompletedOnboarding = true
                    }
                }
                .transition(.opacity)
                .zIndex(10)
            }
        }
        .sheet(isPresented: $showAddExpense) {
            AddExpenseSheet()
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
                .presentationBackground(Theme.background)
        }
        .sheet(isPresented: $showAddIncome) {
            AddIncomeSheet()
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
                .presentationBackground(Theme.background)
        }
        .onAppear {
            RecurringService.processDueRecurringExpenses(in: modelContext)
            Task {
                await ExchangeRateService.refreshRatesIfNeeded()
            }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                RecurringService.processDueRecurringExpenses(in: modelContext)
            }
        }
    }

    private func switchTab(to target: AppTab) {
        guard target != selectedTab else { return }
        Haptics.selection()
        if abs(target.rawValue - selectedTab.rawValue) == 1 {
            withAnimation(.easeInOut(duration: 0.24)) {
                selectedTab = target
            }
        } else {
            // Jump directly when skipping pages (e.g. 1 → 4) to avoid flashing intermediate tabs
            selectedTab = target
        }
    }

    private var floatingDock: some View {
        HStack(spacing: 12) {
            HStack(spacing: 4) {
                ForEach(AppTab.allCases, id: \.self) { tab in
                    let isSelected = selectedTab == tab
                    Button {
                        if tab == .spending {
                            spendingCardFilter = .all
                            spendingCategoryFilter = nil
                        }
                        switchTab(to: tab)
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: tab.icon)
                                .font(.system(size: 14, weight: .semibold))
                            if isSelected {
                                Text(tab.title)
                                    .font(.system(size: 13, weight: .semibold))
                                    .transition(.opacity.combined(with: .scale(scale: 0.9)))
                            }
                        }
                        .foregroundStyle(isSelected ? Theme.buttonPrimaryFg : Theme.textSecondary)
                        .padding(.horizontal, isSelected ? 16 : 14)
                        .padding(.vertical, 11)
                        .background {
                            if isSelected {
                                Capsule()
                                    .fill(Theme.buttonPrimaryBg)
                                    .matchedGeometryEffect(id: "ACTIVE_TAB", in: tabNamespace)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(5)
            .background(
                Capsule()
                    .fill(Theme.surface.opacity(0.96))
                    .overlay(
                        Capsule()
                            .strokeBorder(Theme.border, lineWidth: 0.8)
                    )
                    .shadow(color: .black.opacity(0.65), radius: 20, y: 8)
            )

            if selectedTab != .settings {
                Button {
                    Haptics.medium()
                    if selectedTab == .income {
                        showAddIncome = true
                    } else {
                        showAddExpense = true
                    }
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(Theme.buttonPrimaryFg)
                        .frame(width: 52, height: 52)
                        .background(
                            Circle()
                                .fill(Theme.buttonPrimaryBg)
                                .shadow(color: Theme.textPrimary.opacity(0.15), radius: 14, y: 4)
                        )
                }
                .buttonStyle(PressableButtonStyle())
                .transition(.scale.combined(with: .opacity))
            }
        }
        .animation(Theme.springSnappy, value: selectedTab)
    }
}
