import Foundation

enum BrewChecklistPhase: String, CaseIterable, Identifiable {
    case pre = "PRE"
    case mash = "MAISCH"
    case filter = "FILTER"
    case boil = "KOKEN"
    case ferment = "GIST"
    case clean = "KUISEN"

    var id: String {
        rawValue
    }

    var title: String {
        switch self {
        case .pre:
            return "Voorbereiden"
        case .mash:
            return "Maischen"
        case .filter:
            return "Filteren"
        case .boil:
            return "Koken & koelen"
        case .ferment:
            return "Gisten"
        case .clean:
            return "Kuizen"
        }
    }

    var systemImage: String {
        switch self {
        case .pre:
            return "square.stack.fill"
        case .mash:
            return "flame.fill"
        case .filter:
            return "line.3.horizontal.decrease"
        case .boil:
            return "timer"
        case .ferment:
            return "circle.fill"
        case .clean:
            return "sparkles"
        }
    }
}

enum BrewChecklistEquipment: String, CaseIterable, Identifiable {
    case mash = "B"
    case filter = "C"
    case sparge = "D"
    case fermenter = "E"
    case misc = "F"

    var id: String {
        rawValue
    }

    var title: String {
        switch self {
        case .mash:
            return "maischketel/kookketel"
        case .filter:
            return "filterkuip"
        case .sparge:
            return "spoelwaterketel"
        case .fermenter:
            return "gisttank"
        case .misc:
            return "varia"
        }
    }

    var shortTitle: String {
        switch self {
        case .mash:
            return "Maisch/kook"
        case .filter:
            return "Filterkuip"
        case .sparge:
            return "Spoelwater"
        case .fermenter:
            return "Gisttank"
        case .misc:
            return "Varia"
        }
    }

    var systemImage: String {
        switch self {
        case .mash:
            return "flame.fill"
        case .filter:
            return "line.3.horizontal.decrease"
        case .sparge:
            return "drop.fill"
        case .fermenter:
            return "circle.fill"
        case .misc:
            return "ellipsis.circle.fill"
        }
    }
}

struct BrewChecklistItem: Identifiable, Equatable {
    let id: String
    let phase: BrewChecklistPhase
    let equipment: BrewChecklistEquipment
    let title: String

    init(_ id: String, _ phase: BrewChecklistPhase, _ equipment: BrewChecklistEquipment, _ title: String) {
        self.id = id
        self.phase = phase
        self.equipment = equipment
        self.title = title
    }
}

enum BrewChecklistCatalog {
    static let items = [
        BrewChecklistItem("B2", .pre, .mash, "uitkuisen water/dreft"),
        BrewChecklistItem("C2", .pre, .filter, "uitkuisen water/dreft"),
        BrewChecklistItem("D2", .pre, .sparge, "uitkuisen water/dreft"),
        BrewChecklistItem("E2", .pre, .fermenter, "(uitkuisen lactoclean)"),
        BrewChecklistItem("B4", .pre, .mash, "gasfles aansluiten"),
        BrewChecklistItem("D4", .pre, .sparge, "gasfles aansluiten"),
        BrewChecklistItem("B5", .pre, .mash, "vullen met water"),
        BrewChecklistItem("B6", .pre, .mash, "opwarmen tot aangegeven temp"),
        BrewChecklistItem("B7", .pre, .mash, "mout storten 10' eiwitrust"),
        BrewChecklistItem("B9", .mash, .mash, "roeren/opwarmen tot ±63°C"),
        BrewChecklistItem("D9", .mash, .sparge, "vullen met water"),
        BrewChecklistItem("B10", .mash, .mash, "β-amylaserust: vuur doven"),
        BrewChecklistItem("D10", .mash, .sparge, "opwarmen"),
        BrewChecklistItem("B12", .mash, .mash, "roeren/opwarmen tot ±72°C"),
        BrewChecklistItem("B13", .mash, .mash, "α-amylaserust: vuur doven"),
        BrewChecklistItem("B15", .mash, .mash, "lepeltje wort afnemen (jodiumtest)"),
        BrewChecklistItem("F15", .mash, .misc, "jodiumtest"),
        BrewChecklistItem("B16", .mash, .mash, "roeren/opwarmen tot ±78°C"),
        BrewChecklistItem("C16", .mash, .filter, "voorverwarmen (meet x l water)"),
        BrewChecklistItem("B17", .mash, .mash, "±78°C: vuur doven"),
        BrewChecklistItem("D17", .mash, .sparge, "80°C: vuur doven"),
        BrewChecklistItem("F17", .mash, .misc, "evtl jodiumtest herhalen"),
        BrewChecklistItem("C19", .filter, .filter, "voorverwarmwater laten staan"),
        BrewChecklistItem("C20", .filter, .filter, "filterbed maken"),
        BrewChecklistItem("E20", .filter, .fermenter, "desinfecteren peroxide"),
        BrewChecklistItem("B21", .filter, .mash, "uitkuisen"),
        BrewChecklistItem("C21", .filter, .filter, "10' rusten"),
        BrewChecklistItem("B22", .filter, .mash, "hopfilter plaatsen"),
        BrewChecklistItem("C22", .filter, .filter, "start filteren"),
        BrewChecklistItem("F22", .filter, .misc, "hop/kruiden afwegen"),
        BrewChecklistItem("B24", .boil, .mash, "vullen met gefilterde wort & opwarmen"),
        BrewChecklistItem("C24", .boil, .filter, "aanlengen met resterende spoelwater"),
        BrewChecklistItem("D24", .boil, .sparge, "gasfles ontkoppelen"),
        BrewChecklistItem("F24", .boil, .misc, "tussentijdse densiteitsmetingen"),
        BrewChecklistItem("B25", .boil, .mash, "tijdens koken hop/kruiden toevoegen"),
        BrewChecklistItem("C25", .boil, .filter, "(- volume voorverwarmwater!)"),
        BrewChecklistItem("E25", .boil, .fermenter, "schudden/draaien"),
        BrewChecklistItem("F25", .boil, .misc, "korrelgist activeren"),
        BrewChecklistItem("B27", .boil, .mash, "koelspiraal toevoegen"),
        BrewChecklistItem("F27", .boil, .misc, "koelspiraal aansluiten"),
        BrewChecklistItem("B28", .boil, .mash, "vuur doven na totale kooktijd"),
        BrewChecklistItem("B29", .boil, .mash, "afkoelen met spiraal tot ±26°C"),
        BrewChecklistItem("B31", .boil, .mash, "gasfles ontkoppelen"),
        BrewChecklistItem("F31", .boil, .misc, "fles/trechter/waterslot desinf lactoclean in emmer"),
        BrewChecklistItem("B32", .boil, .mash, "10' rust: uitvlokking"),
        BrewChecklistItem("E32", .boil, .fermenter, "3x uitspoelen water"),
        BrewChecklistItem("F32", .boil, .misc, "water voor waterslot koken"),
        BrewChecklistItem("F33", .ferment, .misc, "wort afnemen in maatcilinder"),
        BrewChecklistItem("F34", .ferment, .misc, "wort afnemen in fles"),
        BrewChecklistItem("E35", .ferment, .fermenter, "vullen met beluchte wort"),
        BrewChecklistItem("F35", .ferment, .misc, "wort beluchten in emmer"),
        BrewChecklistItem("E36", .ferment, .fermenter, "gist toevoegen"),
        BrewChecklistItem("F36", .ferment, .misc, "waterslot koken"),
        BrewChecklistItem("E37", .ferment, .fermenter, "waterslot aanbrengen"),
        BrewChecklistItem("E38", .ferment, .fermenter, "in gistkast plaatsen"),
        BrewChecklistItem("F38", .ferment, .misc, "densiteitsmeting (& pH-meting)"),
        BrewChecklistItem("F39", .ferment, .misc, "labogisting opstarten"),
        BrewChecklistItem("B43", .clean, .mash, "uitkuisen"),
        BrewChecklistItem("C43", .clean, .filter, "uitkuisen"),
        BrewChecklistItem("D43", .clean, .sparge, "uitkuisen"),
        BrewChecklistItem("F43", .clean, .misc, "vloer/materialen kuisen"),
    ]

    static let itemIDs = Set(items.map(\.id))

    static func items(for phase: BrewChecklistPhase) -> [BrewChecklistItem] {
        items.filter { $0.phase == phase }
    }

    static func completedCount(completedIDs: Set<String>) -> Int {
        items.filter { completedIDs.contains($0.id) }.count
    }
}
