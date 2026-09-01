import SwiftUI
import UIKit

enum NitVaakTheme {
    static let sage = Color(red: 0.55, green: 0.62, blue: 0.51)
    static let moss = Color(red: 0.31, green: 0.38, blue: 0.24)
    static let clay = Color(red: 0.69, green: 0.55, blue: 0.43)
    static let sand = Color(red: 0.91, green: 0.86, blue: 0.78)
    static let gold = Color(red: 0.72, green: 0.58, blue: 0.28)

    /// Backdrop for the scrollable canvas: a faint sage wash in light mode so it doesn't
    /// read as stark white, pure system background in dark mode so card depth still shows.
    static let canvas = Color(light: sage.opacity(0.06), dark: Color(.systemBackground))

    /// Card surface using the system's elevated grouped-content color, so it reads
    /// correctly in both appearances without a hand-maintained dark palette.
    static let cardSurface = Color(.secondarySystemGroupedBackground)
}

extension Color {
    init(light: Color, dark: Color) {
        self = Color(UIColor { traits in
            traits.userInterfaceStyle == .dark ? UIColor(dark) : UIColor(light)
        })
    }
}

