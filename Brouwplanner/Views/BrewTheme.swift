import SwiftUI
import UIKit

enum BrewTheme {
    static let cornerRadius: CGFloat = 20
    static let spacing: CGFloat = 16

    static let background = adaptive(light: 0xF4F1EA, dark: 0x101820)
    static let surface = adaptive(light: 0xFFFFFF, dark: 0x1C2632)
    static let surfaceAlt = adaptive(light: 0xFFF9F0, dark: 0x24303D)
    static let hero = adaptive(light: 0x17324D, dark: 0x244A64)
    static let heroLight = adaptive(light: 0x244A64, dark: 0x17324D)
    static let accent = adaptive(light: 0xA94F1D, dark: 0xE58A4C)
    static let accentSoft = adaptive(light: 0xF7E4D2, dark: 0x4A3328)
    static let text = adaptive(light: 0x17232D, dark: 0xF4F0E8)
    static let secondaryText = adaptive(light: 0x5B6670, dark: 0xAAB4BE)
    static let border = adaptive(light: 0xDDE2E5, dark: 0x34404C)
    static let green = adaptive(light: 0x2E7D5B, dark: 0x65B891)
    static let greenSoft = adaptive(light: 0xE3F0E8, dark: 0x203D34)
    static let gold = adaptive(light: 0xD9A83E, dark: 0xE7BD5A)
    static let warning = adaptive(light: 0x9A6200, dark: 0xE7BD5A)
    static let warningSoft = adaptive(light: 0xFFF1D6, dark: 0x3D321F)
    static let blue = adaptive(light: 0x3E6B89, dark: 0x7FA8C4)
    static let purple = adaptive(light: 0x75558C, dark: 0xB49AC7)
    static let red = adaptive(light: 0xB84A4A, dark: 0xE07A7A)
    static let onHero = adaptive(light: 0xFFFFFF, dark: 0xF4F0E8)
    static let heroSecondary = adaptive(light: 0xD7E3EA, dark: 0xD7E3EA)
    static let cardShadow = Color.black.opacity(0.05)

    static let heroGradient = LinearGradient(
        colors: [hero, heroLight],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let accentGradient = LinearGradient(
        colors: [accent, gold],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static func accent(for group: String) -> Color {
        let value = group.lowercased()
        if value.contains("hop") {
            return green
        }
        if value.contains("gist") {
            return blue
        }
        if value.contains("mout") || value.contains("suiker") {
            return gold
        }
        if value.contains("additief") || value.contains("kruid") {
            return purple
        }
        return accent
    }

    static func icon(for group: String) -> String {
        let value = group.lowercased()
        if value.contains("hop") {
            return "leaf.fill"
        }
        if value.contains("gist") {
            return "drop.fill"
        }
        if value.contains("mout") || value.contains("suiker") {
            return "cube.fill"
        }
        if value.contains("additief") || value.contains("kruid") {
            return "sparkles"
        }
        if value.contains("bier") {
            return "trappist.glass"
        }
        return "circle.fill"
    }

    private static func adaptive(light: UInt64, dark: UInt64) -> Color {
        Color(uiColor: UIColor { traits in
            UIColor(hex: traits.userInterfaceStyle == .dark ? dark : light)
        })
    }
}

private extension UIColor {
    convenience init(hex: UInt64) {
        let red = CGFloat((hex >> 16) & 0xFF) / 255
        let green = CGFloat((hex >> 8) & 0xFF) / 255
        let blue = CGFloat(hex & 0xFF) / 255
        self.init(red: red, green: green, blue: blue, alpha: 1)
    }
}
