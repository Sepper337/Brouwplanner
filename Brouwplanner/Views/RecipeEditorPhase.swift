import Foundation

enum RecipeEditorPhase: String, CaseIterable, Identifiable, Hashable {
    case overview
    case ingredients
    case process
    case finish

    var id: String {
        rawValue
    }

    var title: String {
        switch self {
        case .overview:
            return "Overzicht"
        case .ingredients:
            return "Ingrediënten"
        case .process:
            return "Brouwproces"
        case .finish:
            return "Afwerking"
        }
    }

    var subtitle: String {
        switch self {
        case .overview:
            return "Basis en voorspelling"
        case .ingredients:
            return "Mout, suiker, hop en additieven"
        case .process:
            return "Maisch, water en volumes"
        case .finish:
            return "Gisting, bottelen en notities"
        }
    }

    var showsOverviewSummary: Bool {
        self == .overview
    }

    var systemImage: String {
        switch self {
        case .overview:
            return "square.grid.2x2.fill"
        case .ingredients:
            return "leaf.fill"
        case .process:
            return "flame.fill"
        case .finish:
            return "checkmark.circle.fill"
        }
    }

    var item: BrewPhaseItem {
        BrewPhaseItem(id: id, title: title, systemImage: systemImage)
    }

    var previous: RecipeEditorPhase? {
        guard let index = Self.allCases.firstIndex(of: self), index > 0 else {
            return nil
        }
        return Self.allCases[index - 1]
    }

    var next: RecipeEditorPhase? {
        guard let index = Self.allCases.firstIndex(of: self), index + 1 < Self.allCases.count else {
            return nil
        }
        return Self.allCases[index + 1]
    }

    static var items: [BrewPhaseItem] {
        allCases.map(\.item)
    }
}
