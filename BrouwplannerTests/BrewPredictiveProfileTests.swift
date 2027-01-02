import XCTest
@testable import Brouwplanner

final class BrewPredictiveProfileTests: XCTestCase {
    func testFlavorWheelContainsAllNotesWithUniqueIDs() {
        let notes = BrewFlavorNote.allCases
        XCTAssertEqual(notes.count, 18)
        XCTAssertEqual(Set(notes.map(\.id)).count, 18)
        XCTAssertEqual(Set(notes.map(\.title)).count, 18)
        for family in [BrewProfileFamily.malt, .hop, .yeast] {
            XCTAssertEqual(BrewFlavorNote.notes(for: family).count, 6)
            XCTAssertEqual(BrewFlavorNote.notes(for: family, ring: 2).count, 3)
            XCTAssertEqual(BrewFlavorNote.notes(for: family, ring: 3).count, 3)
        }
    }

    func testEmptyRecipeHasFiniteAxesAndNoInventedFlavorLinks() throws {
        let engine = try TestSupport.makeEngine()
        engine.reset()
        let profile = BrewPredictiveProfile(engine: engine)

        XCTAssertEqual(profile.axes.map(\.id), ["bitterness", "sweetness", "hopAroma", "alcohol", "carbonation", "color"])
        XCTAssertEqual(profile.axes.count, 6)
        for axis in profile.axes {
            XCTAssertFalse(axis.displayValue.isEmpty)
            if let value = axis.value {
                XCTAssertTrue(value.isFinite)
                XCTAssertTrue((0...1).contains(value), "\(axis.id): \(value)")
            }
        }
        XCTAssertEqual(profile.axis(id: "hopAroma")?.displayValue, "—")
        XCTAssertFalse(profile.hasCompleteRadar)
        XCTAssertTrue(profile.predictions.isEmpty)
        XCTAssertTrue(profile.links.isEmpty)
        XCTAssertEqual(profile.waterSubtitle, "zuiver")
        XCTAssertEqual(profile.yeastSubtitle, "fruity / esters")
    }

    func testRepresentativeRecipePredictsNotesSourcesRadarAndFlow() throws {
        let engine = try TestSupport.makeEngine()
        engine.reset(with: [
            CellKey.planner("B3"): .number(20),
            CellKey.planner("A8"): .string("Chocolademout (Mout roost 900)"),
            CellKey.planner("D8"): .number(1),
            CellKey.planner("C8"): .number(900),
            CellKey.planner("H8"): .number(20),
            CellKey.planner("A9"): .string("Pilsmout 3"),
            CellKey.planner("D9"): .number(4),
            CellKey.planner("C9"): .number(3),
            CellKey.planner("H9"): .number(80),
            CellKey.planner("A36"): .string("Citra (U)"),
            CellKey.planner("C36"): .number(50),
            CellKey.planner("E36"): .string("koud"),
            CellKey.planner("D3"): .string("3068 Weihenstephan Weizen"),
            CellKey.planner("G3"): .string("Kruidige Weizen met kruidnagel, vanille en banaan."),
            CellKey.planner("C44"): .string("17...22"),
            CellKey.planner("G35"): .string("Calciumchloride"),
            CellKey.planner("J35"): .number(2),
            CellKey.planner("K35"): .string("g"),
            CellKey.planner("F43"): .number(45),
            CellKey.planner("I25"): .number(3),
            CellKey.planner("B56"): .number(0.06),
            CellKey.planner("B55"): .number(7),
            CellKey.planner("F26"): .number(30),
        ])
        let profile = BrewPredictiveProfile(engine: engine)

        for note in [BrewFlavorNote.chocolate, .citrus, .tropical, .banana] {
            let prediction = try XCTUnwrap(profile.prediction(for: note), note.title)
            XCTAssertTrue(prediction.intensity.isFinite)
            XCTAssertTrue((0...1).contains(prediction.intensity))
            XCTAssertFalse(prediction.sources.isEmpty)
        }
        XCTAssertTrue(profile.prediction(for: .chocolate)?.sources.contains { $0.name == "Chocolademout (Mout roost 900)" } ?? false)
        XCTAssertTrue(profile.prediction(for: .citrus)?.sources.contains { $0.name == "Citra (U)" } ?? false)
        XCTAssertTrue(profile.prediction(for: .banana)?.sources.contains { $0.name == "3068 Weihenstephan Weizen" } ?? false)
        XCTAssertEqual(profile.waterSubtitle, "mineraal")
        XCTAssertTrue(profile.links.contains { $0.sourceName == "Calciumchloride" && $0.targetID == "water-mineraal" })
        XCTAssertTrue(profile.links.contains { $0.sourceName == "Citra (U)" && $0.targetID == "citrus" })
        XCTAssertTrue(profile.links.allSatisfy { $0.weight.isFinite && $0.weight > 0 && $0.weight <= 1 })
        XCTAssertTrue(profile.links.allSatisfy { !$0.sourceName.isEmpty && !$0.targetTitle.isEmpty })

        XCTAssertTrue(profile.hasCompleteRadar)
        XCTAssertEqual(try XCTUnwrap(profile.axis(id: "bitterness")?.value), 0.45, accuracy: 0.0001)
        XCTAssertEqual(try XCTUnwrap(profile.axis(id: "sweetness")?.value), 0.3, accuracy: 0.0001)
        XCTAssertEqual(try XCTUnwrap(profile.axis(id: "hopAroma")?.value), 0.5, accuracy: 0.0001)
        XCTAssertEqual(try XCTUnwrap(profile.axis(id: "alcohol")?.value), 0.5, accuracy: 0.0001)
        XCTAssertEqual(try XCTUnwrap(profile.axis(id: "carbonation")?.value), 0.7, accuracy: 0.0001)
        XCTAssertEqual(try XCTUnwrap(profile.axis(id: "color")?.value), 30 * 0.508 / 40, accuracy: 0.0001)
        XCTAssertTrue(profile.axes.allSatisfy { $0.displayValue != "—" })
    }

    func testMissingHopTimingOrVolumeDoesNotInventAroma() throws {
        let engine = try TestSupport.makeEngine()
        engine.reset(with: [
            CellKey.planner("B3"): .number(20),
            CellKey.planner("A36"): .string("Citra (U)"),
            CellKey.planner("C36"): .number(50),
        ])
        var profile = BrewPredictiveProfile(engine: engine)
        XCTAssertNil(profile.axis(id: "hopAroma")?.value)
        XCTAssertEqual(profile.axis(id: "hopAroma")?.displayValue, "—")
        XCTAssertNil(profile.prediction(for: .citrus))
        XCTAssertNil(profile.prediction(for: .tropical))
        XCTAssertTrue(profile.links.isEmpty)

        engine.reset(with: [
            CellKey.planner("B3"): .empty,
            CellKey.planner("A36"): .string("Citra (U)"),
            CellKey.planner("C36"): .number(50),
            CellKey.planner("E36"): .string("koud"),
        ])
        profile = BrewPredictiveProfile(engine: engine)
        XCTAssertNil(profile.axis(id: "hopAroma")?.value)
        XCTAssertNil(profile.prediction(for: .citrus))
        XCTAssertTrue(profile.links.isEmpty)
    }

    func testCustomIngredientDescriptionsDriveExpectedNotes() throws {
        let engine = try TestSupport.makeEngine()
        let hop = CustomIngredient(
            name: "Eigen hop",
            category: .hop,
            values: [.alpha: "5", .form: "PELL", .properties: "Bloemig en dennen"]
        )
        let yeast = CustomIngredient(
            name: "Eigen gist",
            category: .yeast,
            values: [
                .maltAttenuation: "80",
                .sugarAttenuation: "100",
                .temperature: "18...22",
                .form: "k",
                .notes: "Appel en zeep",
            ]
        )
        engine.reset(with: [
            CellKey.planner("B3"): .number(20),
            CellKey.planner("A36"): .string("Eigen hop"),
            CellKey.planner("C36"): .number(20),
            CellKey.planner("E36"): .number(5),
            CellKey.planner("D3"): .string("Eigen gist"),
            CellKey.planner("G3"): .string("Appel en zeep"),
            CellKey.planner("C44"): .string("18...22"),
        ])
        let profile = BrewPredictiveProfile(engine: engine, customIngredients: [hop, yeast])

        for note in [BrewFlavorNote.floral, .pine, .apple, .soap] {
            XCTAssertNotNil(profile.prediction(for: note), note.title)
        }
        XCTAssertEqual(profile.yeastSubtitle, "zeep mogelijk")
        XCTAssertEqual(try XCTUnwrap(profile.axis(id: "hopAroma")?.value), 0.2, accuracy: 0.0001)
        XCTAssertTrue(profile.links.contains { $0.sourceName == "Eigen hop" && $0.targetID == "floral" })
        XCTAssertTrue(profile.links.contains { $0.sourceName == "Eigen gist" && $0.targetID == "apple" })
    }

    func testOffFlavorRequiresExplicitNonNegatedDescription() throws {
        let engine = try TestSupport.makeEngine()
        engine.reset(with: [
            CellKey.planner("D3"): .string("Brewferm Lager korrel"),
        ])
        var profile = BrewPredictiveProfile(engine: engine)
        XCTAssertNil(profile.prediction(for: .sulfur))
        XCTAssertEqual(profile.yeastSubtitle, "neutraal")

        engine.reset(with: [
            CellKey.planner("D3"): .string("Danstar Munich Weizen"),
        ])
        profile = BrewPredictiveProfile(engine: engine)
        XCTAssertNotNil(profile.prediction(for: .sulfur))
        XCTAssertEqual(profile.yeastSubtitle, "zwavel mogelijk")
    }

    func testRadarNormalizesAndClampsExtremeValues() throws {
        let engine = try TestSupport.makeEngine()
        engine.reset(with: [
            CellKey.planner("B3"): .number(20),
            CellKey.planner("A36"): .string("Citra (U)"),
            CellKey.planner("C36"): .number(500),
            CellKey.planner("E36"): .string("koud"),
            CellKey.planner("F43"): .number(250),
            CellKey.planner("I25"): .number(30),
            CellKey.planner("B56"): .number(0.24),
            CellKey.planner("B55"): .number(25),
            CellKey.planner("F26"): .number(200),
        ])
        let profile = BrewPredictiveProfile(engine: engine)

        XCTAssertTrue(profile.hasCompleteRadar)
        XCTAssertEqual(profile.axes.count, 6)
        for axis in profile.axes {
            let value = try XCTUnwrap(axis.value, axis.id)
            XCTAssertTrue(value.isFinite)
            XCTAssertEqual(value, 1, accuracy: 0.0001, axis.id)
        }
    }
}
