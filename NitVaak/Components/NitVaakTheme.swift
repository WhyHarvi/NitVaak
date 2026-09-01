import SwiftUI

enum NitVaakTheme {
    static let sage = Color(red: 0.55, green: 0.62, blue: 0.51)
    static let moss = Color(light: Color(red: 0.25, green: 0.32, blue: 0.19), dark: Color(red: 0.68, green: 0.75, blue: 0.58))
    static let clay = Color(red: 0.69, green: 0.55, blue: 0.43)
    static let sand = Color(red: 0.91, green: 0.86, blue: 0.78)
    static let gold = Color(light: Color(red: 0.64, green: 0.48, blue: 0.20), dark: Color(red: 0.80, green: 0.67, blue: 0.41))
    static let ink = Color(light: Color(red: 0.12, green: 0.13, blue: 0.11), dark: Color(red: 0.94, green: 0.93, blue: 0.89))
    static let secondaryInk = Color(light: Color(red: 0.32, green: 0.33, blue: 0.29), dark: Color(red: 0.73, green: 0.72, blue: 0.67))
    static let hairline = Color(light: Color.black.opacity(0.10), dark: Color.white.opacity(0.12))
    static let shadow = Color(light: Color.black.opacity(0.07), dark: Color.black.opacity(0.30))

    /// Backdrop for the scrollable canvas: a faint sage wash in light mode so it doesn't
    /// read as stark white, pure system background in dark mode so card depth still shows.
    static let canvas = Color(
        light: Color(red: 0.965, green: 0.955, blue: 0.925),
        dark: Color(red: 0.055, green: 0.063, blue: 0.052)
    )

    /// Card surface using the system's elevated grouped-content color, so it reads
    /// correctly in both appearances without a hand-maintained dark palette.
    static let cardSurface = Color(
        light: Color(red: 0.995, green: 0.99, blue: 0.975),
        dark: Color(red: 0.095, green: 0.105, blue: 0.09)
    )

    static let featuredSurface = LinearGradient(
        colors: [
            Color(light: Color(red: 1.0, green: 0.99, blue: 0.955), dark: Color(red: 0.12, green: 0.135, blue: 0.105)),
            Color(light: Color(red: 0.955, green: 0.925, blue: 0.845), dark: Color(red: 0.08, green: 0.095, blue: 0.075))
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
}
