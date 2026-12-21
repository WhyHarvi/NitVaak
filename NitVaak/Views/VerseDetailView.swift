import SwiftUI

struct VerseDetailView: View {
    let verse: GurbaniVerse
    var title: String = "Verse"
    /// Set when the verse is a Hukamnama, which can be shared as a picture.
    var hukamnama: ResolvedHukamnama? = nil
    @State private var isSharing = false
    @EnvironmentObject private var preferences: PreferencesService

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                Text(verse.gurmukhi)
                    .font(preferences.fontOption.font(.title, weight: .medium))
                    .lineSpacing(9)

                if let meaning = verse.meaning(for: preferences.displayLanguage) {
                    meaningSection(title: meaningTitle, text: meaning)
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
        .toolbar {
            if hukamnama != nil {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Share Hukamnama", systemImage: "square.and.arrow.up") { isSharing = true }
                }
            }
        }
        .sheet(isPresented: $isSharing) {
            if let hukamnama {
                NavigationStack { HukamnamaShareView(hukamnama: hukamnama) }
            }
        }
    }

    private func meaningSection(title: String, text: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.headline)
            Text(text)
                .font(.body)
                .foregroundStyle(.secondary)
                .lineSpacing(5)
        }
    }

    private var meaningTitle: String {
        switch preferences.displayLanguage {
        case .gurmukhiOnly: ""
        case .gurmukhiPunjabi: "Punjabi explanation"
        case .gurmukhiEnglish: "English translation"
        }
    }
}
