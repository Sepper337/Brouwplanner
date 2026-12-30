import SwiftUI

struct BrewCard<Content: View>: View {
    let fill: Color
    let content: Content

    init(fill: Color = BrewTheme.surface, @ViewBuilder content: () -> Content) {
        self.fill = fill
        self.content = content()
    }

    var body: some View {
        content
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: BrewTheme.cornerRadius, style: .continuous)
                    .fill(fill)
                    .shadow(color: BrewTheme.cardShadow, radius: 12, x: 0, y: 4)
            )
            .overlay(
                RoundedRectangle(cornerRadius: BrewTheme.cornerRadius, style: .continuous)
                    .stroke(BrewTheme.border, lineWidth: 1)
            )
    }
}

struct BrewHeroCard<Content: View>: View {
    let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        content
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: BrewTheme.cornerRadius + 4, style: .continuous)
                    .fill(BrewTheme.heroGradient)
                    .shadow(color: BrewTheme.cardShadow, radius: 16, x: 0, y: 6)
            )
    }
}

struct BrewIconBadge: View {
    let systemImage: String
    let color: Color
    let size: CGFloat

    init(_ systemImage: String, color: Color = BrewTheme.accent, size: CGFloat = 44) {
        self.systemImage = systemImage
        self.color = color
        self.size = size.isFinite && size > 0 ? size : 44
    }

    var body: some View {
        Group {
            if systemImage == "trappist.glass" {
                TrappistGlassIcon(color: color)
                    .padding(size * 0.12)
            } else {
                Image(systemName: systemImage)
                    .font(.system(size: size * 0.42, weight: .semibold))
                    .foregroundStyle(color)
            }
        }
        .frame(width: size, height: size)
        .background(color.opacity(0.14))
        .clipShape(RoundedRectangle(cornerRadius: size * 0.3, style: .continuous))
    }
}

struct TrappistGlassIcon: View {
    let color: Color

    var body: some View {
        Canvas { context, size in
            guard size.width.isFinite, size.height.isFinite, size.width > 0, size.height > 0 else {
                return
            }
            let side = min(size.width, size.height)

            func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
                CGPoint(x: side * x, y: side * y)
            }

            func rect(_ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat) -> CGRect {
                CGRect(x: side * x, y: side * y, width: side * width, height: side * height)
            }

            let lineWidth = max(1.5, side * 0.045)
            let stem = Path(rect(0.47, 0.55, 0.06, 0.27))
            context.fill(stem, with: .color(color))
            let base = Path(ellipseIn: rect(0.29, 0.79, 0.42, 0.09))
            context.fill(base, with: .color(color))

            var bowl = Path()
            bowl.move(to: point(0.20, 0.12))
            bowl.addLine(to: point(0.80, 0.12))
            bowl.addCurve(to: point(0.58, 0.58), control1: point(0.78, 0.34), control2: point(0.68, 0.52))
            bowl.addLine(to: point(0.42, 0.58))
            bowl.addCurve(to: point(0.20, 0.12), control1: point(0.32, 0.52), control2: point(0.22, 0.34))
            bowl.closeSubpath()
            context.fill(bowl, with: .color(color.opacity(0.12)))

            var beer = Path()
            beer.move(to: point(0.25, 0.32))
            beer.addLine(to: point(0.75, 0.32))
            beer.addCurve(to: point(0.56, 0.53), control1: point(0.73, 0.43), control2: point(0.64, 0.50))
            beer.addLine(to: point(0.44, 0.53))
            beer.addCurve(to: point(0.25, 0.32), control1: point(0.36, 0.50), control2: point(0.27, 0.43))
            beer.closeSubpath()
            context.fill(beer, with: .color(BrewTheme.gold))

            let foam = Path(ellipseIn: rect(0.25, 0.25, 0.50, 0.12))
            context.fill(foam, with: .color(Color.white.opacity(0.88)))
            context.stroke(bowl, with: .color(color), lineWidth: lineWidth)
            let rim = Path(ellipseIn: rect(0.20, 0.09, 0.60, 0.08))
            context.stroke(rim, with: .color(color), lineWidth: lineWidth)
        }
    }
}

struct BrewSectionHeader: View {
    let title: String
    let subtitle: String?
    let systemImage: String
    let color: Color

    init(_ title: String, subtitle: String? = nil, systemImage: String, color: Color = BrewTheme.accent) {
        self.title = title
        self.subtitle = subtitle
        self.systemImage = systemImage
        self.color = color
    }

    var body: some View {
        HStack(spacing: 12) {
            BrewIconBadge(systemImage, color: color)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.headline)
                    .foregroundStyle(BrewTheme.text)
                if let subtitle {
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(BrewTheme.secondaryText)
                }
            }
            Spacer()
        }
    }
}

struct BrewMetricCard: View {
    let title: String
    let value: String
    let systemImage: String
    let color: Color

    var body: some View {
        BrewCard {
            VStack(alignment: .leading, spacing: 10) {
                BrewIconBadge(systemImage, color: color, size: 34)
                Text(title.uppercased())
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(BrewTheme.secondaryText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Text(value)
                    .font(.title2.weight(.bold))
                    .monospacedDigit()
                    .foregroundStyle(color)
                    .lineLimit(1)
                    .minimumScaleFactor(0.65)
            }
            .frame(maxWidth: .infinity, minHeight: 118, alignment: .leading)
        }
    }
}

struct BrewPhaseItem: Identifiable, Hashable {
    let id: String
    let title: String
    let systemImage: String
}

struct BrewPhasePicker: View {
    let items: [BrewPhaseItem]
    @Binding var selection: String

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(items) { item in
                    let selected = selection == item.id
                    Button {
                        selection = item.id
                    } label: {
                        Label(item.title, systemImage: item.systemImage)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(selected ? Color.white : BrewTheme.text)
                            .padding(.horizontal, 14)
                            .frame(minHeight: 44)
                            .background(selected ? BrewTheme.accent : BrewTheme.surface)
                            .clipShape(Capsule())
                            .overlay(
                                Capsule()
                                    .stroke(selected ? BrewTheme.accent : BrewTheme.border, lineWidth: 1)
                            )
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(item.title)
                    .accessibilityValue(selected ? "Geselecteerd" : "Niet geselecteerd")
                }
            }
            .padding(.horizontal, 2)
        }
    }
}

enum BrewButtonKind {
    case primary
    case secondary
    case quiet
    case destructive
}

struct BrewButtonStyle: ButtonStyle {
    let kind: BrewButtonKind

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(foreground)
            .padding(.horizontal, 18)
            .frame(maxWidth: .infinity, minHeight: 48)
            .background(background)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(border, lineWidth: kind == .primary || kind == .quiet ? 0 : 1)
            )
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .opacity(configuration.isPressed ? 0.85 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }

    private var foreground: Color {
        switch kind {
        case .primary:
            return .white
        case .secondary, .quiet:
            return BrewTheme.accent
        case .destructive:
            return BrewTheme.red
        }
    }

    private var border: Color {
        switch kind {
        case .secondary:
            return BrewTheme.accent
        case .destructive:
            return BrewTheme.red
        case .primary, .quiet:
            return .clear
        }
    }

    @ViewBuilder
    private var background: some View {
        switch kind {
        case .primary:
            BrewTheme.accentGradient
        case .secondary:
            BrewTheme.surface
        case .quiet:
            Color.clear
        case .destructive:
            BrewTheme.red.opacity(0.10)
        }
    }
}

struct BrewInfoBadge: View {
    let text: String
    let systemImage: String
    let color: Color

    init(_ text: String, systemImage: String = "lock.fill", color: Color = BrewTheme.green) {
        self.text = text
        self.systemImage = systemImage
        self.color = color
    }

    var body: some View {
        Label(text, systemImage: systemImage)
            .font(.caption.weight(.semibold))
            .foregroundStyle(color)
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(color.opacity(0.14))
            .clipShape(Capsule())
    }
}

struct BrewEmptyState: View {
    let systemImage: String
    let title: String
    let message: String
    let actionTitle: String
    let action: () -> Void

    var body: some View {
        VStack(spacing: 16) {
            BrewIconBadge(systemImage, size: 72)
            Text(title)
                .font(.title2.weight(.bold))
                .foregroundStyle(BrewTheme.text)
                .multilineTextAlignment(.center)
            Text(message)
                .font(.subheadline)
                .foregroundStyle(BrewTheme.secondaryText)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            Button(actionTitle, action: action)
                .buttonStyle(BrewButtonStyle(kind: .primary))
                .frame(maxWidth: 280)
        }
        .padding(24)
        .frame(maxWidth: .infinity)
    }
}

extension View {
    func brewScrollBackground() -> some View {
        scrollContentBackground(.hidden)
            .background(BrewTheme.background)
    }
}
