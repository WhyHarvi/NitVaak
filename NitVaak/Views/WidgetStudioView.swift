import SwiftUI

/// One place to design every NitVaak widget: tap a design and every widget set
/// to "My Studio Design" restyles within seconds — no Home Screen editing.
/// If purchases are ever enabled, locked designs can be previewed before unlocking.
struct WidgetStudioView: View {
    @EnvironmentObject private var preferences: PreferencesService
    @EnvironmentObject private var store: StoreService
    @EnvironmentObject private var router: AppRouter
    @Environment(\.scenePhase) private var scenePhase

    @State private var family: WidgetPreviewFamily = .medium
    @State private var trialDesign: WidgetDesign?
    @State private var samples = WidgetPreviewSamples.placeholder
    @State private var installed: InstalledWidgets?
    @State private var confirmation: String?
    @State private var applyCount = 0
    @State private var showPremium = false
    @AppStorage("hasDismissedCompactSuggestion") private var hasDismissedCompactSuggestion = false

    /// What the widgets render right now.
    private var liveDesign: WidgetDesign { preferences.design.available(isPremium: store.isPremium) }
    /// What the editor shows and edits: a locked design being previewed, or the live one.
    private var workingDesign: WidgetDesign { trialDesign ?? liveDesign }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 32) {
                previewSection
                if installed?.couldTryCompactHukamnama == true, !hasDismissedCompactSuggestion {
                    compactSuggestion
                }
                designsSection
                fineTuneSection
                yourWidgetsSection
            }
            .padding(.horizontal, 20)
            .padding(.top, 4)
            .padding(.bottom, 40)
        }
        .background(NitVaakTheme.canvas.ignoresSafeArea())
        .navigationTitle("Widget Studio")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    router.isShowingWidgetGuide = true
                } label: {
                    Label("Widget guide", systemImage: "questionmark.circle")
                }
            }
        }
        .overlay(alignment: .bottom) { confirmationToast }
        .sensoryFeedback(.selection, trigger: applyCount)
        .sheet(isPresented: $router.isShowingWidgetGuide) {
            NavigationStack { WidgetGuideView(showsDoneButton: true) }
        }
        .sheet(isPresented: $showPremium) {
            NavigationStack { PremiumView() }
        }
        .task(id: "\(preferences.displayLanguage.rawValue)|\(preferences.frequency.rawValue)") {
            await loadSamples()
        }
        .task(id: scenePhase) {
            guard scenePhase == .active else { return }
            installed = await InstalledWidgets.load()
        }
        .onChange(of: store.isPremium) { _, isPremium in
            if isPremium, let trialDesign { apply(trialDesign) }
        }
    }

    // MARK: Preview

    private var previewSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Design once. Every widget set to My Studio Design updates in seconds.")
                .font(.subheadline)
                .foregroundStyle(NitVaakTheme.secondaryInk)

            Picker("Widget size", selection: $family.animation(.snappy)) {
                ForEach(WidgetPreviewFamily.allCases) { family in
                    Text(family.title).tag(family)
                }
            }
            .pickerStyle(.segmented)

            previewStage
            statusRow
        }
    }

    private var previewStage: some View {
        let content = samples[family]
        return ZStack {
            if family == .lockScreen {
                LockScreenPreview(design: workingDesign, content: content)
            } else if let size = family.faceSize {
                stageWallpaper
                GeometryReader { proxy in
                    let scale = min(1, (proxy.size.width - 28) / size.previewSize.width)
                    HStack(spacing: 24) {
                        WidgetPreviewTile(design: workingDesign, size: size, content: content)
                            .shadow(color: .black.opacity(0.18), radius: 16, y: 8)
                        if size == .small {
                            ghostIcons
                        }
                    }
                    .scaleEffect(scale)
                    .frame(width: proxy.size.width, height: proxy.size.height)
                }
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: stageHeight)
        .clipShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
        .animation(.snappy, value: workingDesign)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Preview of a \(family.title) widget in the \(designName(workingDesign)) design")
    }

    private var stageHeight: CGFloat {
        switch family {
        case .lockScreen: 268
        case .small, .medium: 158 + 44
        case .large: 354 + 36
        }
    }

    private var stageWallpaper: some View {
        LinearGradient(
            colors: [
                Color(light: Color(red: 0.70, green: 0.74, blue: 0.66), dark: Color(red: 0.16, green: 0.19, blue: 0.16)),
                Color(light: Color(red: 0.82, green: 0.72, blue: 0.62), dark: Color(red: 0.23, green: 0.17, blue: 0.14))
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    /// Stand-in app icons so the small preview reads as a Home Screen.
    private var ghostIcons: some View {
        Grid(horizontalSpacing: 18, verticalSpacing: 18) {
            ForEach(0..<2, id: \.self) { _ in
                GridRow {
                    ForEach(0..<2, id: \.self) { _ in
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(.white.opacity(0.32))
                            .frame(width: 60, height: 60)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var statusRow: some View {
        if let trialDesign {
            HStack(spacing: 12) {
                Image(systemName: "lock.fill")
                    .foregroundStyle(NitVaakTheme.gold)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Previewing \(designName(trialDesign))")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(NitVaakTheme.ink)
                    Text("Unlock Premium to put it on your widgets.")
                        .font(.caption)
                        .foregroundStyle(NitVaakTheme.secondaryInk)
                }
                Spacer(minLength: 8)
                Button("Unlock") { showPremium = true }
                    .buttonStyle(.borderedProminent)
                    .tint(NitVaakTheme.moss)
                Button {
                    withAnimation(.snappy) { self.trialDesign = nil }
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title3)
                        .foregroundStyle(NitVaakTheme.secondaryInk)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Stop previewing")
            }
            .padding(14)
            .background(NitVaakTheme.cardSurface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(NitVaakTheme.gold.opacity(0.35), lineWidth: 0.75)
            }
        } else {
            Label {
                Text("Live on your widgets · \(designName(liveDesign))")
            } icon: {
                Image(systemName: "checkmark.circle.fill").foregroundStyle(NitVaakTheme.moss)
            }
            .font(.footnote.weight(.medium))
            .foregroundStyle(NitVaakTheme.secondaryInk)
        }
    }

    // MARK: Suggestion

    /// For people who added the full Hukamnama widget before the compact one existed.
    private var compactSuggestion: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: "rectangle.compress.vertical")
                .font(.title3)
                .foregroundStyle(NitVaakTheme.moss)
                .frame(width: 28)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text("Try the compact Hukamnama widget")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(NitVaakTheme.ink)
                Text("The opening lines, Ang and date in a smaller space than the one on your Home Screen.")
                    .font(.caption)
                    .foregroundStyle(NitVaakTheme.secondaryInk)
                    .fixedSize(horizontal: false, vertical: true)
                Button("Show me how") { router.isShowingWidgetGuide = true }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(NitVaakTheme.moss)
                    .frame(minHeight: 36)
                    .buttonStyle(.plain)
            }
            Spacer(minLength: 0)
            Button {
                withAnimation(.snappy) { hasDismissedCompactSuggestion = true }
            } label: {
                Image(systemName: "xmark")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(NitVaakTheme.secondaryInk)
                    .frame(width: 32, height: 32)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Dismiss suggestion")
        }
        .padding(16)
        .background(NitVaakTheme.cardSurface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(NitVaakTheme.hairline, lineWidth: 0.75)
        }
    }

    // MARK: Designs

    private var designsSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            sectionHeading("Designs", detail: "One tap applies everywhere")
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: 14) {
                    ForEach(WidgetDesignPreset.allCases) { preset in
                        presetCard(preset)
                    }
                }
                .padding(.vertical, 6)
            }
            .contentMargins(.horizontal, 20, for: .scrollContent)
            .padding(.horizontal, -20)
        }
    }

    private func presetCard(_ preset: WidgetDesignPreset) -> some View {
        let scale: CGFloat = 0.68
        let tileSize = WidgetFaceSize.small.previewSize
        let isSelected = WidgetDesignPreset.matching(workingDesign) == preset
        let isLocked = preset.isPremium && !store.isPremium
        return Button {
            choose(preset.design)
        } label: {
            VStack(alignment: .leading, spacing: 10) {
                WidgetPreviewTile(design: preset.design, size: .small, content: samples[.small])
                    .scaledPreview(scale, of: tileSize)
                    .overlay(alignment: .topTrailing) {
                        if isLocked { lockBadge.padding(6) }
                    }
                    .padding(3)
                    .overlay {
                        RoundedRectangle(cornerRadius: 22 * scale + 3, style: .continuous)
                            .strokeBorder(NitVaakTheme.moss, lineWidth: 2.5)
                            .opacity(isSelected ? 1 : 0)
                    }
                    .shadow(color: NitVaakTheme.shadow, radius: 8, y: 4)
                VStack(alignment: .leading, spacing: 2) {
                    Text(preset.title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(NitVaakTheme.ink)
                    Text(preset.tagline)
                        .font(.caption2)
                        .foregroundStyle(NitVaakTheme.secondaryInk)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.horizontal, 3)
            }
            .frame(width: tileSize.width * scale + 6)
        }
        .buttonStyle(.plain)
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(preset.title) design. \(preset.tagline)\(isLocked ? ". Premium" : "")")
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }

    // MARK: Fine-tune

    private var fineTuneSection: some View {
        VStack(alignment: .leading, spacing: 22) {
            sectionHeading("Make it yours", detail: "Adjust any design")

            optionRow("Color") {
                ForEach(WidgetColorTheme.allCases) { colorSwatch($0) }
            }
            optionRow("Typeface", note: "Also used for reading in the app") {
                ForEach(GurbaniFontOption.allCases) { fontChip($0) }
            }
            optionRow("Frame") {
                ForEach(WidgetFrameStyle.allCases) { frameChip($0) }
            }
            layoutCard
        }
    }

    private func optionRow<Content: View>(
        _ title: String,
        note: String? = nil,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.headline)
                .foregroundStyle(NitVaakTheme.ink)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: 12, content: content)
                    .padding(.vertical, 4)
            }
            .contentMargins(.horizontal, 20, for: .scrollContent)
            .padding(.horizontal, -20)
            .dynamicTypeSize(...DynamicTypeSize.xxLarge)
            if let note {
                Text(note)
                    .font(.caption)
                    .foregroundStyle(NitVaakTheme.secondaryInk)
            }
        }
    }

    private func colorSwatch(_ theme: WidgetColorTheme) -> some View {
        let isSelected = workingDesign.colorTheme == theme
        let isLocked = theme.isPremium && !store.isPremium
        let palette = theme.palette
        return Button {
            choose(workingDesign.with(\.colorTheme, theme))
        } label: {
            VStack(spacing: 6) {
                Text("ੴ")
                    .font(.system(size: 19, design: .serif))
                    .foregroundStyle(palette.symbol)
                    .frame(width: 52, height: 52)
                    .background(LinearGradient(colors: palette.backgroundStops, startPoint: .top, endPoint: .bottom), in: Circle())
                    .overlay(Circle().strokeBorder(NitVaakTheme.hairline, lineWidth: 0.75))
                    .padding(3)
                    .overlay(Circle().strokeBorder(NitVaakTheme.moss, lineWidth: 2).opacity(isSelected ? 1 : 0))
                    .overlay(alignment: .topTrailing) {
                        if isLocked { lockBadge }
                    }
                Text(theme.title)
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(isSelected ? NitVaakTheme.ink : NitVaakTheme.secondaryInk)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .frame(width: 78)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(theme.title) color\(isLocked ? ", Premium" : "")")
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }

    private func fontChip(_ option: GurbaniFontOption) -> some View {
        let isSelected = workingDesign.fontOption == option
        let isLocked = option.isPremium && !store.isPremium
        return Button {
            choose(workingDesign.with(\.fontOption, option))
        } label: {
            VStack(alignment: .leading, spacing: 4) {
                Text("ਨਿਤ ਵਾਕ")
                    .font(option.font(.title3))
                    .foregroundStyle(NitVaakTheme.ink)
                    .lineLimit(1)
                Text(option.title)
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(NitVaakTheme.secondaryInk)
                    .lineLimit(1)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .frame(minWidth: 100, alignment: .leading)
            .background(NitVaakTheme.cardSurface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(isSelected ? NitVaakTheme.moss : NitVaakTheme.hairline, lineWidth: isSelected ? 2 : 0.75)
            }
            .overlay(alignment: .topTrailing) {
                if isLocked { lockBadge.padding(6) }
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(option.title) typeface\(isLocked ? ", Premium" : "")")
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }

    private func frameChip(_ style: WidgetFrameStyle) -> some View {
        let isSelected = workingDesign.frameStyle == style
        let isLocked = style.isPremium && !store.isPremium
        let design = workingDesign.with(\.frameStyle, style)
        let shape = RoundedRectangle(cornerRadius: 16, style: .continuous)
        return Button {
            choose(design)
        } label: {
            VStack(spacing: 6) {
                WidgetFrame(style: style) {
                    Text("ੴ")
                        .font(.system(size: 17, design: .serif))
                        .foregroundStyle(design.colorTheme.palette.symbol)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                .padding(12)
                .frame(width: 72, height: 72)
                .background { WidgetBackground(design: design) }
                .clipShape(shape)
                .containerShape(shape)
                .padding(3)
                .overlay {
                    RoundedRectangle(cornerRadius: 19, style: .continuous)
                        .strokeBorder(NitVaakTheme.moss, lineWidth: 2)
                        .opacity(isSelected ? 1 : 0)
                }
                .overlay(alignment: .topTrailing) {
                    if isLocked { lockBadge }
                }
                Text(style.title)
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(isSelected ? NitVaakTheme.ink : NitVaakTheme.secondaryInk)
                    .lineLimit(1)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(style.title) frame\(isLocked ? ", Premium" : "")")
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }

    private var layoutCard: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                Text("Text alignment")
                    .foregroundStyle(NitVaakTheme.ink)
                Spacer(minLength: 8)
                Picker("Text alignment", selection: designBinding(\.alignment)) {
                    ForEach(WidgetTextAlignment.allCases) { alignment in
                        Text(alignment.title).tag(alignment)
                    }
                }
                .pickerStyle(.segmented)
                .fixedSize()
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)

            Divider().overlay(NitVaakTheme.hairline).padding(.leading, 16)

            Toggle("Show ੴ", isOn: designBinding(\.showsSymbol))
                .padding(.horizontal, 16)
                .padding(.vertical, 12)

            Divider().overlay(NitVaakTheme.hairline).padding(.leading, 16)

            Toggle("Show Ang number", isOn: designBinding(\.showsReference))
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
        }
        .tint(NitVaakTheme.moss)
        .foregroundStyle(NitVaakTheme.ink)
        .background(NitVaakTheme.cardSurface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(NitVaakTheme.hairline, lineWidth: 0.75)
        }
    }

    // MARK: Your widgets

    private var yourWidgetsSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            sectionHeading("Your widgets", detail: "")

            VStack(alignment: .leading, spacing: 16) {
                HStack(alignment: .top, spacing: 14) {
                    Image(systemName: widgetStatus.icon)
                        .font(.title2)
                        .foregroundStyle(widgetStatus.tint)
                        .frame(width: 32)
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(widgetStatus.title)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(NitVaakTheme.ink)
                        Text(widgetStatus.detail)
                            .font(.caption)
                            .foregroundStyle(NitVaakTheme.secondaryInk)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }

                Button {
                    router.isShowingWidgetGuide = true
                } label: {
                    Label(widgetStatus.guideTitle, systemImage: "book.pages")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(NitVaakTheme.moss.opacity(0.12), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .foregroundStyle(NitVaakTheme.moss)
                }
                .buttonStyle(.plain)
            }
            .padding(18)
            .background(NitVaakTheme.cardSurface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .stroke(NitVaakTheme.hairline, lineWidth: 0.75)
            }

            if workingDesign != .standard {
                Button("Reset to Classic") {
                    choose(.standard)
                }
                .font(.footnote.weight(.medium))
                .foregroundStyle(NitVaakTheme.secondaryInk)
                .frame(maxWidth: .infinity)
            }
        }
    }

    private struct WidgetStatus {
        let icon: String
        let tint: Color
        let title: String
        let detail: String
        let guideTitle: String
    }

    private var widgetStatus: WidgetStatus {
        guard let installed, installed.total > 0 else {
            return WidgetStatus(
                icon: "plus.square.dashed",
                tint: NitVaakTheme.gold,
                title: "No NitVaak widgets yet",
                detail: "Add one to your Home Screen or Lock Screen. It takes about 20 seconds.",
                guideTitle: "Show me how"
            )
        }
        if installed.customized == 0 {
            return WidgetStatus(
                icon: "checkmark.seal.fill",
                tint: NitVaakTheme.moss,
                title: installed.total == 1
                    ? "Your widget follows your Studio design"
                    : "All \(installed.total) widgets follow your Studio design",
                detail: "Changes here reach them within seconds.",
                guideTitle: "Widget guide"
            )
        }
        return WidgetStatus(
            icon: "exclamationmark.circle.fill",
            tint: NitVaakTheme.clay,
            title: "\(installed.customized) of \(installed.total) widgets use their own design",
            detail: "To sync one, touch and hold it, tap Edit Widget, then set Design to My Studio Design.",
            guideTitle: "Widget guide"
        )
    }

    // MARK: Shared pieces

    private var lockBadge: some View {
        Image(systemName: "lock.fill")
            .font(.system(size: 9, weight: .bold))
            .foregroundStyle(.white)
            .frame(width: 20, height: 20)
            .background(NitVaakTheme.gold, in: Circle())
            .overlay(Circle().stroke(.white.opacity(0.7), lineWidth: 1))
            .accessibilityHidden(true)
    }

    @ViewBuilder
    private var confirmationToast: some View {
        if let confirmation {
            Label(confirmation, systemImage: "checkmark.circle.fill")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white)
                .padding(.horizontal, 18)
                .padding(.vertical, 12)
                .background(NitVaakTheme.moss.opacity(0.95), in: Capsule())
                .shadow(color: .black.opacity(0.2), radius: 12, y: 6)
                .padding(.bottom, 16)
                .transition(.move(edge: .bottom).combined(with: .opacity))
                .accessibilityAddTraits(.updatesFrequently)
        }
    }

    private func sectionHeading(_ title: String, detail: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text(title)
                .font(.title3.weight(.semibold))
                .foregroundStyle(NitVaakTheme.ink)
            Spacer(minLength: 8)
            Text(detail)
                .font(.caption)
                .foregroundStyle(NitVaakTheme.secondaryInk)
                .lineLimit(1)
        }
    }

    private func designName(_ design: WidgetDesign) -> String {
        WidgetDesignPreset.matching(design)?.title ?? "Custom design"
    }

    private func designBinding<Value>(_ keyPath: WritableKeyPath<WidgetDesign, Value>) -> Binding<Value> {
        Binding(
            get: { workingDesign[keyPath: keyPath] },
            set: { choose(workingDesign.with(keyPath, $0)) }
        )
    }

    // MARK: Actions

    /// Applies a design to the widgets, or previews it when it needs Premium.
    private func choose(_ design: WidgetDesign) {
        withAnimation(.snappy) {
            if design.requiresPremium && !store.isPremium {
                trialDesign = design
            } else {
                apply(design)
            }
        }
    }

    private func apply(_ design: WidgetDesign) {
        trialDesign = nil
        guard design != preferences.design else { return }
        preferences.design = design
        applyCount += 1
        let following = installed?.followingStudio ?? 0
        showConfirmation(following > 0
            ? "Updating \(following) widget\(following == 1 ? "" : "s")"
            : "Saved — add a widget to see it")
    }

    private func showConfirmation(_ message: String) {
        withAnimation(.snappy) { confirmation = message }
        let token = applyCount
        Task {
            try? await Task.sleep(for: .seconds(1.8))
            guard applyCount == token else { return }
            withAnimation(.snappy) { confirmation = nil }
        }
    }

    private func loadSamples() async {
        let language = preferences.displayLanguage
        let frequency = preferences.frequency
        let loaded = await Task.detached(priority: .userInitiated) {
            WidgetPreviewSamples.load(date: .now, frequency: frequency, language: language)
        }.value
        // A newer load (language or rotation changed) supersedes this one.
        guard !Task.isCancelled else { return }
        samples = loaded
    }
}

private extension WidgetDesign {
    func with<Value>(_ keyPath: WritableKeyPath<WidgetDesign, Value>, _ value: Value) -> WidgetDesign {
        var copy = self
        copy[keyPath: keyPath] = value
        return copy
    }
}

/// Lock Screen mock-up: iOS draws Lock Screen widgets in its own colors, so
/// only the typeface and alignment of the design show here.
private struct LockScreenPreview: View {
    let design: WidgetDesign
    let content: WidgetPreviewContent

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(red: 0.10, green: 0.12, blue: 0.25), Color(red: 0.30, green: 0.21, blue: 0.36)],
                startPoint: .top,
                endPoint: .bottom
            )
            VStack(spacing: 4) {
                Text(Date.now, format: .dateTime.weekday(.wide).month(.wide).day())
                    .font(.subheadline.weight(.semibold))
                Text("9:41")
                    .font(.system(size: 64, weight: .semibold, design: .rounded))
                Text(content.gurmukhi)
                    .font(design.fontOption.font(.headline, weight: .medium))
                    .multilineTextAlignment(design.alignment.text)
                    .lineLimit(2)
                    .minimumScaleFactor(0.7)
                    .frame(width: 170, height: 64, alignment: design.alignment.frame)
                    .padding(.top, 6)
                Text("iOS tints Lock Screen widgets to match your wallpaper.")
                    .font(.caption2)
                    .opacity(0.7)
                    .padding(.top, 8)
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 20)
        }
    }
}
