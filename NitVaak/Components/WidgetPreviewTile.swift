import SwiftUI

/// Widget sizes Widget Studio can preview.
enum WidgetPreviewFamily: String, CaseIterable, Identifiable {
    case small
    case medium
    case large
    case lockScreen

    var id: String { rawValue }

    var title: String {
        switch self {
        case .small: "Small"
        case .medium: "Medium"
        case .large: "Large"
        case .lockScreen: "Lock"
        }
    }

    var faceSize: WidgetFaceSize? {
        switch self {
        case .small: .small
        case .medium: .medium
        case .large: .large
        case .lockScreen: nil
        }
    }

    fileprivate var gurbaniSize: GurbaniWidgetSize {
        switch self {
        case .small: .small
        case .medium: .medium
        case .large: .large
        case .lockScreen: .lockScreen
        }
    }
}

extension WidgetFaceSize {
    /// Widget size in points on a 6.1-inch iPhone, used for in-app previews.
    var previewSize: CGSize {
        switch self {
        case .small: CGSize(width: 158, height: 158)
        case .medium: CGSize(width: 338, height: 158)
        case .large: CGSize(width: 338, height: 354)
        }
    }
}

/// Text shown inside a widget preview.
struct WidgetPreviewContent: Equatable, Sendable {
    let gurmukhi: String
    var meaning: String? = nil
    var reference: String? = nil

    static let placeholder = WidgetPreviewContent(gurmukhi: "ਨਿਤ ਵਾਕ")
}

/// One preview text per family: the same verified Short Gurbani each widget
/// size would show right now, so previews reflect real content.
struct WidgetPreviewSamples: Equatable, Sendable {
    private var byFamily: [WidgetPreviewFamily: WidgetPreviewContent] = [:]

    static let placeholder = WidgetPreviewSamples()

    subscript(family: WidgetPreviewFamily) -> WidgetPreviewContent {
        byFamily[family] ?? .placeholder
    }

    /// Decodes the bundled dataset once — call it off the main thread.
    static func load(date: Date, frequency: RotationFrequency, language: DisplayLanguage) -> WidgetPreviewSamples {
        let selector = WidgetContentSelector(store: GurbaniWidgetStore(repository: ShortGurbaniRepository()))
        var samples = WidgetPreviewSamples()
        for family in WidgetPreviewFamily.allCases {
            guard let entry = selector.content(for: family.gurbaniSize, date: date, frequency: frequency) else { continue }
            let meaning: String? = switch language {
            case .gurmukhiOnly: nil
            case .gurmukhiPunjabi: entry.punjabiTranslation
            case .gurmukhiEnglish: entry.translation
            }
            samples.byFamily[family] = WidgetPreviewContent(
                gurmukhi: entry.gurmukhiText,
                meaning: meaning,
                reference: entry.ang.map { "Ang \($0)" }
            )
        }
        return samples
    }
}

/// A Home Screen widget drawn in-app with the exact views the widget
/// extension uses, at the widget's real point size.
struct WidgetPreviewTile: View {
    let design: WidgetDesign
    let size: WidgetFaceSize
    let content: WidgetPreviewContent

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 22, style: .continuous)
        WidgetVerseFace(
            design: design,
            size: size,
            gurmukhi: content.gurmukhi,
            meaning: content.meaning,
            reference: content.reference
        )
        .padding(16)
        .frame(width: size.previewSize.width, height: size.previewSize.height)
        .background { WidgetBackground(design: design) }
        .clipShape(shape)
        .containerShape(shape)
    }
}

/// A compact chip of a design's background, frame and ੴ — for list rows.
struct WidgetDesignSwatch: View {
    let design: WidgetDesign
    var side: CGFloat = 44

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: side * 0.26, style: .continuous)
        Text("ੴ")
            .font(.system(size: side * 0.4, design: .serif))
            .foregroundStyle(design.colorTheme.palette.symbol)
            .frame(width: side, height: side)
            .background { WidgetBackground(design: design) }
            .clipShape(shape)
            .containerShape(shape)
            .overlay(shape.strokeBorder(NitVaakTheme.hairline, lineWidth: 0.75))
            .accessibilityHidden(true)
    }
}

extension View {
    /// Scales a fixed-size preview down and shrinks its layout footprint to match.
    func scaledPreview(_ scale: CGFloat, of size: CGSize) -> some View {
        scaleEffect(scale, anchor: .topLeading)
            .frame(width: size.width * scale, height: size.height * scale, alignment: .topLeading)
    }
}

/// The small Compact Hukamnama widget drawn in-app, at its real point size.
struct CompactHukamnamaTile: View {
    let design: WidgetDesign
    let payload: HukamnamaWidgetPayload

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 22, style: .continuous)
        let size = WidgetFaceSize.small.previewSize
        CompactHukamnamaFace(
            design: design,
            size: .small,
            lines: payload.compactLines,
            ang: payload.content.ang,
            date: HukamnamaDay.date(from: payload.dateKey)
        )
        .padding(16)
        .frame(width: size.width, height: size.height)
        .background { WidgetBackground(design: design) }
        .clipShape(shape)
        .containerShape(shape)
    }
}
