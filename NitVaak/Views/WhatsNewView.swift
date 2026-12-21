import SwiftUI

/// Shown once after an update, so people who already use NitVaak find out what they
/// can now do. See `WhatsNew`.
struct WhatsNewView: View {
    let items: [WhatsNew.Item]
    let openReminder: () -> Void
    let openStudio: () -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var payload = try? HukamnamaWidgetCache().read()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                Text("What’s new in NitVaak")
                    .font(.system(.title, design: .serif, weight: .semibold))
                    .foregroundStyle(NitVaakTheme.ink)
                    .accessibilityAddTraits(.isHeader)

                if items.contains(.compactWidget) {
                    compactPreview
                }

                VStack(alignment: .leading, spacing: 20) {
                    ForEach(items, id: \.self) { item in
                        row(icon: item.icon, title: item.title, detail: item.detail)
                    }
                }
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 32)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(NitVaakTheme.canvas.ignoresSafeArea())
        .safeAreaInset(edge: .bottom) { buttons }
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Done") { dismiss() }
            }
        }
    }

    private var buttons: some View {
        VStack(spacing: 10) {
            button("Set a daily reminder", isPrimary: true, action: openReminder)
            button("Choose a design", isPrimary: false, action: openStudio)
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 12)
        .background(NitVaakTheme.canvas)
    }

    private func button(_ title: String, isPrimary: Bool, action: @escaping () -> Void) -> some View {
        Button {
            dismiss()
            action()
        } label: {
            Text(title)
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(
                    isPrimary ? NitVaakTheme.moss : NitVaakTheme.moss.opacity(0.12),
                    in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                )
                .foregroundStyle(isPrimary ? .white : NitVaakTheme.moss)
        }
        .buttonStyle(.plain)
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

private extension WhatsNew.Item {
    var icon: String {
        switch self {
        case .reminder: "bell"
        case .share: "square.and.arrow.up"
        case .lockScreen: "lock.iphone"
        case .freeDesigns: "paintpalette"
        case .compactWidget: "rectangle.compress.vertical"
        case .selfUpdating: "arrow.clockwise"
        }
    }

    var title: String {
        switch self {
        case .reminder: "Daily reminder"
        case .share: "Share as a picture"
        case .lockScreen: "Hukamnama on the Lock Screen"
        case .freeDesigns: "Every design is free"
        case .compactWidget: "Compact Hukamnama widget"
        case .selfUpdating: "Widgets that keep up"
        }
    }

    var detail: String {
        switch self {
        case .reminder: "Choose a time and your iPhone reminds you to read the Hukamnama."
        case .share: "Send the Hukamnama to family and friends in any design, with the opening lines or the full text."
        case .lockScreen: "Today’s Hukamnama now has Lock Screen widgets."
        case .freeDesigns: "All widget designs, colors, Gurmukhi typefaces and frames are now open to everyone."
        case .compactWidget: "The opening lines, Ang and date in a smaller widget, as one of you requested."
        case .selfUpdating: "Hukamnama widgets now find each day’s new Hukamnama on their own, even if you don’t open the app."
        }
    }
}
