import SwiftUI
import XCTest
@testable import Brouwplanner

final class DesignSystemTests: XCTestCase {
    func testRecipePhasesHaveCompleteNavigation() {
        let phases = RecipeEditorPhase.allCases
        XCTAssertEqual(phases.map(\.id), ["overview", "ingredients", "process", "finish"])
        XCTAssertEqual(phases.map(\.title), ["Overzicht", "Ingrediënten", "Brouwproces", "Afwerking"])
        XCTAssertNil(phases.first?.previous)
        XCTAssertNil(phases.last?.next)

        for (index, phase) in phases.enumerated() {
            XCTAssertFalse(phase.subtitle.isEmpty)
            XCTAssertFalse(phase.systemImage.isEmpty)
            XCTAssertEqual(phase.previous?.id, index > 0 ? phases[index - 1].id : nil)
            XCTAssertEqual(phase.next?.id, index + 1 < phases.count ? phases[index + 1].id : nil)
        }
        XCTAssertEqual(Set(RecipeEditorPhase.items.map(\.id)).count, phases.count)
    }

    func testOnlyOverviewPhaseShowsSummary() {
        let phases = RecipeEditorPhase.allCases.filter(\.showsOverviewSummary)
        XCTAssertEqual(phases.map(\.id), ["overview"])
    }

    func testHelpPhasesAreUniqueAndAccessible() {
        let phases = HelpPhase.allCases
        XCTAssertEqual(phases.map(\.id), ["start", "tools", "data"])
        XCTAssertEqual(phases.map(\.title), ["Start", "Tools", "Gegevens"])
        XCTAssertEqual(Set(HelpPhase.items.map(\.id)).count, phases.count)
        for phase in phases {
            XCTAssertFalse(phase.systemImage.isEmpty)
            XCTAssertFalse(phase.item.title.isEmpty)
        }
    }

    func testTabTitlesAreDistinctAndClear() {
        XCTAssertEqual(
            AppTab.allCases.map(\.title),
            ["Recepten", "Bewerken", "Checklist", "Brouwstaat", "Catalogus", "Hulp"]
        )
        XCTAssertEqual(Set(AppTab.allCases.map(\.title)).count, AppTab.allCases.count)
    }

    func testMetricHelpIsAvailableForKeyMetrics() {
        let help = BrewMetricHelp.call(for: CellKey.planner("K12"))
        XCTAssertFalse(help?.interpretation.isEmpty ?? true)
        XCTAssertFalse(help?.detail.isEmpty ?? true)
        XCTAssertNil(BrewMetricHelp.call(for: CellKey.planner("Z999")))
        XCTAssertNil(BrewMetricHelp.call(for: nil))
    }

    func testAdaptiveColumnCountUsesAvailableWidthAndCaps() {
        XCTAssertEqual(BrewLayout.columnCount(width: 320, minimumColumnWidth: 280, maximumColumnCount: 3, spacing: 16), 1)
        XCTAssertEqual(BrewLayout.columnCount(width: 640, minimumColumnWidth: 280, maximumColumnCount: 3, spacing: 16), 2)
        XCTAssertEqual(BrewLayout.columnCount(width: 1200, minimumColumnWidth: 280, maximumColumnCount: 3, spacing: 16), 3)
        XCTAssertEqual(BrewLayout.columnCount(width: 1200, minimumColumnWidth: 280, maximumColumnCount: 2, spacing: 16), 2)
        let cappedWidth = BrewLayout.maximumGridWidth(minimumColumnWidth: 280, maximumColumnCount: 3, spacing: 16)
        XCTAssertEqual(cappedWidth, 1167, accuracy: 0.0001)
        XCTAssertEqual(BrewLayout.columnCount(width: cappedWidth, minimumColumnWidth: 280, maximumColumnCount: 10, spacing: 16), 3)
        XCTAssertEqual(BrewLayout.columnCount(width: cappedWidth + 1, minimumColumnWidth: 280, maximumColumnCount: 10, spacing: 16), 4)
    }

    func testAdaptiveColumnCountFailsClosedForInvalidValues() {
        XCTAssertEqual(BrewLayout.columnCount(width: 0, minimumColumnWidth: 280, maximumColumnCount: 3), 1)
        XCTAssertEqual(BrewLayout.columnCount(width: .infinity, minimumColumnWidth: 280, maximumColumnCount: 3), 1)
        XCTAssertEqual(BrewLayout.columnCount(width: .nan, minimumColumnWidth: 280, maximumColumnCount: 3), 1)
        XCTAssertEqual(BrewLayout.columnCount(width: 640, minimumColumnWidth: 0, maximumColumnCount: 3), 1)
        XCTAssertEqual(BrewLayout.columnCount(width: 640, minimumColumnWidth: 280, maximumColumnCount: 0), 1)
        XCTAssertEqual(BrewLayout.columnCount(width: 640, minimumColumnWidth: 280, maximumColumnCount: 3, spacing: -1), 1)
        XCTAssertEqual(BrewLayout.columnCount(width: .greatestFiniteMagnitude, minimumColumnWidth: 0.001, maximumColumnCount: 3), 3)
    }

    func testDynamicTypeReducesAdaptiveColumns() {
        XCTAssertFalse(BrewLayout.prefersSingleColumn(for: .large))
        XCTAssertTrue(BrewLayout.prefersSingleColumn(for: .xxxLarge))
        XCTAssertTrue(BrewLayout.prefersSingleColumn(for: .accessibility1))
        XCTAssertEqual(BrewLayout.minimumColumnWidth(200, for: .large), 200)
        XCTAssertEqual(BrewLayout.minimumColumnWidth(200, for: .xLarge), 230, accuracy: 0.0001)
    }

    func testContentPaddingFollowsSizeClass() {
        XCTAssertEqual(BrewLayout.contentPadding(for: .compact), BrewLayout.compactPagePadding)
        XCTAssertEqual(BrewLayout.contentPadding(for: .regular), BrewLayout.regularPagePadding)
        XCTAssertEqual(BrewLayout.contentPadding(for: nil), BrewLayout.compactPagePadding)
        XCTAssertEqual(BrewLayout.visualWidth(for: .compact), BrewLayout.visualContentWidth)
        XCTAssertEqual(BrewLayout.visualWidth(for: .regular), BrewLayout.wideVisualContentWidth)
    }

    func testCatalogCategoryIconsHaveStableMapping() {
        XCTAssertEqual(BrewTheme.icon(for: "Hop"), "leaf.fill")
        XCTAssertEqual(BrewTheme.icon(for: "Gisten"), "drop.fill")
        XCTAssertEqual(BrewTheme.icon(for: "Mouten en granen"), "cube.fill")
        XCTAssertEqual(BrewTheme.icon(for: "Suikers en extracten"), "cube.fill")
        XCTAssertEqual(BrewTheme.icon(for: "Kruiden en additieven"), "sparkles")
        XCTAssertEqual(BrewTheme.icon(for: "Bieren"), "trappist.glass")
        XCTAssertEqual(BrewTheme.icon(for: "Mijn ingrediënten"), "circle.fill")
    }
}
