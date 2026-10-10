import SwiftUI

/// Support, legal and attribution details: reachable from Settings so App Review
/// and users can find the privacy policy, terms, contact and content sources.
struct AboutView: View {
    var body: some View {
        Form {
            Section {
                VStack(spacing: 6) {
                    Text("ਨਿਤ ਵਾਕ")
                        .font(.system(size: 30, design: .serif))
                        .foregroundStyle(NitVaakTheme.moss)
                    Text("NitVaak")
                        .font(.system(.title3, design: .serif, weight: .semibold))
                    Text("Version \(Self.versionString)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .accessibilityElement(children: .combine)
            }

            Section("Help") {
                Link(destination: AppLinks.support) {
                    Label("Support & FAQ", systemImage: "questionmark.bubble")
                }
                Link(destination: AppLinks.supportEmailURL) {
                    Label("Contact Us", systemImage: "envelope")
                }
            }

            Section("Legal") {
                Link(destination: AppLinks.privacyPolicy) {
                    Label("Privacy Policy", systemImage: "hand.raised")
                }
                Link(destination: AppLinks.termsOfUse) {
                    Label("Terms of Use", systemImage: "doc.text")
                }
            }

            Section {
                Link(destination: AppLinks.shabadOS) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Shabad OS Database \(SharedConstants.datasetVersion)")
                        Text("Gurbani text and line references")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                Link(destination: AppLinks.sgpc) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("SGPC Daily Hukamnama")
                        Text("Daily Hukamnama, Punjabi explanation and English translation from Sri Harmandir Sahib")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            } header: {
                Text("Sources")
            } footer: {
                Text("NitVaak displays Gurbani exactly as published by its sources and never generates or alters scripture.")
            }

            Section("Typefaces") {
                ForEach(Self.fonts, id: \.licenseResource) { font in
                    NavigationLink {
                        LicenseTextView(title: font.name, resource: font.licenseResource)
                    } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(font.name)
                            Text("SIL Open Font License 1.1")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
        .navigationTitle("About")
        .navigationBarTitleDisplayMode(.inline)
    }

    private static let fonts: [(name: String, licenseResource: String)] = [
        ("Noto Serif Gurmukhi", "NotoSerifGurmukhi-OFL"),
        ("Tiro Gurmukhi", "TiroGurmukhi-OFL"),
        ("Baloo Paaji 2", "BalooPaaji2-OFL"),
        ("Mukta Mahee", "MuktaMahee-OFL")
    ]

    private static var versionString: String {
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? "–"
        let build = info?["CFBundleVersion"] as? String ?? "–"
        return "\(version) (\(build))"
    }
}

/// Full text of a bundled license file.
private struct LicenseTextView: View {
    let title: String
    let resource: String

    var body: some View {
        ScrollView {
            Text(licenseText)
                .font(.footnote.monospaced())
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
    }

    private var licenseText: String {
        guard let url = Bundle.main.url(forResource: resource, withExtension: "txt"),
              let text = try? String(contentsOf: url, encoding: .utf8) else {
            return "This typeface is licensed under the SIL Open Font License, Version 1.1 (https://openfontlicense.org)."
        }
        return text
    }
}
