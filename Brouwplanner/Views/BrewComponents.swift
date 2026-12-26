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
        self.size = size
    }

    var body: some View {
        Image(systemName: systemImage)
            .font(.system(size: size * 0.42, weight: .semibold))
            .foregroundStyle(color)
            .frame(width: size, height: size)
            .background(color.opacity(0.14))
            .clipShape(RoundedRectangle(cornerRadius: size * 0.3, style: .continuous))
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
