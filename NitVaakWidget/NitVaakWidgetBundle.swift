import SwiftUI
import WidgetKit

@main
struct NitVaakWidgetBundle: WidgetBundle {
    var body: some Widget {
        NitVaakWidget()
        HukamnamaWidget()
        CompactHukamnamaWidget()
        TranslatedVerseWidget()
    }
}
