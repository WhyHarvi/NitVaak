import SwiftUI

struct VerseDetailView: View {
    let verse: GurbaniVerse
    var title: String = "Verse"
    @EnvironmentObject private var preferences: PreferencesService

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                Text(verse.gurmukhi)
                    .font(preferences.fontOption.font(.title, weight: .medium))
                    .lineSpacing(9)

                if let punjabi = verse.punjabiMeaning {
                    meaningSection(title: "Punjabi meaning", text: punjabi)
                }
                if let english = verse.englishMeaning {
                    meaningSection(title: "English meaning", text: english)
                }
                if let source = verse.source {
                    LabeledContent("Source", value: source)
                }
                if let ang = verse.ang {
                    LabeledContent("Ang", value: String(ang))
                }
            }
            .padding(24)
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func meaningSection(title: String, text: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.headline)
            Text(text).foregroundStyle(.secondary)
        }
    }
}

