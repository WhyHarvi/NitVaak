import SwiftUI

/// Previews the exact picture that will be shared, with a choice of length and design.
struct HukamnamaShareView: View {
    let hukamnama: ResolvedHukamnama

    @EnvironmentObject private var preferences: PreferencesService
    @EnvironmentObject private var store: StoreService
    @Environment(\.dismiss) private var dismiss
    @State private var length: HukamnamaShareLength = .opening
    @State private var design: WidgetDesign?
    @State private var picture: UIImage?
    @State private var fileURL: URL?

    private var myDesign: WidgetDesign { preferences.design.available(isPremium: store.isPremium) }
    private var chosen: WidgetDesign { design ?? myDesign }

    private struct Choice: Hashable {
        let design: WidgetDesign
        let length: HukamnamaShareLength
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                Picker("Length", selection: $length) {
                    ForEach(HukamnamaShareLength.allCases) { Text($0.title).tag($0) }
                }
                .pickerStyle(.segmented)

                designs

                if let picture {
                    Image(uiImage: picture)
                        .resizable()
                        .scaledToFit()
                        .shadow(color: .black.opacity(0.16), radius: 14, y: 6)
                        .padding(.horizontal, 16)
                        .accessibilityLabel("The picture you’ll share")
                }
            }
            .padding(20)
        }
        .background(NitVaakTheme.canvas.ignoresSafeArea())
        .navigationTitle("Share Hukamnama")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Close") { dismiss() }
            }
        }
        .safeAreaInset(edge: .bottom) { shareButton }
        .task(id: Choice(design: chosen, length: length)) {
            let file = HukamnamaShareCard(hukamnama: hukamnama, design: chosen, length: length).imageFile()
            picture = file?.image
            fileURL = file?.url
        }
    }

    private var designs: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                if WidgetDesignPreset.matching(myDesign) == nil {
                    swatch(myDesign, title: "My design")
                }
                ForEach(WidgetDesignPreset.allCases.filter { !$0.isPremium || store.isPremium }) { preset in
                    swatch(preset.design, title: preset.title)
                }
            }
            .padding(.vertical, 4)
        }
        .contentMargins(.horizontal, 20, for: .scrollContent)
        .padding(.horizontal, -20)
    }

    private func swatch(_ option: WidgetDesign, title: String) -> some View {
        let isSelected = option == chosen
        return Button {
            design = option
        } label: {
            VStack(spacing: 6) {
                WidgetDesignSwatch(design: option, side: 52)
                    .padding(3)
                    .overlay {
                        RoundedRectangle(cornerRadius: 17, style: .continuous)
                            .strokeBorder(NitVaakTheme.moss, lineWidth: 2)
                            .opacity(isSelected ? 1 : 0)
                    }
                Text(title)
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(isSelected ? NitVaakTheme.ink : NitVaakTheme.secondaryInk)
                    .lineLimit(1)
            }
            .frame(minWidth: 62)
        }
        .buttonStyle(.plain)
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .accessibilityLabel("\(title) design")
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }

    @ViewBuilder
    private var shareButton: some View {
        if let fileURL, let picture {
            ShareLink(item: fileURL, preview: SharePreview("Hukamnama Sahib", image: Image(uiImage: picture))) {
                Label("Share picture", systemImage: "square.and.arrow.up")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(NitVaakTheme.moss, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .foregroundStyle(.white)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
            .background(.bar)
        }
    }
}

/// A round icon button for the row under a Hukamnama card.
struct HukamnamaActionButton: View {
    let title: String
    let systemImage: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(NitVaakTheme.moss)
                .frame(width: 44, height: 44)
                .background(NitVaakTheme.cardSurface, in: Circle())
                .overlay(Circle().stroke(NitVaakTheme.hairline, lineWidth: 0.75))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
    }
}
