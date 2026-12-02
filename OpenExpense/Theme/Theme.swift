import SwiftUI
import UIKit

enum AppAppearance: String, CaseIterable, Identifiable {
    case system
    case dark
    case light

    var id: String { rawValue }

    var title: String {
        switch self {
        case .system: "System"
        case .dark: "Dark"
        case .light: "Light"
        }
    }

    var uiInterfaceStyle: UIUserInterfaceStyle {
        switch self {
        case .system: .unspecified
        case .dark: .dark
        case .light: .light
        }
    }
}

private final class KeyboardDismissGestureDelegate: NSObject, UIGestureRecognizerDelegate {
    static let shared = KeyboardDismissGestureDelegate()

    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
        var view = touch.view
        while let current = view {
            if current is UITextField || current is UITextView {
                return false
            }
            view = current.superview
        }
        return true
    }

    func gestureRecognizer(
        _ gestureRecognizer: UIGestureRecognizer,
        shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer
    ) -> Bool {
        true
    }
}

@MainActor
@Observable
final class ThemeManager {
    private static let storageKey = "appAppearance"
    private static let keyboardDismissTag = "OpenExpense.KeyboardDismissTap"

    var appearance: AppAppearance {
        didSet {
            UserDefaults.standard.set(appearance.rawValue, forKey: Self.storageKey)
            applyToWindows(animated: true)
        }
    }

    init() {
        let saved = UserDefaults.standard.string(forKey: Self.storageKey)
        self.appearance = saved.flatMap(AppAppearance.init(rawValue:)) ?? .dark
    }

    func applyToWindows(animated: Bool = false) {
        let style = appearance.uiInterfaceStyle
        for scene in UIApplication.shared.connectedScenes {
            guard let windowScene = scene as? UIWindowScene else { continue }
            for window in windowScene.windows {
                installKeyboardDismissTapIfNeeded(on: window)
                if animated {
                    UIView.transition(
                        with: window,
                        duration: 0.2,
                        options: [.transitionCrossDissolve, .allowUserInteraction],
                        animations: {
                            window.overrideUserInterfaceStyle = style
                        }
                    )
                } else {
                    window.overrideUserInterfaceStyle = style
                }
            }
        }
    }

    private func installKeyboardDismissTapIfNeeded(on window: UIWindow) {
        let alreadyInstalled = window.gestureRecognizers?.contains(where: { $0.name == Self.keyboardDismissTag }) ?? false
        guard !alreadyInstalled else { return }
        let tap = UITapGestureRecognizer(target: window, action: #selector(UIView.endEditing(_:)))
        tap.name = Self.keyboardDismissTag
        tap.cancelsTouchesInView = false
        tap.delegate = KeyboardDismissGestureDelegate.shared
        window.addGestureRecognizer(tap)
    }
}

enum Theme {
    // Adaptive minimal palette (pure white in Light Mode, pitch-black OLED in Dark Mode)
    static let background = Color(lightHex: "FFFFFF", darkHex: "000000")
    static let surface = Color(lightHex: "F5F5F7", darkHex: "0D0D0F")
    static let surfaceElevated = Color(lightHex: "EAEAEF", darkHex: "16161A")
    static let border = Color(lightHex: "E2E2E8", darkHex: "222227")
    static let borderSubtle = Color(lightHex: "EBEBF0", darkHex: "18181C")

    static let textPrimary = Color(lightHex: "09090B", darkHex: "FFFFFF")
    static let textSecondary = Color(lightHex: "63636A", darkHex: "8E8E93")
    static let textTertiary = Color(lightHex: "9A9AA3", darkHex: "52525B")

    // High-contrast primary action buttons (black in Light Mode, white in Dark Mode)
    static let buttonPrimaryBg = Color(lightHex: "09090B", darkHex: "FFFFFF")
    static let buttonPrimaryFg = Color(lightHex: "FFFFFF", darkHex: "000000")

    static let accentPositive = Color(lightHex: "059669", darkHex: "34D399")
    static let accentWarning = Color(lightHex: "D97706", darkHex: "FBBF24")
    static let accentDanger = Color(lightHex: "DC2626", darkHex: "F87171")

    // Animations
    static let springSnappy = Animation.spring(response: 0.32, dampingFraction: 0.82)
    static let springSmooth = Animation.spring(response: 0.45, dampingFraction: 0.86)
    static let springBouncy = Animation.spring(response: 0.38, dampingFraction: 0.72)
}

enum Haptics {
    static func light() {
        let generator = UIImpactFeedbackGenerator(style: .light)
        generator.impactOccurred()
    }

    static func medium() {
        let generator = UIImpactFeedbackGenerator(style: .medium)
        generator.impactOccurred()
    }

    static func success() {
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.success)
    }

    static func selection() {
        let generator = UISelectionFeedbackGenerator()
        generator.selectionChanged()
    }
}

extension UIColor {
    convenience init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&int)
        let r, g, b: UInt64
        switch cleaned.count {
        case 6:
            (r, g, b) = ((int >> 16) & 0xFF, (int >> 8) & 0xFF, int & 0xFF)
        default:
            (r, g, b) = (255, 255, 255)
        }
        self.init(
            red: CGFloat(r) / 255,
            green: CGFloat(g) / 255,
            blue: CGFloat(b) / 255,
            alpha: 1
        )
    }
}

extension Color {
    init(hex: String) {
        self.init(uiColor: UIColor(hex: hex))
    }

    init(lightHex: String, darkHex: String) {
        let light = UIColor(hex: lightHex)
        let dark = UIColor(hex: darkHex)
        self.init(uiColor: UIColor { traits in
            traits.userInterfaceStyle == .dark ? dark : light
        })
    }

    func toHex() -> String {
        let uiColor = UIColor(self)
        var r: CGFloat = 0
        var g: CGFloat = 0
        var b: CGFloat = 0
        var a: CGFloat = 0
        guard uiColor.getRed(&r, green: &g, blue: &b, alpha: &a) else {
            return "FFFFFF"
        }
        return String(
            format: "%02X%02X%02X",
            Int(round(max(0, min(1, r)) * 255)),
            Int(round(max(0, min(1, g)) * 255)),
            Int(round(max(0, min(1, b)) * 255))
        )
    }
}

struct PressableButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1.0)
            .opacity(configuration.isPressed ? 0.85 : 1.0)
            .animation(.spring(response: 0.22, dampingFraction: 0.75), value: configuration.isPressed)
    }
}

extension View {
    func dismissKeyboard() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }

    /// Dismisses the iOS keyboard when the user swipes downward, without blocking taps or scrolling.
    func dismissKeyboardOnSwipe() -> some View {
        simultaneousGesture(
            DragGesture(minimumDistance: 20, coordinateSpace: .local)
                .onEnded { value in
                    if value.translation.height > 24 &&
                       abs(value.translation.height) > abs(value.translation.width) {
                        dismissKeyboard()
                    }
                }
        )
    }
}
