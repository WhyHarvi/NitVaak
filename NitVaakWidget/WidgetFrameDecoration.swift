import SwiftUI

/// Draws the border and ornamental treatment for `WidgetFrameStyle` around a
/// widget's content. This is presentation only — `WidgetFrameStyle` itself
/// (the stored choice) lives in the shared model layer since the main app's
/// Settings picker needs it too; only the widget extension renders it.
struct WidgetFrame<Content: View>: View {
    let style: WidgetFrameStyle
    let palette: WidgetThemePalette
    @ViewBuilder let content: Content

    var body: some View {
        switch style {
        case .plain:
            content
        case .framed:
            bordered { content }
        case .illuminated:
            bordered {
                VStack(spacing: 6) {
                    WidgetOrnamentalRule(color: palette.accent)
                    content
                    WidgetOrnamentalRule(color: palette.accent)
                }
            }
        }
    }

    private func bordered<Inner: View>(@ViewBuilder _ inner: () -> Inner) -> some View {
        inner()
            .padding(10)
            .overlay {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .strokeBorder(palette.accent.opacity(0.55), lineWidth: 1)
            }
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
