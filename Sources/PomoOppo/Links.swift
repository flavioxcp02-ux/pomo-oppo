import AppKit

/// The author's contact details and the donation page. Shown, very small, at the bottom of SETUP.
enum Links {
    static let authorName = "Flavio Castillo"
    static let authorEmail = "flavioxcp02@gmail.com"

    /// The donation page (Cafecito). Leave empty to hide the SUPPORT button.
    static let support = "https://cafecito.app/flaviocastillo"

    static var supportURL: URL? { support.isEmpty ? nil : URL(string: support) }
    static var emailURL: URL? { URL(string: "mailto:\(authorEmail)?subject=Pomo%20Oppo") }

    /// The website, tagged so the visit counter can tell visits that came from a share.
    static let shareURL = URL(string: "https://flavioxcp02-ux.github.io/pomo-oppo/?ref=app-share")!

    /// SHARE: the share menu (Messages, Mail, AirDrop...) next to the mouse, and the text and link copied.
    static func share(text: String) {
        let message = "\(text) \(shareURL.absoluteString)"
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(message, forType: .string)
        guard let window = NSApp.keyWindow, let view = window.contentView else { return }
        let p = view.convert(window.mouseLocationOutsideOfEventStream, from: nil)
        NSSharingServicePicker(items: [text, shareURL])
            .show(relativeTo: NSRect(x: p.x, y: p.y, width: 1, height: 1), of: view, preferredEdge: .minY)
    }

    static var appVersion: String? { Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String }

    static func open(_ url: URL?) {
        guard let url else { return }
        NSWorkspace.shared.open(url)
    }
}
