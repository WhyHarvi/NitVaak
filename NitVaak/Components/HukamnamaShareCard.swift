import SwiftUI
import UIKit

/// How much of a Hukamnama to put in a shared image.
enum HukamnamaShareLength: String, CaseIterable, Identifiable {
    case opening
    case full

    var id: String { rawValue }
    var title: String { self == .opening ? "Opening lines" : "Full Hukamnama" }
}

/// The picture people share: a Hukamnama in a chosen design. Its width is fixed and its
/// height follows the text, so every line is always shown whole.
struct HukamnamaShareCard: View {
    static let width: CGFloat = 360
    static let minimumHeight: CGFloat = 450

    let hukamnama: ResolvedHukamnama
    let design: WidgetDesign
    let length: HukamnamaShareLength

    private var palette: WidgetThemePalette { design.colorTheme.palette }
    private var alignment: WidgetTextAlignment { design.alignment }

    var body: some View {
        VStack(alignment: alignment.horizontal, spacing: 0) {
            VStack(alignment: alignment.horizontal, spacing: 4) {
                Text(CompactHukamnamaFace.title)
                    .font(design.fontOption.font(size: 24, weight: .semibold))
                    .foregroundStyle(palette.symbol)
                // The full text has its own ੴ line where the Shabad does.
                if length == .opening {
                    Text(CompactHukamnamaFace.invocation)
                        .font(design.fontOption.font(size: 16))
                        .foregroundStyle(palette.secondaryText)
                }
            }

            Text(text)
                .font(design.fontOption.font(size: length == .opening ? 22 : 18))
                .foregroundStyle(palette.primaryText)
                .lineSpacing(length == .opening ? 7 : 5)
                .multilineTextAlignment(alignment.text)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.vertical, 26)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: alignment.frame)

            VStack(alignment: alignment.horizontal, spacing: 3) {
                Text(reference).font(.system(size: 13, weight: .semibold))
                Text("Sri Harmandir Sahib, Amritsar · SGPC").font(.system(size: 11))
                Text("NitVaak app").font(.system(size: 11))
            }
            .foregroundStyle(palette.secondaryText)
        }
        .padding(.horizontal, 32)
        .padding(.vertical, 38)
        .frame(width: Self.width)
        .frame(minHeight: Self.minimumHeight)
        .background { WidgetBackground(design: design) }
        // Rounds the frame's border only; the picture itself keeps square, filled corners.
        .containerShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
        .environment(\.colorScheme, .light)
        .environment(\.dynamicTypeSize, .large)
    }

    private var text: String {
        let lines = length == .full ? hukamnama.shabad.lines : RotationService.openingLines(
            from: hukamnama.shabad,
            startingLineID: hukamnama.record.startingLineID,
            endingLineID: hukamnama.record.endingLineID,
            limit: 4
        )
        return lines.map { CompactHukamnamaFace.keepingEndMarks($0.gurmukhi) }.joined(separator: "\n")
    }

    private var reference: String {
        [hukamnama.record.ang.map { "Ang \($0)" }, CompactHukamnamaFace.format(hukamnama.record.date)]
            .compactMap { $0 }
            .joined(separator: " · ")
    }

    /// Renders at 3x, or less for a very long Hukamnama so no side passes what phones
    /// and messaging apps can open.
    @MainActor
    func image() -> UIImage? {
        let renderer = ImageRenderer(content: self)
        renderer.isOpaque = true
        var height = Self.minimumHeight
        renderer.render { size, _ in height = size.height }
        renderer.scale = min(3, 8_000 / height)
        return renderer.uiImage
    }

    /// Saves the picture where the share sheet can read it.
    @MainActor
    func imageFile() -> (image: UIImage, url: URL)? {
        guard let image = image(), let data = image.pngData() else { return nil }
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("Hukamnama \(HukamnamaDay.key(for: hukamnama.record.date)).png")
        do {
            try data.write(to: url, options: .atomic)
            return (image, url)
        } catch {
            return nil
        }
    }
}

extension ResolvedHukamnama: Identifiable {
    var id: String { record.id }
}
