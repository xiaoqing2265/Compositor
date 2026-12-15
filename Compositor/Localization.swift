import Foundation
import SwiftUI

/// Looks up a localized string from the main bundle's Localizable table, falling back to the English key.
nonisolated func L(_ key: String) -> String {
    Bundle.main.localizedString(forKey: key, value: key, table: nil)
}

/// Looks up a localized format string and formats it with the current locale.
nonisolated func L(_ key: String, _ args: CVarArg...) -> String {
    let format = Bundle.main.localizedString(forKey: key, value: key, table: nil)
    return String(format: format, locale: Locale.current, arguments: args)
}

/// Localizes document history undo/redo action names, including composed names like "New Curves Adjustment".
nonisolated func localizedUndoName(_ name: String) -> String {
    let direct = L(name)
    if direct != name { return direct }
    if name.hasPrefix("New "), name.hasSuffix(" Adjustment") {
        let inner = String(name.dropFirst(4).dropLast(11))
        return L("New %@ Adjustment", L(inner))
    }
    if name.hasPrefix("Edit "), name.hasSuffix(" Adjustment") {
        let inner = String(name.dropFirst(5).dropLast(11))
        return L("Edit %@ Adjustment", L(inner))
    }
    if name.hasPrefix("Edit ") {
        let inner = String(name.dropFirst(5))
        return L("Edit %@", L(inner))
    }
    if name.hasPrefix("Align ") {
        let inner = String(name.dropFirst(6))
        return L("Align %@", L(inner))
    }
    if name.hasPrefix("Distribute ") {
        let inner = String(name.dropFirst(11))
        return L("Distribute %@", L(inner))
    }
    if name.hasPrefix("Add ") {
        let inner = String(name.dropFirst(4))
        return L("Add %@", L(inner))
    }
    if name.hasPrefix("Remove ") {
        let inner = String(name.dropFirst(7))
        return L("Remove %@", L(inner))
    }
    if name.hasPrefix("Toggle ") {
        let inner = String(name.dropFirst(7))
        return L("Toggle %@", L(inner))
    }
    if name.hasPrefix("Delete ") {
        let inner = String(name.dropFirst(7))
        return L("Delete %@", L(inner))
    }
    return direct
}
