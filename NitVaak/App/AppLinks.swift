import Foundation

/// Public pages and contact details shown in the paywall and About screen. These
/// URLs must also be entered in App Store Connect (Privacy Policy URL, Support URL,
/// and the Terms of Use line in the app description) — App Review checks both.
enum AppLinks {
    /// Served by GitHub Pages from `docs/privacy/` in the repository.
    static let privacyPolicy = URL(string: "https://whyharvi.github.io/NitVaak/privacy/")!
    /// Served by GitHub Pages from `docs/support/` in the repository.
    static let support = URL(string: "https://whyharvi.github.io/NitVaak/support/")!
    /// Apple's Standard Licensed Application End User License Agreement, which
    /// App Store Connect applies when no custom EULA is provided.
    static let termsOfUse = URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!
    static let supportEmail = "info.harwinder14@gmail.com"
    static let supportEmailURL = URL(string: "mailto:\(supportEmail)?subject=NitVaak%20Support")!
    static let shabadOS = URL(string: "https://www.shabados.com")!
    static let sgpc = URL(string: "https://sgpc.net")!
}
