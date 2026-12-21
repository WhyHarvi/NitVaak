import SwiftUI

/// Plain-language guide to adding NitVaak widgets, restyling them from Widget
/// Studio, and fixing the common hiccups.
struct WidgetGuideView: View {
    var showsDoneButton = false

    @EnvironmentObject private var router: AppRouter
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 32) {
                intro
                widgetCatalog
                studioCallout

                guideSection(
                    "Add to your Home Screen",
                    icon: "apps.iphone",
                    steps: [
                        "Touch and hold an empty spot on your Home Screen until the apps jiggle.",
                        "Tap **Edit** in the top corner, then **Add Widget**. On iOS 17, tap **+** instead.",
                        "Search for **NitVaak** and choose a widget.",
                        "Swipe to pick a size, then tap **Add Widget**.",
                        "Drag it where you like and tap **Done**."
                    ]
                )

                guideSection(
                    "Add to your Lock Screen",
                    icon: "lock.iphone",
                    steps: [
                        "Touch and hold the Lock Screen, then tap **Customize** and choose **Lock Screen**.",
                        "Tap the widget area below the clock.",
                        "Choose **NitVaak**, then swipe to the widget you want: **Today’s Hukamnama**, **NitVaak** or **Short Gurbani**.",
                        "Tap **Done**."
                    ]
                )

                guideSection(
                    "Give one widget its own look",
                    icon: "slider.horizontal.3",
                    steps: [
                        "Touch and hold the widget and tap **Edit Widget**.",
                        "Tap **Design** and choose a look. NitVaak widgets also let you set how often Gurbani rotates.",
                        "To follow Widget Studio again, choose **My Studio Design**."
                    ]
                )

                tips
                troubleshooting
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 40)
        }
        .background(NitVaakTheme.canvas.ignoresSafeArea())
        .navigationTitle("Widget Guide")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if showsDoneButton {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    private var intro: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Keep Gurbani in view")
                .font(.system(.title2, design: .serif, weight: .semibold))
                .foregroundStyle(NitVaakTheme.ink)
            Text("NitVaak widgets work offline and refresh on their own. Add one once, then restyle it from the app whenever you like.")
                .font(.subheadline)
                .foregroundStyle(NitVaakTheme.secondaryInk)
        }
    }

    private var widgetCatalog: some View {
        VStack(spacing: 0) {
            catalogRow(
                icon: "text.book.closed",
                title: "NitVaak",
                detail: "Gurbani that rotates on your schedule",
                sizes: "Small · Medium · Large · Lock Screen"
            )
            Divider().overlay(NitVaakTheme.hairline).padding(.leading, 58)
            catalogRow(
                icon: "sun.max",
                title: "Today’s Hukamnama",
                detail: "The verified daily Hukamnama from Sri Harmandir Sahib",
                sizes: "Medium · Large · Lock Screen"
            )
            Divider().overlay(NitVaakTheme.hairline).padding(.leading, 58)
            catalogRow(
                icon: "rectangle.compress.vertical",
                title: "Compact Hukamnama",
                detail: "The opening lines of the Hukamnama in a smaller widget, with its Ang and date",
                sizes: "Small · Medium"
            )
            Divider().overlay(NitVaakTheme.hairline).padding(.leading, 58)
            catalogRow(
                icon: "text.quote",
                title: "Short Gurbani",
                detail: "A complete one- or two-line verse with its meaning",
                sizes: "Small · Medium · Large · Lock Screen"
            )
        }
        .background(NitVaakTheme.cardSurface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(NitVaakTheme.hairline, lineWidth: 0.75)
        }
    }

    private func catalogRow(icon: String, title: String, detail: String, sizes: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(NitVaakTheme.moss)
                .frame(width: 28)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(NitVaakTheme.ink)
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(NitVaakTheme.secondaryInk)
                Text(sizes.uppercased())
                    .font(.caption2.weight(.semibold))
                    .tracking(0.8)
                    .foregroundStyle(NitVaakTheme.gold)
                    .padding(.top, 2)
            }
            Spacer(minLength: 0)
        }
        .padding(16)
        .accessibilityElement(children: .combine)
    }

    private var studioCallout: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                Image(systemName: "paintbrush.pointed.fill")
                    .foregroundStyle(NitVaakTheme.gold)
                    .accessibilityHidden(true)
                Text("Change every widget in one tap")
                    .font(.headline)
                    .foregroundStyle(NitVaakTheme.ink)
            }
            Text("Open Widget Studio and tap a design. Every widget set to **My Studio Design** (the default) changes within seconds. There’s no need to edit your Home Screen.")
                .font(.subheadline)
                .foregroundStyle(NitVaakTheme.secondaryInk)
                .fixedSize(horizontal: false, vertical: true)
            Button {
                router.openWidgetStudio()
                dismiss()
            } label: {
                Label("Open Widget Studio", systemImage: "arrow.right")
                    .labelStyle(TrailingIconLabelStyle())
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                    .background(NitVaakTheme.moss, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .foregroundStyle(.white)
            }
            .buttonStyle(.plain)
        }
        .padding(20)
        .background(NitVaakTheme.featuredSurface, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(NitVaakTheme.gold.opacity(0.24), lineWidth: 0.75)
        }
    }

    private func guideSection(_ title: String, icon: String, steps: [LocalizedStringKey]) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Label(title, systemImage: icon)
                .font(.title3.weight(.semibold))
                .foregroundStyle(NitVaakTheme.ink)

            VStack(alignment: .leading, spacing: 14) {
                ForEach(Array(steps.enumerated()), id: \.offset) { index, step in
                    HStack(alignment: .firstTextBaseline, spacing: 12) {
                        Text("\(index + 1)")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.white)
                            .frame(width: 24, height: 24)
                            .background(NitVaakTheme.moss, in: Circle())
                            .alignmentGuide(.firstTextBaseline) { $0[VerticalAlignment.center] + 5 }
                            .accessibilityLabel("Step \(index + 1)")
                        Text(step)
                            .font(.subheadline)
                            .foregroundStyle(NitVaakTheme.ink)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(NitVaakTheme.cardSurface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .stroke(NitVaakTheme.hairline, lineWidth: 0.75)
            }
        }
    }

    private var tips: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label("Good to know", systemImage: "lightbulb")
                .font(.title3.weight(.semibold))
                .foregroundStyle(NitVaakTheme.ink)

            VStack(alignment: .leading, spacing: 16) {
                tip(
                    icon: "square.stack",
                    title: "Make a Smart Stack",
                    detail: "Drag one NitVaak widget onto another to keep Hukamnama and Gurbani in one spot. Swipe to switch."
                )
                tip(
                    icon: "powerplug",
                    title: "StandBy",
                    detail: "Charge your iPhone on its side while it’s locked and small NitVaak widgets appear in StandBy."
                )
                tip(
                    icon: "circle.lefthalf.filled",
                    title: "Tinted and clear icons",
                    detail: "If your Home Screen uses tinted or clear icons, iOS recolors widgets to match. Your typeface, frame and layout still apply."
                )
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(NitVaakTheme.cardSurface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .stroke(NitVaakTheme.hairline, lineWidth: 0.75)
            }
        }
    }

    private func tip(icon: String, title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .foregroundStyle(NitVaakTheme.clay)
                .frame(width: 24)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(NitVaakTheme.ink)
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(NitVaakTheme.secondaryInk)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private var troubleshooting: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label("If something looks off", systemImage: "wrench.and.screwdriver")
                .font(.title3.weight(.semibold))
                .foregroundStyle(NitVaakTheme.ink)

            VStack(spacing: 0) {
                question(
                    "My widget says “Open NitVaak”",
                    answer: "Open the app once. NitVaak prepares Gurbani offline for your widgets, and after that they update on their own."
                )
                Divider().overlay(NitVaakTheme.hairline)
                question(
                    "The design didn’t change",
                    answer: "Touch and hold the widget, tap Edit Widget, and check that Design is set to My Studio Design. iOS can take a few seconds to redraw."
                )
                if FeatureFlags.purchasesEnabled {
                    Divider().overlay(NitVaakTheme.hairline)
                    question(
                        "A Premium design shows as Classic",
                        answer: "Premium designs need an active NitVaak Premium subscription. If you’ve subscribed before, tap Restore Purchases on the Premium screen."
                    )
                }
                Divider().overlay(NitVaakTheme.hairline)
                question(
                    "Today’s Hukamnama hasn’t appeared",
                    answer: "The Hukamnama is published around Amrit Vela in Amritsar. Until then the widget shows the most recent verified one. It keeps checking on its own, and opening NitVaak updates it straight away."
                )
            }
            .padding(.horizontal, 18)
            .background(NitVaakTheme.cardSurface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .stroke(NitVaakTheme.hairline, lineWidth: 0.75)
            }
        }
    }

    private func question(_ title: String, answer: String) -> some View {
        DisclosureGroup {
            Text(answer)
                .font(.subheadline)
                .foregroundStyle(NitVaakTheme.secondaryInk)
                .frame(maxWidth: .infinity, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.bottom, 14)
        } label: {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(NitVaakTheme.ink)
                .multilineTextAlignment(.leading)
        }
        .tint(NitVaakTheme.moss)
        .padding(.vertical, 14)
    }
}

private struct TrailingIconLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 8) {
            configuration.title
            configuration.icon
        }
    }
}
