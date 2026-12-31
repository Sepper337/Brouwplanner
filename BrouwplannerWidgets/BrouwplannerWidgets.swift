import WidgetKit
import SwiftUI

private struct BrouwplannerEntry: TimelineEntry {
    let date: Date
    let snapshot: WidgetSnapshot
}

private struct BrouwplannerProvider: TimelineProvider {
    func placeholder(in context: Context) -> BrouwplannerEntry {
        BrouwplannerEntry(date: Date(), snapshot: .empty)
    }

    func getSnapshot(in context: Context, completion: @escaping (BrouwplannerEntry) -> Void) {
        let snapshot = WidgetSnapshotStore().load() ?? .empty
        completion(BrouwplannerEntry(date: Date(), snapshot: snapshot))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<BrouwplannerEntry>) -> Void) {
        let snapshot = WidgetSnapshotStore().load() ?? .empty
        let entry = BrouwplannerEntry(date: Date(), snapshot: snapshot)
        let refresh = Calendar.current.date(byAdding: .minute, value: 15, to: Date()) ?? Date().addingTimeInterval(900)
        completion(Timeline(entries: [entry], policy: .after(refresh)))
    }
}

private struct BrouwplannerWidgetView: View {
    let entry: BrouwplannerEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .top, spacing: 8) {
                Image(systemName: "flame.fill")
                    .foregroundStyle(WidgetTheme.accent)
                VStack(alignment: .leading, spacing: 2) {
                    Text(entry.snapshot.recipeName)
                        .font(.headline)
                        .foregroundStyle(WidgetTheme.text)
                        .lineLimit(1)
                    Text(entry.snapshot.style)
                        .font(.caption2)
                        .foregroundStyle(WidgetTheme.secondaryText)
                        .lineLimit(1)
                }
                Spacer()
            }

            if family == .systemSmall {
                HStack(alignment: .lastTextBaseline, spacing: 6) {
                    Text(entry.snapshot.volume)
                        .font(.title3.weight(.bold))
                        .monospacedDigit()
                        .foregroundStyle(WidgetTheme.accent)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                    Text("gewenst volume")
                        .font(.caption2)
                        .foregroundStyle(WidgetTheme.secondaryText)
                        .lineLimit(1)
                }
                Text("SG \(entry.snapshot.beginSG) · \(entry.snapshot.bitterness)")
                    .font(.caption2)
                    .foregroundStyle(WidgetTheme.text)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            } else {
                HStack(spacing: 12) {
                    metric("Volume", entry.snapshot.volume, WidgetTheme.accent)
                    metric("Begin-SG", entry.snapshot.beginSG, WidgetTheme.blue)
                    metric("Bitterheid", entry.snapshot.bitterness, WidgetTheme.green)
                    metric("Kleur", entry.snapshot.color, WidgetTheme.gold)
                }
                Text("Bijgewerkt \(entry.snapshot.updatedAt.formatted(date: .abbreviated, time: .shortened))")
                    .font(.caption2)
                    .foregroundStyle(WidgetTheme.secondaryText)
            }

            Spacer(minLength: 4)
            HStack(spacing: 16) {
                widgetAction("Brouwdag", systemImage: "flame.fill", url: Self.brewDayURL)
                widgetAction("Brouwstaat", systemImage: "printer.fill", url: Self.brewSheetURL)
            }
            .font(.caption2.weight(.semibold))
            .foregroundStyle(WidgetTheme.accent)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding(12)
        .background(WidgetTheme.background)
        .widgetURL(Self.editURL)
    }

    private static let editURL = URL(string: "brouwplanner://bewerken")!
    private static let brewDayURL = URL(string: "brouwplanner://brouwdag")!
    private static let brewSheetURL = URL(string: "brouwplanner://brouwstaat")!

    private func widgetAction(_ title: String, systemImage: String, url: URL) -> some View {
        Link(destination: url) {
            Label(title, systemImage: systemImage)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
    }

    private func metric(_ title: String, _ value: String, _ color: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title.uppercased())
                .font(.caption2.weight(.semibold))
                .foregroundStyle(WidgetTheme.secondaryText)
                .lineLimit(1)
            Text(value)
                .font(.subheadline.weight(.bold))
                .monospacedDigit()
                .foregroundStyle(color)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

@main
struct BrouwplannerWidgets: Widget {
    private let kind = "BrouwplannerOverzicht"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: BrouwplannerProvider()) { entry in
            BrouwplannerWidgetView(entry: entry)
        }
        .configurationDisplayName("Brouwplanner")
        .description("Je geselecteerde recept en kerngegevens, uitsluitend lokaal.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

private enum WidgetTheme {
    static let background = adaptive(light: 0xF4F1EA, dark: 0x101820)
    static let text = adaptive(light: 0x17232D, dark: 0xF4F0E8)
    static let secondaryText = adaptive(light: 0x5B6670, dark: 0xAAB4BE)
    static let accent = adaptive(light: 0xA94F1D, dark: 0xE58A4C)
    static let blue = adaptive(light: 0x3E6B89, dark: 0x7FA8C4)
    static let green = adaptive(light: 0x2E7D5B, dark: 0x65B891)
    static let gold = adaptive(light: 0xD9A83E, dark: 0xE7BD5A)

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
