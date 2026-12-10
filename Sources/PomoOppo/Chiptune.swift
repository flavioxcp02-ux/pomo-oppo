import AVFoundation

/// Retro sound effects, synthesized as 8-bit square waves (no audio files).
enum Sfx: CaseIterable {
    case click, start, pause, complete, breakOver, goal, drama, reveal, unlock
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
        case .complete: [(988, 0.07), (1319, 0.28)]
        case .breakOver: [(392, 0.07), (523, 0.07), (659, 0.07), (784, 0.07), (1047, 0.18)]
        case .goal: [(523, 0.09), (659, 0.09), (784, 0.09), (1047, 0.16), (0, 0.05), (784, 0.08), (1047, 0.35)]
        case .drama: [(392, 0.28), (370, 0.28), (349, 0.28), (330, 0.7)]
        case .reveal: [(784, 0.06), (988, 0.06), (1175, 0.06), (1568, 0.2)]
        case .unlock: [(523, 0.05), (659, 0.05), (784, 0.05), (1047, 0.05), (1319, 0.05), (1568, 0.05), (2093, 0.25)]
        }
    }

    func play(_ sfx: Sfx) {
        guard !Self.muted, TimerEngine.shared.soundsOn else { return }
        let data = cache[sfx] ?? wav(notes(sfx))
        cache[sfx] = data
        playing.removeAll { !$0.isPlaying }
        guard let player = try? AVAudioPlayer(data: data) else { return }
        player.volume = sfx == .click ? 0.15 : 0.35
        player.play()
        playing.append(player)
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
