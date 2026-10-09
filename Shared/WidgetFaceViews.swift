import SwiftUI
import WidgetKit

/// Home Screen widget sizes the shared face can lay out for.
enum WidgetFaceSize: CaseIterable {
    case small
    case medium
    case large

    /// Gurbani point sizes to try, largest first, until the whole text fits.
    /// Two-point steps above 20pt and one-point steps below keep the chosen
    /// size close to the largest that fits without measuring every size.
    var verseSizes: [CGFloat] {
        switch self {
        case .small: Self.sizes(from: 24, through: 12)
        case .medium: Self.sizes(from: 28, through: 12)
        case .large: Self.sizes(from: 36, through: 14)
        }
    }

    private static func sizes(from largest: CGFloat, through smallest: CGFloat) -> [CGFloat] {
        Array(stride(from: largest, to: 20, by: -2)) + Array(stride(from: min(largest, 20), through: smallest, by: -1))
    }

    /// The Gurbani must stay at least this large before a translation or the
    /// Ang footer may share the space; otherwise those are left out.
    var preferredMinimumVerseSize: CGFloat {
        switch self {
        case .small: 15
        case .medium: 16
        case .large: 18
        }
    }

    var symbolSize: CGFloat {
        switch self {
        case .small: 14
        case .medium: 16
        case .large: 18
        }
    }
}

/// Full-bleed widget background: the theme gradient, its glow, and the frame's
/// border and ornaments, drawn concentric with the widget's corners in the
/// margin around the content. Widgets use it as their `containerBackground`
/// and Widget Studio draws it behind its previews, so the two always match.
struct WidgetBackground: View {
    let design: WidgetDesign

    var body: some View {
        let palette = design.colorTheme.palette
        ZStack {
            LinearGradient(colors: palette.backgroundStops, startPoint: .top, endPoint: .bottom)
            if let glow = palette.glow {
                EllipticalGradient(
                    colors: [glow, glow.opacity(0)],
                    center: palette.glowCenter,
                    startRadiusFraction: 0,
                    endRadiusFraction: 0.8
                )
            }
            WidgetFrameBorder(style: design.frameStyle, color: palette.accent)
        }
    }
}

private struct WidgetFrameBorder: View {
    let style: WidgetFrameStyle
    let color: Color

    var body: some View {
        switch style {
        case .plain:
            EmptyView()
        case .hairline:
            ContainerRelativeShape()
                .inset(by: 8)
                .strokeBorder(color.opacity(0.4), lineWidth: 0.5)
        case .framed:
            ContainerRelativeShape()
                .inset(by: 8)
                .strokeBorder(color.opacity(0.55), lineWidth: 1)
        case .illuminated:
            ZStack {
                ContainerRelativeShape()
                    .inset(by: 8)
                    .strokeBorder(color.opacity(0.55), lineWidth: 1)
                VStack {
                    WidgetOrnamentalRule(color: color)
                    Spacer(minLength: 0)
                    WidgetOrnamentalRule(color: color)
                }
                .frame(maxWidth: 120)
                .padding(.horizontal, 24)
                .padding(.vertical, 13)
            }
        case .manuscript:
            ZStack {
                ContainerRelativeShape()
                    .inset(by: 6)
                    .strokeBorder(color.opacity(0.7), lineWidth: 1.2)
                ContainerRelativeShape()
                    .inset(by: 10)
                    .strokeBorder(color.opacity(0.4), lineWidth: 0.5)
            }
            .overlay(alignment: .top) { jewel.offset(y: 4) }
            .overlay(alignment: .bottom) { jewel.offset(y: -4) }
        }
    }

    private var jewel: some View {
        Rectangle()
            .fill(color)
            .frame(width: 5, height: 5)
            .rotationEffect(.degrees(45))
    }
}

private struct WidgetOrnamentalRule: View {
    let color: Color

    var body: some View {
        HStack(spacing: 6) {
            Capsule().fill(color.opacity(0.45)).frame(height: 1)
            Circle().fill(color.opacity(0.7)).frame(width: 3, height: 3)
            Capsule().fill(color.opacity(0.45)).frame(height: 1)
        }
    }
}

/// Content-side half of `WidgetFrameStyle`: breathing room inside the border
/// that `WidgetBackground` draws.
struct WidgetFrame<Content: View>: View {
    let style: WidgetFrameStyle
    @ViewBuilder let content: Content

    var body: some View {
        switch style {
        case .plain: content
        case .hairline, .framed, .illuminated: content.padding(4)
        case .manuscript: content.padding(6)
        }
    }
}

/// The shared Home Screen layout for every NitVaak widget: a header (ੴ, an
/// optional eyebrow, and on small and medium widgets the Ang), the complete
/// Gurbani at the largest size that fits, an optional meaning (medium and
/// large only), and on large widgets an Ang footer.
///
/// The Gurbani always wins the space: the meaning and footer are kept only
/// while the Gurbani can stay at `preferredMinimumVerseSize` or larger.
struct WidgetVerseFace: View {
    let design: WidgetDesign
    let size: WidgetFaceSize
    let gurmukhi: String
    var meaning: String? = nil
    var reference: String? = nil
    var eyebrow: String? = nil

    private var palette: WidgetThemePalette { design.colorTheme.palette }
    private var alignment: WidgetTextAlignment { design.alignment }
    private var spacing: CGFloat { size == .large ? 12 : 8 }
    private var visibleMeaning: String? { size == .small ? nil : meaning }
    private var visibleReference: String? { design.showsReference ? reference : nil }
    /// Small and medium widgets carry the Ang in the header to save a row.
    private var headerReference: String? { size == .large ? nil : visibleReference }
    private var footerReference: String? { size == .large ? visibleReference : nil }
    private var headerCaption: String? {
        let parts = [size == .small ? nil : eyebrow, headerReference].compactMap { $0 }
        return parts.isEmpty ? nil : parts.joined(separator: " · ").uppercased()
    }

    var body: some View {
        WidgetFrame(style: design.frameStyle) {
            ViewThatFits(in: .vertical) {
                ForEach(layouts, id: \.self) { layout in
                    composition(layout)
                }
                // Last resort for unusually long text: shrink a little rather than clip.
                composition(
                    Layout(verseSize: size.verseSizes.last ?? 12, showsMeaning: false, showsFooter: false),
                    fixedVerseHeight: false
                )
                .minimumScaleFactor(0.7)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: alignment.frame)
        }
    }

    private struct Layout: Hashable {
        let verseSize: CGFloat
        let showsMeaning: Bool
        let showsFooter: Bool
    }

    /// Every arrangement to try, best first. A single flat list is needed
    /// because a nested ViewThatFits reports its ideal size, not its fitted one.
    private var layouts: [Layout] {
        var layouts: [Layout] = []
        func add(minimum: CGFloat, meaning: Bool, footer: Bool) {
            for verseSize in size.verseSizes where verseSize >= minimum {
                layouts.append(Layout(verseSize: verseSize, showsMeaning: meaning, showsFooter: footer))
            }
        }
        let hasFooter = footerReference != nil
        if visibleMeaning != nil {
            add(minimum: size.preferredMinimumVerseSize, meaning: true, footer: hasFooter)
        }
        if hasFooter {
            add(minimum: size.preferredMinimumVerseSize, meaning: false, footer: true)
        }
        add(minimum: 0, meaning: false, footer: false)
        return layouts
    }

    private func composition(_ layout: Layout, fixedVerseHeight: Bool = true) -> some View {
        VStack(alignment: alignment.horizontal, spacing: spacing) {
            if design.showsSymbol || headerCaption != nil {
                header
            }
            verseText(layout.verseSize, fixedHeight: fixedVerseHeight)
            if layout.showsMeaning, let visibleMeaning {
                meaningText(visibleMeaning)
            }
            if layout.showsFooter, let footerReference {
                caption(footerReference.uppercased())
            }
        }
    }

    private var header: some View {
        HStack(spacing: 7) {
            if design.showsSymbol {
                Text("ੴ")
                    .font(design.fontOption.font(size: size.symbolSize, weight: .semibold))
                    .foregroundStyle(palette.symbol)
                    .widgetAccentable()
                    .accessibilityLabel("Ik Onkar")
            }
            if let headerCaption {
                caption(headerCaption)
            }
        }
    }

    private func verseText(_ pointSize: CGFloat, fixedHeight: Bool) -> some View {
        Text(gurmukhi)
            .font(design.fontOption.font(size: pointSize))
            .foregroundStyle(palette.primaryText)
            .lineSpacing(pointSize * 0.12)
            .multilineTextAlignment(alignment.text)
            .fixedSize(horizontal: false, vertical: fixedHeight)
            .frame(maxWidth: .infinity, alignment: alignment.frame)
    }

    private func meaningText(_ text: String) -> some View {
        Text(text)
            .font(size == .large ? .subheadline : .caption2)
            .foregroundStyle(palette.secondaryText)
            .lineSpacing(size == .large ? 3 : 0)
            .lineLimit(size == .large ? 5 : 2)
            .multilineTextAlignment(alignment.text)
            .frame(maxWidth: .infinity, alignment: alignment.frame)
    }

    private func caption(_ text: String) -> some View {
        Text(text)
            .font(.caption2.weight(.semibold))
            .tracking(0.8)
            .foregroundStyle(palette.secondaryText)
            .lineLimit(1)
    }
}
