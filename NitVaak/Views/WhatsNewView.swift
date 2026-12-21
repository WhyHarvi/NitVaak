import SwiftUI

/// Shown once after an update, so people who already use NitVaak find out what they
/// can now do. See `WhatsNew`.
struct WhatsNewView: View {
    let openStudio: () -> Void
    let openGuide: () -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var payload = try? HukamnamaWidgetCache().read()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                Text("What’s new in NitVaak")
                    .font(.system(.title, design: .serif, weight: .semibold))
                    .foregroundStyle(NitVaakTheme.ink)
                    .accessibilityAddTraits(.isHeader)

                compactPreview

                VStack(alignment: .leading, spacing: 20) {
                    row(
                        icon: "paintpalette",
                        title: "Every design is free",
                        detail: "All widget designs, colors, Gurmukhi typefaces and frames are now open to everyone."
                    )
                    row(
                        icon: "rectangle.compress.vertical",
                        title: "Compact Hukamnama widget",
                        detail: "The opening lines, Ang and date in a smaller widget, as one of you requested."
                    )
                    row(
                        icon: "arrow.clockwise",
                        title: "Widgets that keep up",
                        detail: "Hukamnama widgets now find each day’s new Hukamnama on their own, even if you don’t open the app."
                    )
                }

                VStack(spacing: 12) {
                    Button {
                        dismiss()
                        openStudio()
                    } label: {
                        Text("Choose a design")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(NitVaakTheme.moss, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .foregroundStyle(.white)
                    }
                    Button {
                        dismiss()
                        openGuide()
                    } label: {
                        Text("How to add the compact widget")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(NitVaakTheme.moss.opacity(0.12), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .foregroundStyle(NitVaakTheme.moss)
                    }
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 32)
        }
        .background(NitVaakTheme.canvas.ignoresSafeArea())
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Done") { dismiss() }
            }
        }
    }

    /// The real widget with the Hukamnama already on this phone; left out without one.
    @ViewBuilder
    private var compactPreview: some View {
        if let payload {
            CompactHukamnamaTile(design: WidgetDesignPreset.darbar.design, payload: payload)
                .shadow(color: .black.opacity(0.18), radius: 16, y: 8)
                .frame(maxWidth: .infinity)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("The compact Hukamnama widget in the Darbar design")
        }
    }

    private func row(icon: String, title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: 16) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(NitVaakTheme.moss)
                .frame(width: 30)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.headline)
                    .foregroundStyle(NitVaakTheme.ink)
                Text(detail)
                    .font(.subheadline)
                    .foregroundStyle(NitVaakTheme.secondaryInk)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .combine)
    }
}
