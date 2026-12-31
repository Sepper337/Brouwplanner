import SwiftUI

@MainActor
struct BrewPredictiveVisualsView: View {
    let profile: BrewPredictiveProfile

    @State private var selectedVisualID = PredictiveVisual.wheel.rawValue

    private enum PredictiveVisual: String, CaseIterable, Identifiable {
        case wheel
        case radar
        case relationships

        var id: String {
            rawValue
        }

        var title: String {
            switch self {
            case .wheel:
                return "Smaakwiel"
            case .radar:
                return "Profiel"
            case .relationships:
                return "Relaties"
            }
        }

        var systemImage: String {
            switch self {
            case .wheel:
                return "circle.hexagongrid"
            case .radar:
                return "skew"
            case .relationships:
                return "arrow.triangle.branch"
            }
        }

        var item: BrewPhaseItem {
            BrewPhaseItem(id: id, title: title, systemImage: systemImage)
        }
    }

    private var selectedVisual: PredictiveVisual {
        PredictiveVisual(rawValue: selectedVisualID) ?? .wheel
    }

    var body: some View {
        BrewCard {
            VStack(alignment: .leading, spacing: 16) {
                BrewPhasePicker(
                    items: PredictiveVisual.allCases.map(\.item),
                    selection: $selectedVisualID
                )
                Text("Indicaties op basis van je huidige recept en expliciete ingrediëntgegevens. Dit zijn geen metingen, smaakgaranties of exacte chemische berekeningen.")
                    .font(.caption)
                    .foregroundStyle(BrewTheme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
                Group {
                    switch selectedVisual {
                    case .wheel:
                        BrewFlavorWheelView(profile: profile)
                    case .radar:
                        BrewRadarProfileView(axes: profile.axes, hasCompleteProfile: profile.hasCompleteRadar)
                    case .relationships:
                        BrewIngredientRelationshipsView(links: profile.links)
                    }
                }
                .id(selectedVisualID)
            }
        }
    }
}

private extension BrewProfileFamily {
    var predictiveColor: Color {
        switch self {
        case .water:
            return BrewTheme.blue
        case .malt:
            return BrewTheme.gold
        case .hop:
            return BrewTheme.green
        case .yeast:
            return BrewTheme.purple
        case .additive:
            return BrewTheme.accent
        }
    }

    var predictiveIcon: String {
        switch self {
        case .water:
            return "drop.fill"
        case .malt:
            return "cube.fill"
        case .hop:
            return "leaf.fill"
        case .yeast:
            return "circle.grid.cross.fill"
        case .additive:
            return "sparkles"
        }
    }

    var wheelSubtitle: String {
        switch self {
        case .malt:
            return "Graan / zoet"
        case .hop:
            return "Aroma / bitter"
        case .yeast:
            return "Fermentatie"
        case .water, .additive:
            return ""
        }
    }
}

private struct BrewFlavorWheelView: View {
    let profile: BrewPredictiveProfile
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    private let families = [BrewProfileFamily.malt, .hop, .yeast]

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Canvas { context, size in
                drawWheel(context: context, size: size)
            }
            .frame(maxWidth: BrewLayout.visualWidth(for: horizontalSizeClass), minHeight: horizontalSizeClass == .regular ? 480 : 350)
            .frame(maxWidth: .infinity, alignment: .center)
            .accessibilityHidden(true)

            HStack(spacing: 12) {
                ForEach(families, id: \.self) { family in
                    Label(family.title, systemImage: family.predictiveIcon)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(family.predictiveColor)
                }
            }

            if profile.predictions.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Label("Nog geen specifieke smaaknoten", systemImage: "info.circle")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(BrewTheme.warning)
                    Text("Voeg ingrediënten met een hoeveelheid toe. Bij hop zijn ook een volume en een bekend giftmoment nodig. Algemene termen zoals ‘fruitig’ leveren geen verzonnen banaan- of appelnoot op.")
                        .font(.caption)
                        .foregroundStyle(BrewTheme.secondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(12)
                .background(BrewTheme.warningSoft)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            } else {
                DisclosureGroup("Smaaknoten en bronnen (\(profile.predictions.count))") {
                    VStack(alignment: .leading, spacing: 12) {
                        ForEach(profile.predictions) { prediction in
                            VStack(alignment: .leading, spacing: 4) {
                                Label(
                                    "\(prediction.note.title) · \(intensityTitle(prediction.intensity))",
                                    systemImage: prediction.note.family.predictiveIcon
                                )
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(prediction.note.family.predictiveColor)
                                ForEach(prediction.sources) { source in
                                    Text("\(source.name) — \(source.detail)")
                                        .font(.caption)
                                        .foregroundStyle(BrewTheme.secondaryText)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                    .padding(.top, 8)
                }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(BrewTheme.text)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var labelScale: CGFloat {
        switch dynamicTypeSize {
        case .xSmall, .small:
            return 0.85
        case .medium, .large:
            return 1
        case .xLarge, .xxLarge:
            return 1.1
        case .xxxLarge:
            return 1.18
        default:
            return 1.25
        }
    }

    private func drawWheel(context: GraphicsContext, size: CGSize) {
        guard size.width.isFinite, size.height.isFinite, size.width > 0, size.height > 0 else {
            return
        }
        let radius = min(size.width, size.height) * 0.46
        let center = CGPoint(x: size.width / 2, y: size.height / 2)

        let centerPath = Path(ellipseIn: CGRect(
            x: center.x - radius * 0.22,
            y: center.y - radius * 0.22,
            width: radius * 0.44,
            height: radius * 0.44
        ))
        context.fill(centerPath, with: .color(BrewTheme.surfaceAlt))
        context.stroke(centerPath, with: .color(BrewTheme.border), lineWidth: 1)
        context.draw(
            Text("Water · \(profile.waterSubtitle)")
                .font(.system(size: 9 * labelScale, weight: .semibold))
                .foregroundStyle(BrewTheme.blue),
            at: CGPoint(x: center.x, y: center.y - radius * 0.075),
            anchor: .center
        )
        context.draw(
            Text("Gist · \(profile.yeastSubtitle)")
                .font(.system(size: 8 * labelScale, weight: .semibold))
                .foregroundStyle(BrewTheme.purple),
            at: CGPoint(x: center.x, y: center.y + radius * 0.075),
            anchor: .center
        )

        for (familyIndex, family) in families.enumerated() {
            let familyStart = -90.0 + Double(familyIndex) * 120.0
            let familyEnd = familyStart + 120
            let familyPath = annularSegment(
                center: center,
                innerRadius: radius * 0.24,
                outerRadius: radius * 0.40,
                startAngle: familyStart,
                endAngle: familyEnd
            )
            let activeFamily = profile.activeFamilies.contains(family)
            context.fill(
                familyPath,
                with: .color(family.predictiveColor.opacity(activeFamily ? 0.30 : 0.07))
            )
            context.stroke(
                familyPath,
                with: .color(family.predictiveColor.opacity(activeFamily ? 0.95 : 0.30)),
                lineWidth: activeFamily ? 1.8 : 0.8
            )
            context.draw(
                Text("\(family.title)\n\(family.wheelSubtitle)")
                    .font(.system(size: 9 * labelScale, weight: .semibold))
                    .foregroundStyle(activeFamily ? BrewTheme.text : BrewTheme.secondaryText),
                at: polarPoint(center: center, radius: radius * 0.32, angle: (familyStart + familyEnd) / 2),
                anchor: .center
            )

            for ring in [2, 3] {
                let notes = BrewFlavorNote.notes(for: family, ring: ring)
                let innerRatio = ring == 2 ? 0.40 : 0.63
                let outerRatio = ring == 2 ? 0.63 : 0.88
                for (noteIndex, note) in notes.enumerated() {
                    let start = familyStart + Double(noteIndex) * 40.0
                    let end = start + 40
                    let path = annularSegment(
                        center: center,
                        innerRadius: radius * innerRatio,
                        outerRadius: radius * outerRatio,
                        startAngle: start,
                        endAngle: end
                    )
                    let prediction = profile.prediction(for: note)
                    let intensity = prediction?.intensity ?? 0
                    let color = family.predictiveColor
                    context.fill(
                        path,
                        with: .color(color.opacity(prediction == nil ? 0.045 : 0.18 + intensity * 0.52))
                    )
                    context.stroke(
                        path,
                        with: .color(color.opacity(prediction == nil ? 0.24 : 0.55 + intensity * 0.40)),
                        lineWidth: prediction == nil ? 0.7 : 1.4
                    )
                    context.draw(
                        Text(note.title)
                            .font(.system(
                                size: (ring == 2 ? 9.5 : 9) * labelScale,
                                weight: prediction == nil ? .regular : .semibold
                            ))
                            .foregroundStyle(prediction == nil ? BrewTheme.secondaryText.opacity(0.62) : BrewTheme.text),
                        at: polarPoint(
                            center: center,
                            radius: radius * ((innerRatio + outerRatio) / 2),
                            angle: (start + end) / 2
                        ),
                        anchor: .center
                    )
                }
            }
        }
    }

    private func annularSegment(
        center: CGPoint,
        innerRadius: CGFloat,
        outerRadius: CGFloat,
        startAngle: Double,
        endAngle: Double
    ) -> Path {
        var path = Path()
        path.addArc(
            center: center,
            radius: outerRadius,
            startAngle: .degrees(startAngle),
            endAngle: .degrees(endAngle),
            clockwise: false
        )
        path.addArc(
            center: center,
            radius: innerRadius,
            startAngle: .degrees(endAngle),
            endAngle: .degrees(startAngle),
            clockwise: true
        )
        path.closeSubpath()
        return path
    }

    private func polarPoint(center: CGPoint, radius: CGFloat, angle: Double) -> CGPoint {
        let radians = angle * Double.pi / 180
        return CGPoint(
            x: center.x + radius * CGFloat(cos(radians)),
            y: center.y + radius * CGFloat(sin(radians))
        )
    }

    private func intensityTitle(_ intensity: Double) -> String {
        switch intensity {
        case 0..<0.33:
            return "lichte indicatie"
        case 0.33..<0.66:
            return "matige indicatie"
        default:
            return "sterke indicatie"
        }
    }
}

private struct BrewRadarProfileView: View {
    let axes: [BrewProfileAxis]
    let hasCompleteProfile: Bool
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Canvas { context, size in
                drawRadar(context: context, size: size)
            }
            .frame(maxWidth: BrewLayout.visualWidth(for: horizontalSizeClass), minHeight: horizontalSizeClass == .regular ? 420 : 300)
            .frame(maxWidth: .infinity, alignment: .center)
            .accessibilityHidden(true)

            Text("0 staat in het midden; de buitenring is 100% van elke as. Gebruik de waarden hieronder voor een precieze vergelijking.")
                .font(.caption)
                .foregroundStyle(BrewTheme.secondaryText)
                .fixedSize(horizontal: false, vertical: true)

            if !hasCompleteProfile {
                Label(
                    "Vul de ontbrekende gegevens aan; er wordt geen nulwaarde verzonnen.",
                    systemImage: "exclamationmark.circle"
                )
                .font(.caption.weight(.semibold))
                .foregroundStyle(BrewTheme.warning)
                .fixedSize(horizontal: false, vertical: true)
            }

            VStack(alignment: .leading, spacing: 10) {
                ForEach(axes) { axis in
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(alignment: .firstTextBaseline, spacing: 12) {
                            Text(axis.title)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(BrewTheme.text)
                            Spacer()
                            Text(axis.displayValue)
                                .font(.subheadline.weight(.semibold))
                                .monospacedDigit()
                                .foregroundStyle(axis.value == nil ? BrewTheme.secondaryText : BrewTheme.accent)
                                .multilineTextAlignment(.trailing)
                        }
                        Text(axis.scaleHint)
                            .font(.caption2)
                            .foregroundStyle(BrewTheme.secondaryText)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .contain)
    }

    private var labelScale: CGFloat {
        switch dynamicTypeSize {
        case .xSmall, .small:
            return 0.85
        case .medium, .large:
            return 1
        case .xLarge, .xxLarge:
            return 1.1
        default:
            return 1.2
        }
    }

    private func drawRadar(context: GraphicsContext, size: CGSize) {
        guard size.width.isFinite, size.height.isFinite, size.width > 0, size.height > 0, !axes.isEmpty else {
            return
        }
        let center = CGPoint(x: size.width / 2, y: size.height / 2)
        let radius = min(size.width, size.height) * 0.32

        for ring in 1...4 {
            let path = polygonPath(center: center, radius: radius * CGFloat(ring) / 4, values: nil)
            context.stroke(path, with: .color(BrewTheme.border), lineWidth: ring == 4 ? 1.2 : 0.7)
        }
        for index in axes.indices {
            let outer = point(center: center, radius: radius, index: index, value: 1)
            var line = Path()
            line.move(to: center)
            line.addLine(to: outer)
            context.stroke(line, with: .color(BrewTheme.border), lineWidth: 0.8)
            context.draw(
                Text(axes[index].shortTitle)
                    .font(.system(size: 10 * labelScale, weight: .semibold))
                    .foregroundStyle(BrewTheme.secondaryText),
                at: point(center: center, radius: radius + 28 * labelScale, index: index, value: 1),
                anchor: .center
            )
        }

        guard hasCompleteProfile else {
            return
        }
        let values = axes.map { $0.value ?? 0 }
        let polygon = polygonPath(center: center, radius: radius, values: values)
        context.fill(polygon, with: .color(BrewTheme.accent.opacity(0.22)))
        context.stroke(polygon, with: .color(BrewTheme.accent), lineWidth: 2.2)
        for (index, value) in values.enumerated() {
            let markerPoint = point(center: center, radius: radius, index: index, value: value)
            let marker = Path(ellipseIn: CGRect(x: markerPoint.x - 4, y: markerPoint.y - 4, width: 8, height: 8))
            context.fill(marker, with: .color(BrewTheme.accent))
            context.stroke(marker, with: .color(BrewTheme.surface), lineWidth: 1)
        }
    }

    private func polygonPath(center: CGPoint, radius: CGFloat, values: [Double]?) -> Path {
        var path = Path()
        for index in axes.indices {
            let value = values?[index] ?? 1
            let axisPoint = point(center: center, radius: radius, index: index, value: value)
            if index == 0 {
                path.move(to: axisPoint)
            } else {
                path.addLine(to: axisPoint)
            }
        }
        path.closeSubpath()
        return path
    }

    private func point(center: CGPoint, radius: CGFloat, index: Int, value: Double) -> CGPoint {
        let angle = -Double.pi / 2 + Double(index) * 2 * Double.pi / Double(axes.count)
        let normalized = min(1, max(0, value))
        return CGPoint(
            x: center.x + radius * CGFloat(normalized) * CGFloat(cos(angle)),
            y: center.y + radius * CGFloat(normalized) * CGFloat(sin(angle))
        )
    }
}

private struct BrewIngredientRelationshipsView: View {
    let links: [BrewProfileLink]
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    private struct FlowNode: Identifiable {
        let id: String
        let title: String
        let family: BrewProfileFamily
    }

    private var visibleLinks: [BrewProfileLink] {
        Array(links.prefix(8))
    }

    private var sources: [FlowNode] {
        var seen: Set<String> = []
        return visibleLinks.compactMap { link in
            guard seen.insert(link.sourceID).inserted else {
                return nil
            }
            return FlowNode(id: link.sourceID, title: link.sourceName, family: link.sourceFamily)
        }
    }

    private var targets: [FlowNode] {
        var seen: Set<String> = []
        return visibleLinks.compactMap { link in
            guard seen.insert(link.targetID).inserted else {
                return nil
            }
            return FlowNode(id: link.targetID, title: link.targetTitle, family: link.targetFamily)
        }
    }

    private var labelScale: CGFloat {
        switch dynamicTypeSize {
        case .xSmall, .small:
            return 0.85
        case .medium, .large:
            return 1
        case .xLarge, .xxLarge:
            return 1.1
        default:
            return 1.2
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if links.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    BrewIconBadge("arrow.triangle.branch", color: BrewTheme.purple, size: 44)
                    Text("Nog geen ingrediëntrelaties")
                        .font(.headline)
                        .foregroundStyle(BrewTheme.text)
                    Text("Voeg mouten, hop of gist toe met een hoeveelheid en bekende eigenschappen. Minerale brouwzouten verschijnen als relatie met water.")
                        .font(.caption)
                        .foregroundStyle(BrewTheme.secondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(14)
                .background(BrewTheme.surfaceAlt)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            } else {
                HStack {
                    Text("Ingrediënten")
                    Spacer()
                    Text("Verwachte noten")
                }
                .font(.caption.weight(.semibold))
                .foregroundStyle(BrewTheme.secondaryText)

                Canvas { context, size in
                    drawRelationships(context: context, size: size)
                }
                .frame(maxWidth: BrewLayout.visualWidth(for: horizontalSizeClass), minHeight: diagramHeight)
                .frame(maxWidth: .infinity, alignment: .center)
                .accessibilityHidden(true)

                if links.count > visibleLinks.count {
                    Text("Het diagram toont de \(visibleLinks.count) sterkste relaties; de tekst hieronder bevat alle \(links.count).")
                        .font(.caption2)
                        .foregroundStyle(BrewTheme.secondaryText)
                }
                Text("Lijndikte toont alleen de relatieve, indicatieve bijdrage binnen dit recept. Het is geen exacte chemische berekening.")
                    .font(.caption)
                    .foregroundStyle(BrewTheme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)

                DisclosureGroup("Alle \(links.count) relaties als tekst") {
                    VStack(alignment: .leading, spacing: 12) {
                        ForEach(links) { link in
                            VStack(alignment: .leading, spacing: 3) {
                                Label(
                                    "\(link.sourceName) → \(link.targetTitle)",
                                    systemImage: link.sourceFamily.predictiveIcon
                                )
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(link.sourceFamily.predictiveColor)
                                .fixedSize(horizontal: false, vertical: true)
                                Text(link.detail)
                                    .font(.caption)
                                    .foregroundStyle(BrewTheme.secondaryText)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                    .padding(.top, 8)
                }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(BrewTheme.text)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var diagramHeight: CGFloat {
        CGFloat(max(sources.count, targets.count, 1)) * 64 * labelScale + 16
    }

    private func drawRelationships(context: GraphicsContext, size: CGSize) {
        guard size.width.isFinite, size.height.isFinite, size.width > 0, size.height > 0 else {
            return
        }
        let sourceRects = nodeRects(size: size, count: sources.count, leading: true)
        let targetRects = nodeRects(size: size, count: targets.count, leading: false)
        let maximumWeight = links.map(\.weight).max() ?? 1

        for link in visibleLinks {
            guard let sourceIndex = sources.firstIndex(where: { $0.id == link.sourceID }),
                  let targetIndex = targets.firstIndex(where: { $0.id == link.targetID }),
                  sourceRects.indices.contains(sourceIndex),
                  targetRects.indices.contains(targetIndex) else {
                continue
            }
            let sourceRect = sourceRects[sourceIndex]
            let targetRect = targetRects[targetIndex]
            let start = CGPoint(x: sourceRect.maxX, y: sourceRect.midY)
            let end = CGPoint(x: targetRect.minX, y: targetRect.midY)
            let distance = end.x - start.x
            var path = Path()
            path.move(to: start)
            path.addCurve(
                to: end,
                control1: CGPoint(x: start.x + distance * 0.45, y: start.y),
                control2: CGPoint(x: end.x - distance * 0.45, y: end.y)
            )
            let weight = min(1, max(0, link.weight / max(maximumWeight, 0.001)))
            context.stroke(
                path,
                with: .color(link.sourceFamily.predictiveColor.opacity(0.20 + weight * 0.38)),
                lineWidth: 1 + weight * 5
            )
        }

        for (index, node) in sources.enumerated() where sourceRects.indices.contains(index) {
            drawNode(node, rect: sourceRects[index], context: context)
        }
        for (index, node) in targets.enumerated() where targetRects.indices.contains(index) {
            drawNode(node, rect: targetRects[index], context: context)
        }
    }

    private func nodeRects(size: CGSize, count: Int, leading: Bool) -> [CGRect] {
        guard count > 0 else {
            return []
        }
        let width = size.width * 0.37
        let height = 46 * labelScale
        let slotHeight = size.height / CGFloat(count)
        return (0..<count).map { index in
            let midY = slotHeight * (CGFloat(index) + 0.5)
            let x = leading ? 2.0 : size.width - width - 2
            return CGRect(x: x, y: midY - height / 2, width: width, height: height)
        }
    }

    private func drawNode(_ node: FlowNode, rect: CGRect, context: GraphicsContext) {
        let path = Path(roundedRect: rect, cornerRadius: 11)
        context.fill(path, with: .color(BrewTheme.surfaceAlt))
        context.stroke(path, with: .color(node.family.predictiveColor.opacity(0.75)), lineWidth: 1.2)
        context.draw(
            Text(flowLabel(node.title))
                .font(.system(size: 10 * labelScale, weight: .semibold))
                .foregroundStyle(BrewTheme.text),
            at: CGPoint(x: rect.midX, y: rect.midY),
            anchor: .center
        )
    }

    private func flowLabel(_ title: String) -> String {
        let words = title.split(separator: " ").map(String.init)
        var lines: [String] = [""]
        for word in words {
            let current = lines[lines.count - 1]
            let candidate = current.isEmpty ? word : "\(current) \(word)"
            if candidate.count <= 20 || lines.count == 2 {
                lines[lines.count - 1] = candidate
            } else {
                lines.append(word)
            }
        }
        if lines.count == 2, lines[1].count > 20 {
            lines[1] = String(lines[1].prefix(19)) + "…"
        }
        return lines.joined(separator: "\n")
    }
}
