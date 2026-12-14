#if DEBUG
import AppKit

/// "Brócoli" (`--promo <file> brocoli`), PLUM palette: the second half of the broccoli ad. The first half is the viral
/// clip of an opossum eating broccoli (joined by hand, see Pubicidad/promo/LEEME.md), which ends with the first line
/// of the voice-over; this part starts at "Tranqui, tiene solución".
/// Voice: promo/2-voz/AnuncioBrocoli.mp3 (script 9 in Pubicidad/GUIONES-ELEVENLABS.md), skipping its first 4 s.
/// After the skip: "Tranqui…" 0.2-1.6, "Con Pomo Oppo…" 2.0-5.5, "y te ayuda…" 5.7-7.3, "Gratis para…" 7.7-9.7.
extension Promo {
    static let brocoliVoiceSkip = 4.0

    static let brocoliShots: [Shot] = [
        plumOpen(0, 1.9),
        Shot(start: 1.9, end: 5.6, flash: 0.06) { _, t, c in plumScene(.focus, t, on: &c) },
        plumWeek(5.6, 7.6),
        plumEndShot(7.6, 11.5),
    ]

    static func brocoliLabels(_ t: Double) -> [L] {
        switch t {
        case ..<1.9: return [head("Tranqui, tiene solución", 0.1, y: 220, size: 100)]
        case ..<5.6: return [head("Pomo Oppo", 1.9, y: 200, size: 120), sub("una zarigüeya que estudia con vos", 2.4),
                             plumClock(max(0, 25 * 60 * (1 - (t - 1.9) / 3.7)))]
        case ..<7.6: return [head("Y te ayuda a llegar a tu meta del día", 5.6, y: 170, size: 92)]
        default:
            var l = plumEnd(t, from: 7.6, ask: "¿Vos estudiás o comés brócoli?", answer: "Te leo en los comentarios")
            l[2] = L(text: "Gratis · Mac · Windows · Android", y: 1470, size: 58, start: 7.9, heavy: false)
            return l
        }
    }

    static let brocoliCues: [(Double, Sfx)] = [(1.9, .start), (5.6, .goal), (7.6, .cycle)]

    static func selectBrocoli(_ name: String) -> Bool {
        guard name == "brocoli" else { return false }
        shots = brocoliShots; cues = brocoliCues; duration = 11.5; labels = brocoliLabels
        baseTheme = plum; musicFrom = 0; hype = true
        let file = ProcessInfo.processInfo.environment["POMO_VOICE"].map { URL(fileURLWithPath: $0) }
            ?? URL(fileURLWithPath: FileManager.default.currentDirectoryPath).appendingPathComponent("promo/2-voz/AnuncioBrocoli.mp3")
        voiceOver = (file, -brocoliVoiceSkip)
        return true
    }
}
#endif
