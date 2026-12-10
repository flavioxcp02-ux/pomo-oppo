import AVFoundation

/// Retro sound effects, synthesized as 8-bit square waves (no audio files).
enum Sfx: CaseIterable {
    case click, start, pause, complete, cycle, breakOver, goal, drama, reveal, unlock
}

/// A note in a "chime": starts at `at` seconds and rings for `ring` seconds, overlapping the next ones.
private struct Ring {
    var freq: Double
    var at: Double
    var ring: Double
    var level: Double = 1
}

final class Chiptune {
    static let shared = Chiptune()
    /// Silences everything (used by the self-test).
    static var muted = false

    private let sampleRate = 22_050
    private var cache: [Sfx: Data] = [:]
    private var playing: [AVAudioPlayer] = []

    /// (frequency in Hz, 0 = rest; duration in seconds)
    private func notes(_ sfx: Sfx) -> [(Double, Double)] {
        switch sfx {
        case .click: [(1760, 0.02)]
        case .start: [(523, 0.05), (659, 0.05), (784, 0.05), (1047, 0.1)]
        case .pause: [(784, 0.06), (523, 0.09)]
        case .complete, .cycle, .breakOver: []  // rendered as chimes, see `render(_:)`
        case .goal: [(523, 0.09), (659, 0.09), (784, 0.09), (1047, 0.16), (0, 0.05), (784, 0.08), (1047, 0.35)]
        case .drama: [(392, 0.28), (370, 0.28), (349, 0.28), (330, 0.7)]
        case .reveal: [(784, 0.06), (988, 0.06), (1175, 0.06), (1568, 0.2)]
        case .unlock: [(523, 0.05), (659, 0.05), (784, 0.05), (1047, 0.05), (1319, 0.05), (1568, 0.05), (2093, 0.25)]
        }
    }

    /// `loud` is for the end-of-session alerts, so they're heard over whatever you're doing.
    func play(_ sfx: Sfx, loud: Bool = false) {
        guard !Self.muted, TimerEngine.shared.soundsOn else { return }
        let data = cache[sfx] ?? render(sfx)
        cache[sfx] = data
        playing.removeAll { !$0.isPlaying }
        guard let player = try? AVAudioPlayer(data: data) else { return }
        player.volume = loud ? 1.0 : (sfx == .click ? 0.15 : 0.35)
        player.play()
        playing.append(player)
    }

    func render(_ sfx: Sfx) -> Data {
        switch sfx {
        case .complete:
            // A pomodoro is done: a quick sparkly arpeggio that lands on a bell-like note.
            return chime([
                Ring(freq: 1047, at: 0.00, ring: 0.18, level: 0.7),   // C6
                Ring(freq: 1319, at: 0.07, ring: 0.18, level: 0.75),  // E6
                Ring(freq: 1568, at: 0.14, ring: 0.22, level: 0.8),   // G6
                Ring(freq: 2093, at: 0.21, ring: 0.95),               // C7, left ringing
            ])
        case .breakOver:
            // Break's over: a bright "let's go" call.
            return chime([
                Ring(freq: 784, at: 0.00, ring: 0.14, level: 0.7),
                Ring(freq: 1047, at: 0.08, ring: 0.14, level: 0.75),
                Ring(freq: 784, at: 0.16, ring: 0.14, level: 0.7),
                Ring(freq: 1047, at: 0.24, ring: 0.14, level: 0.75),
                Ring(freq: 1568, at: 0.32, ring: 0.8),
            ])
        case .cycle:
            // The whole cycle is done (time for the long break): a little victory jingle.
            return chime([
                Ring(freq: 523, at: 0.00, ring: 0.16, level: 0.7),
                Ring(freq: 659, at: 0.08, ring: 0.16, level: 0.7),
                Ring(freq: 784, at: 0.16, ring: 0.16, level: 0.75),
                Ring(freq: 1047, at: 0.24, ring: 0.3, level: 0.8),
                Ring(freq: 784, at: 0.40, ring: 0.14, level: 0.6),
                Ring(freq: 1047, at: 0.48, ring: 1.3),
                Ring(freq: 1319, at: 0.48, ring: 1.3, level: 0.6),
                Ring(freq: 1568, at: 0.48, ring: 1.3, level: 0.5),
                Ring(freq: 2093, at: 0.60, ring: 1.0, level: 0.45),
            ])
        default:
            return wav(notes(sfx))
        }
    }

    /// Bell-like square-wave notes that ring out and overlap, with a soft echo.
    private func chime(_ rings: [Ring]) -> Data {
        let sr = Double(sampleRate)
        let total = (rings.map { $0.at + $0.ring }.max() ?? 0) + 0.3
        var buf = [Double](repeating: 0, count: Int(total * sr))
        for r in rings {
            let start = Int(r.at * sr), n = Int(r.ring * sr)
            for i in 0..<n where start + i < buf.count {
                let t = Double(i) / sr
                let phase = (t * r.freq).truncatingRemainder(dividingBy: 1)
                let pulse = phase < 0.25 ? 1.0 : -1.0                       // 25% duty: bright but soft
                let octave = (t * r.freq * 2).truncatingRemainder(dividingBy: 1) < 0.5 ? 0.25 : -0.25
                let attack = min(1, t / 0.004)                               // no click at the start
                let decay = exp(-t * 5.5 / r.ring)                           // rings out like a bell
                let tail = min(1, Double(n - i) / 200)
                buf[start + i] += (pulse + octave) * attack * decay * tail * r.level
            }
        }
        let delay = Int(0.11 * sr)                                           // a quick, quiet echo
        for i in stride(from: buf.count - 1, through: delay, by: -1) { buf[i] += 0.3 * buf[i - delay] }
        let peak = buf.map(abs).max() ?? 1
        let samples = buf.map { UInt8(clamping: Int(128 + 96 * $0 / max(peak, 1e-9))) }
        return wavFile(samples)
    }

    /// Renders notes into an 8-bit mono WAV file in memory.
    private func wav(_ notes: [(Double, Double)]) -> Data {
        var samples: [UInt8] = []
        for (freq, dur) in notes {
            let n = Int(dur * Double(sampleRate))
            for i in 0..<n {
                guard freq > 0 else { samples.append(128); continue }
                let t = Double(i) / Double(sampleRate)
                let phase = (t * freq).truncatingRemainder(dividingBy: 1)
                let high = phase < 0.5
                let env = 1 - 0.5 * Double(i) / Double(n)  // gentle decay
                let release = min(1, Double(n - i) / 60)  // avoid clicks
                let amp = 48 * env * release
                samples.append(UInt8(128 + (high ? amp : -amp)))
            }
        }
        return wavFile(samples)
    }

    private func wavFile(_ samples: [UInt8]) -> Data {
        var d = Data()
        func u32(_ v: Int) { withUnsafeBytes(of: UInt32(v).littleEndian) { d.append(contentsOf: $0) } }
        func u16(_ v: Int) { withUnsafeBytes(of: UInt16(v).littleEndian) { d.append(contentsOf: $0) } }
        d.append(contentsOf: Array("RIFF".utf8)); u32(36 + samples.count)
        d.append(contentsOf: Array("WAVEfmt ".utf8)); u32(16); u16(1); u16(1)
        u32(sampleRate); u32(sampleRate); u16(1); u16(8)
        d.append(contentsOf: Array("data".utf8)); u32(samples.count)
        d.append(contentsOf: samples)
        return d
    }
}
