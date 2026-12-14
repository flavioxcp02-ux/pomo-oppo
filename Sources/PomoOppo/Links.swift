import AppKit

/// The author's contact details and the donation page. Shown, very small, at the bottom of SETUP.
enum Links {
    static let authorName = "Flavio Castillo"
    static let authorEmail = "pomooppooficial@gmail.com"

    /// The donation page (Cafecito). Leave empty to hide the SUPPORT button.
    static let support = "https://cafecito.app/flaviocastillo"

    static var supportURL: URL? { support.isEmpty ? nil : URL(string: support) }
    static var emailURL: URL? { URL(string: "mailto:\(authorEmail)?subject=Pomo%20Oppo") }

    /// The website, tagged so the visit counter can tell visits that came from a share.
    static let shareURL = URL(string: "https://flavioxcp02-ux.github.io/pomo-oppo/?ref=app-share")!

    /// SHARE: copies the website's link.
    static func copyShareLink() {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(shareURL.absoluteString, forType: .string)
    }

    static var appVersion: String? { Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String }

    static func open(_ url: URL?) {
        guard let url else { return }
        NSWorkspace.shared.open(url)
    }
}
