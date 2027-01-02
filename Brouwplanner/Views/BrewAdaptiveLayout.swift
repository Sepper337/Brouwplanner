import SwiftUI

enum BrewLayout {
    static let maximumContentWidth: CGFloat = 1120
    static let formContentWidth: CGFloat = 960
    static let editorContentWidth: CGFloat = 1120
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

    static func maximumGridWidth(
        minimumColumnWidth: CGFloat,
        maximumColumnCount: Int,
        spacing: CGFloat = gridSpacing
    ) -> CGFloat {
        let count = max(1, maximumColumnCount)
        return CGFloat(count + 1) * minimumColumnWidth + CGFloat(count) * spacing - 1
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
        if usesAdaptiveColumns {
            LazyVGrid(columns: adaptiveColumns, spacing: spacing) {
                content
            }
            .frame(maxWidth: maximumWidth)
            .frame(maxWidth: .infinity, alignment: .center)
        } else {
            LazyVGrid(columns: fixedColumns, spacing: spacing) {
                content
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var usesAdaptiveColumns: Bool {
        horizontalSizeClass == .regular && !BrewLayout.prefersSingleColumn(for: dynamicTypeSize)
    }

    private var adjustedMinimum: CGFloat {
        BrewLayout.minimumColumnWidth(minimumColumnWidth, for: dynamicTypeSize)
    }

    private var maximumWidth: CGFloat {
        BrewLayout.maximumGridWidth(
            minimumColumnWidth: adjustedMinimum,
            maximumColumnCount: maximumColumnCount,
            spacing: spacing
        )
    }

    private var adaptiveColumns: [GridItem] {
        [GridItem(.adaptive(minimum: adjustedMinimum), spacing: spacing)]
    }

    private var fixedColumns: [GridItem] {
        let count = BrewLayout.prefersSingleColumn(for: dynamicTypeSize) ? 1 : max(1, compactColumnCount)
        return Array(repeating: GridItem(.flexible(), spacing: spacing), count: count)
    }
}

struct BrewFormGrid<Content: View>: View {
    let minimumColumnWidth: CGFloat
    let maximumColumnCount: Int
    let spacing: CGFloat
    let content: Content

    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    init(
        minimumColumnWidth: CGFloat = 320,
        maximumColumnCount: Int = 2,
        spacing: CGFloat = 12,
        @ViewBuilder content: () -> Content
    ) {
        self.minimumColumnWidth = minimumColumnWidth
        self.maximumColumnCount = maximumColumnCount
        self.spacing = spacing
        self.content = content()
    }

    var body: some View {
        if horizontalSizeClass == .regular && !BrewLayout.prefersSingleColumn(for: dynamicTypeSize) {
            BrewAdaptiveGrid(
                minimumColumnWidth: minimumColumnWidth,
                maximumColumnCount: maximumColumnCount,
                compactColumnCount: 1,
                spacing: spacing
            ) {
                content
            }
        } else {
            content
        }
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
