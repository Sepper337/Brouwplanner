import SwiftUI

struct BeerColor {
    let red: Int
    let green: Int
    let blue: Int
    let alpha: Int

    init(engine: WorkbookEngine) {
        red = Int(engine.double(forKey: CellKey.planner("Y5")) ?? 255)
        green = Int(engine.double(forKey: CellKey.planner("Y8")) ?? 255)
        blue = Int(engine.double(forKey: CellKey.planner("Y11")) ?? 255)
        alpha = Int(engine.double(forKey: CellKey.planner("Y14")) ?? 255)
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
