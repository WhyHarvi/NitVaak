import Foundation

enum SharedConstants {
    static let appGroupIdentifier = "group.com.harvi.NitVaak.shared"
    static let gurbaniDatabaseResourceName = "gurbani"
    static let hukamnamaResourceName = "hukamnama-records"
    static let translatedVerseResourceName = "gurbani-verse-translations"
    static let shortGurbaniResourceName = "short_gurbani"
    static let widgetCacheFilename = "widget-timeline.json"
    static let hukamnamaWidgetCacheFilename = "hukamnama-widget.json"
    static let translatedVerseWidgetCacheFilename = "translated-verse-widget.json"
    static let shortGurbaniWidgetCacheFilename = "short-gurbani-widget.json"
    static let widgetKind = "NitVaakWidget"
    static let hukamnamaWidgetKind = "NitVaakHukamnamaWidget"
    static let compactHukamnamaWidgetKind = "NitVaakCompactHukamnamaWidget"
    static let translatedVerseWidgetKind = "NitVaakVerseWidget"
    static let hukamnamaBaseURLInfoKey = "NitVaakHukamnamaBaseURL"
    /// Opens the app on the daily Hukamnama; used by its widgets and reminder.
    static let hukamnamaLink = URL(string: "nitvaak://hukamnama")!
    static let datasetVersion = "4.8.7"
}
