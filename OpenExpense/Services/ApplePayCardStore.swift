import Foundation

/// Remembers card/pass names seen from Apple Pay Shortcuts so users can import or assign them with one tap.
enum ApplePayCardStore {
    private static let key = "discoveredApplePayCardNames"

    static var discoveredNames: [String] {
        UserDefaults.standard.stringArray(forKey: key) ?? []
    }

    static func record(_ rawName: String?) {
        guard let cleaned = rawName?.trimmingCharacters(in: .whitespacesAndNewlines),
              !cleaned.isEmpty else {
            return
        }
        var current = discoveredNames
        if !current.contains(where: { $0.caseInsensitiveCompare(cleaned) == .orderedSame }) {
            current.append(cleaned)
            current.sort()
            UserDefaults.standard.set(current, forKey: key)
        }
    }

    static func remove(_ name: String) {
        let updated = discoveredNames.filter { $0.caseInsensitiveCompare(name) != .orderedSame }
        UserDefaults.standard.set(updated, forKey: key)
    }
}
