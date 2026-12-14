#if DEBUG
import AppKit

/// "Datos curiosos" (`--promo <file> datos`), about 19.5 s, PLUM palette, with the ElevenLabs voice-over
/// promo/2-voz/Anuncio3DatosCuriosos.mp3 (script 10 in Pubicidad/GUIONES-ELEVENLABS.md).
/// Three true opossum facts over real photos (free licenses, credits in promo/4-kit-de-marca/fotos-zarigueyas/CREDITOS.md),
/// then Oppo plays dead too, then the closing card.
/// The facts are real: 50 teeth, rabies is very rare in opossums (low body temperature), and playing dead
/// is an involuntary reflex that can last from minutes to hours.
/// Cuts follow the pauses in the recording: hook 0.1-2.4, "uno" 3.0-5.2, "dos" 5.6-8.0, "tres" 8.6-12.8,
/// "Oppo también lo hace" 13.2-15.9, "Pomo Oppo. Gratis." 16.3-17.9.
extension Promo {
    static let photosDir = URL(fileURLWithPath: FileManager.default.currentDirectoryPath).appendingPathComponent("promo/4-kit-de-marca/fotos-zarigueyas")

    static func photo(_ name: String) -> NSImage {
        guard let img = NSImage(contentsOf: photosDir.appendingPathComponent(name)) else {
            print("  warning: missing photo \(name)")
            return NSImage(size: NSSize(width: 10, height: 10))
        }
        return img
    }

    static let datosShots: [Shot] = [
        blank(0, 2.9),
        blank(2.9, 5.5),
        blank(5.5, 8.5),
        blank(8.5, 13.1),
        plumDrama(13.1, 16.2),
        plumEndShot(16.2, 19.5),
    ]

    static func datosPictures(_ t: Double) -> [Picture] {
        switch t {
        case ..<2.9: return [pic(photo("1-bebes-en-manta.jpg"), 0, y: 520, width: 860, crisp: false)]
        case ..<5.5: return [pic(photo("2-bebe-boca-abierta.jpg"), 2.9, y: 500, width: 720, crisp: false)]
        case ..<8.5: return [pic(photo("4-mama-con-bebes.jpg"), 5.5, y: 600, width: 960, crisp: false)]
        case ..<13.1: return [pic(photo("3-haciendose-la-muerta.jpg"), 8.5, y: 600, width: 960, crisp: false)]
        default: return []
        }
    }

    static func datosLabels(_ t: Double) -> [L] {
        switch t {
        case ..<2.9: return [head("3 datos sobre las zarigüeyas que no sabías", 0, y: 170, size: 96)]
        case ..<5.5: return [head("1. Tienen 50 dientes", 2.9, y: 200, size: 100),
                             L(text: "50", y: 1460, size: 230, start: 3.6)]
        case ..<8.5: return [head("2. Casi nunca contagian la rabia", 5.5, y: 180, size: 96), sub("su temperatura corporal es muy baja", 6.3)]
        case ..<13.1: return [head("3. Se hacen las muertas", 8.5, y: 200, size: 100), sub("a veces durante horas", 11.5)]
        case ..<16.2: return [head("Oppo también lo hace…", 13.1, y: 220, size: 100), sub("si no cumplís tu meta de estudio", 14.2)]
        default: return plumEnd(t, from: 16.2, ask: "¿Sabías alguno?", answer: "Comentá 1, 2 o 3")
        }
    }

    static let datosCues: [(Double, Sfx)] = [(2.9, .click), (5.5, .click), (8.5, .click), (13.1, .click), (13.6, .drama), (16.2, .goal)]

    static func selectDatos(_ name: String) -> Bool {
        guard name == "datos" else { return false }
        shots = datosShots; cues = datosCues; duration = 19.5; labels = datosLabels; pictures = datosPictures
        baseTheme = plum; musicFrom = 0; hype = true
        let file = ProcessInfo.processInfo.environment["POMO_VOICE"].map { URL(fileURLWithPath: $0) }
            ?? URL(fileURLWithPath: FileManager.default.currentDirectoryPath).appendingPathComponent("promo/2-voz/Anuncio3DatosCuriosos.mp3")
        voiceOver = (file, 0)
        return true
    }
}
#endif
