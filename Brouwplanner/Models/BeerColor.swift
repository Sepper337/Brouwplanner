import SwiftUI

struct BeerColor {
    let red: Int
    let green: Int
    let blue: Int
    let alpha: Int

    init(engine: WorkbookEngine) {
        red = Self.channel(engine.double(forKey: CellKey.planner("Y5")))
        green = Self.channel(engine.double(forKey: CellKey.planner("Y8")))
        blue = Self.channel(engine.double(forKey: CellKey.planner("Y11")))
        alpha = Self.channel(engine.double(forKey: CellKey.planner("Y14")))
    }

    private static func channel(_ value: Double?) -> Int {
        guard let value, value.isFinite else {
            return 255
        }
        let clamped = min(255, max(0, value.rounded()))
        return Int(clamped)
    }

    var color: Color {
        Color(
            red: Double(red) / 255,
            green: Double(green) / 255,
            blue: Double(blue) / 255,
            opacity: Double(alpha) / 255
        )
    }

    var hex: String {
        String(format: "#%02X%02X%02X", red, green, blue)
    }
}
