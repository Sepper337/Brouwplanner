import SwiftUI
import Charts

struct FermentationTrendView: View {
    let measurements: [FermentationMeasurement]
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @State private var metricID = TrendMetric.sg.rawValue
    @State private var periodID = TrendPeriod.all.rawValue

    private enum TrendMetric: String, CaseIterable {
        case sg
        case temperature

        var title: String {
            switch self {
            case .sg:
                return "SG"
            case .temperature:
                return "Temperatuur"
            }
        }
    }

    private enum TrendPeriod: String, CaseIterable {
        case seven = "7"
        case thirty = "30"
        case all

        var title: String {
            switch self {
            case .seven:
                return "7 dagen"
            case .thirty:
                return "30 dagen"
            case .all:
                return "Alles"
            }
        }

        var days: Int? {
            switch self {
            case .seven:
                return 7
            case .thirty:
                return 30
            case .all:
                return nil
            }
        }
    }

    private struct TrendPoint: Identifiable {
        let id: UUID
        let date: Date
        let value: Double
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Picker("Metric", selection: $metricID) {
                ForEach(TrendMetric.allCases, id: \.self) { metric in
                    Text(metric.title).tag(metric.rawValue)
                }
            }
            .pickerStyle(.segmented)

            BrewPhasePicker(items: periodItems, selection: $periodID)

            if points.count >= 2 {
                Chart {
                    ForEach(points) { point in
                        LineMark(
                            x: .value("Datum", point.date),
                            y: .value(metric.title, point.value)
                        )
                        .foregroundStyle(BrewTheme.accent)
                        .interpolationMethod(.catmullRom)
                        PointMark(
                            x: .value("Datum", point.date),
                            y: .value(metric.title, point.value)
                        )
                        .foregroundStyle(BrewTheme.accent)
                    }
                }
                .frame(height: horizontalSizeClass == .regular ? 260 : 180)
                .chartYScale(domain: yDomain)
                .accessibilityLabel(accessibilitySummary)
                Text(interpretation)
                    .font(.subheadline)
                    .foregroundStyle(BrewTheme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                VStack(alignment: .leading, spacing: 6) {
                    Label("Nog niet genoeg metingen", systemImage: "chart.line.uptrend.xyaxis")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(BrewTheme.warning)
                    Text("Voeg minstens twee metingen in deze periode toe om een trend te zien.")
                        .font(.caption)
                        .foregroundStyle(BrewTheme.secondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
                .background(BrewTheme.surfaceAlt)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
        }
    }

    private var metric: TrendMetric {
        TrendMetric(rawValue: metricID) ?? .sg
    }

    private var period: TrendPeriod {
        TrendPeriod(rawValue: periodID) ?? .all
    }

    private var periodItems: [BrewPhaseItem] {
        TrendPeriod.allCases.map {
            BrewPhaseItem(id: $0.rawValue, title: $0.title, systemImage: "calendar")
        }
    }

    private var points: [TrendPoint] {
        let filtered = measurements.sorted { $0.date < $1.date }.filter { measurement in
            guard let days = period.days,
                  let start = Calendar.current.date(byAdding: .day, value: -days, to: Date()) else {
                return true
            }
            return measurement.date >= start
        }
        return filtered.compactMap { measurement in
            switch metric {
            case .sg:
                return TrendPoint(id: measurement.id, date: measurement.date, value: measurement.specificGravity)
            case .temperature:
                guard let temperature = measurement.temperature else {
                    return nil
                }
                return TrendPoint(id: measurement.id, date: measurement.date, value: temperature)
            }
        }
    }

    private var yDomain: ClosedRange<Double> {
        let values = points.map(\.value)
        guard let minimum = values.min(), let maximum = values.max() else {
            return 0...1
        }
        let padding = max((maximum - minimum) * 0.15, metric == .sg ? 0.002 : 0.5)
        return (minimum - padding)...(maximum + padding)
    }

    private var interpretation: String {
        guard let first = points.first, let last = points.last else {
            return ""
        }
        let delta = last.value - first.value
        let epsilon = metric == .sg ? 0.0005 : 0.05
        guard abs(delta) >= epsilon else {
            return "\(metric.title) blijft vrijwel gelijk over deze periode."
        }
        let direction = delta > 0 ? "stijgt" : "daalt"
        let amount = metric == .sg
            ? String(format: "%.3f", abs(delta))
            : String(format: "%.1f °C", abs(delta))
        return "\(metric.title) \(direction) met \(amount) over deze periode."
    }

    private var accessibilitySummary: String {
        "\(metric.title)-trend met \(points.count) metingen. \(interpretation)"
    }
}
