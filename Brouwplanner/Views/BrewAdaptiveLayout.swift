import SwiftUI

enum BrewLayout {
    static let maximumContentWidth: CGFloat = 1120
    static let formContentWidth: CGFloat = 960
    static let readingContentWidth: CGFloat = 760
    static let visualContentWidth: CGFloat = 760
    static let wideVisualContentWidth: CGFloat = 900
    static let compactPagePadding: CGFloat = 16
    static let regularPagePadding: CGFloat = 24
    static let gridSpacing: CGFloat = 16
    static let sideBySideMinimumWidth: CGFloat = 760

    static func contentPadding(for horizontalSizeClass: UserInterfaceSizeClass?) -> CGFloat {
        horizontalSizeClass == .regular ? regularPagePadding : compactPagePadding
    }

    static func visualWidth(for horizontalSizeClass: UserInterfaceSizeClass?) -> CGFloat {
        horizontalSizeClass == .regular ? wideVisualContentWidth : visualContentWidth
    }

    static func prefersSingleColumn(for dynamicTypeSize: DynamicTypeSize) -> Bool {
        dynamicTypeSize.isAccessibilitySize || dynamicTypeSize == .xxxLarge
    }

    static func minimumColumnWidth(_ baseWidth: CGFloat, for dynamicTypeSize: DynamicTypeSize) -> CGFloat {
        switch dynamicTypeSize {
        case .xLarge, .xxLarge:
            return baseWidth * 1.15
        default:
            return baseWidth
        }
    }

    static func columnCount(
        width: CGFloat,
        minimumColumnWidth: CGFloat,
        maximumColumnCount: Int,
        spacing: CGFloat = gridSpacing
    ) -> Int {
        guard width.isFinite,
              width > 0,
              minimumColumnWidth.isFinite,
              minimumColumnWidth > 0,
              spacing.isFinite,
              spacing >= 0,
              maximumColumnCount > 0 else {
            return 1
        }
        let fittingColumns = (width + spacing) / (minimumColumnWidth + spacing)
        guard fittingColumns.isFinite else {
            return maximumColumnCount
        }
        if fittingColumns >= Double(Int.max) {
            return maximumColumnCount
        }
        return min(max(Int(floor(fittingColumns)), 1), maximumColumnCount)
    }
}

private struct BrewWidthPreferenceKey: PreferenceKey {
    static var defaultValue: CGFloat = 0

    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}

struct BrewAdaptiveGrid<Content: View>: View {
    let minimumColumnWidth: CGFloat
    let maximumColumnCount: Int
    let compactColumnCount: Int
    let spacing: CGFloat
    let content: Content

    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var availableWidth: CGFloat = 0

    init(
        minimumColumnWidth: CGFloat,
        maximumColumnCount: Int = 4,
        compactColumnCount: Int = 1,
        spacing: CGFloat = BrewLayout.gridSpacing,
        @ViewBuilder content: () -> Content
    ) {
        self.minimumColumnWidth = minimumColumnWidth
        self.maximumColumnCount = maximumColumnCount
        self.compactColumnCount = compactColumnCount
        self.spacing = spacing
        self.content = content()
    }

    var body: some View {
        LazyVGrid(columns: columns, spacing: spacing) {
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            GeometryReader { proxy in
                Color.clear.preference(key: BrewWidthPreferenceKey.self, value: proxy.size.width)
            }
        }
        .onPreferenceChange(BrewWidthPreferenceKey.self) { width in
            availableWidth = width
        }
    }

    private var columns: [GridItem] {
        if BrewLayout.prefersSingleColumn(for: dynamicTypeSize) {
            return [GridItem(.flexible())]
        }
        if horizontalSizeClass == .compact {
            return Array(
                repeating: GridItem(.flexible(), spacing: spacing),
                count: max(1, compactColumnCount)
            )
        }
        let adjustedMinimum = BrewLayout.minimumColumnWidth(minimumColumnWidth, for: dynamicTypeSize)
        let count = BrewLayout.columnCount(
            width: availableWidth,
            minimumColumnWidth: adjustedMinimum,
            maximumColumnCount: max(1, maximumColumnCount),
            spacing: spacing
        )
        return Array(repeating: GridItem(.flexible(), spacing: spacing), count: count)
    }
}

struct BrewAccessibilityStack<Content: View>: View {
    let spacing: CGFloat
    let content: Content

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    init(spacing: CGFloat = 12, @ViewBuilder content: () -> Content) {
        self.spacing = spacing
        self.content = content()
    }

    var body: some View {
        if BrewLayout.prefersSingleColumn(for: dynamicTypeSize) {
            VStack(alignment: .leading, spacing: spacing) {
                content
            }
        } else {
            HStack(spacing: spacing) {
                content
            }
        }
    }
}

private struct BrewContentFrameModifier: ViewModifier {
    let maximumWidth: CGFloat

    func body(content: Content) -> some View {
        content
            .frame(maxWidth: maximumWidth)
            .frame(maxWidth: .infinity, alignment: .center)
            .background(BrewTheme.background)
    }
}

private struct BrewPagePaddingModifier: ViewModifier {
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    func body(content: Content) -> some View {
        content.padding(BrewLayout.contentPadding(for: horizontalSizeClass))
    }
}

extension View {
    func brewContentFrame(maxWidth: CGFloat = BrewLayout.maximumContentWidth) -> some View {
        modifier(BrewContentFrameModifier(maximumWidth: maxWidth))
    }

    func brewPagePadding() -> some View {
        modifier(BrewPagePaddingModifier())
    }
}
