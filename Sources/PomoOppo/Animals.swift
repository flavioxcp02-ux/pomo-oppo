import Foundation

/// Totals across every day ever recorded.
struct LifetimeStats {
    var pomodoros = 0
    var focusSeconds: Double = 0
    var goalDays = 0
    var bestStreak = 0
}

enum Unlock {
    case free, pomodoros(Int), goalDays(Int), streak(Int)

    var text: String {
        switch self {
        case .free: tr("unlock.free")
        case .pomodoros(let n): tr("unlock.pomodoros", ["n": n])
        case .goalDays(let n): tr("unlock.goalDays", ["n": n])
        case .streak(let n): tr("unlock.streak", ["n": n])
        }
    }

    func progress(_ s: LifetimeStats) -> (done: Int, needed: Int) {
        switch self {
        case .free: (1, 1)
        case .pomodoros(let n): (min(s.pomodoros, n), n)
        case .goalDays(let n): (min(s.goalDays, n), n)
        case .streak(let n): (min(s.bestStreak, n), n)
        }
    }

    func isMet(_ s: LifetimeStats) -> Bool {
        let p = progress(s)
        return p.done >= p.needed
    }
}

/// Study buddies. Oppo is there from the start; the others are earned.
enum Animal: String, CaseIterable, Identifiable {
    case opossum, raccoon, fox, mouse
    case capybara, bunny  // Android premium only

    /// Pals that exist only on Android, with premium (Google Play). Mac and Windows don't show them.
    var androidOnly: Bool { self == .capybara || self == .bunny }
    /// The pals the Mac app (and the website) show.
    static var desktop: [Animal] { allCases.filter { !$0.androidOnly } }

    var id: String { rawValue }

    var name: String {
        switch self {
        case .opossum: "OPPO"
        case .raccoon: "ROCCO"
        case .fox: "FENN"
        case .mouse: "NIBBLES"
        case .capybara: "CAPI"
        case .bunny: "MOCHI"
        }
    }

    var species: String { tr("species." + rawValue) }

    var unlock: Unlock {
        switch self {
        case .opossum: .free
        case .raccoon: .pomodoros(10)
        case .fox: .goalDays(3)
        case .mouse: .streak(5)
        case .capybara: .pomodoros(25)
        case .bunny: .goalDays(7)
        }
    }

    /// Side view facing left, without legs or tail.
    var side: PixelBuffer {
        switch self {
        case .opossum: return Sprites.opossumSide
        case .raccoon: return Sprites.raccoonSide
        case .fox: return Sprites.foxSide
        case .mouse: return Sprites.mouseSide
        case .capybara: return Sprites.capybaraSide
        case .bunny: return Sprites.bunnySide
        }
    }

    /// Eyes are dark, except the glints on the raccoon's sunglasses.
    var eyeTone: Tone { self == .raccoon ? .paper : .ink }

    var tail: PixelBuffer? {
        switch self {
        case .opossum: return Sprites.opossumTail
        case .fox: return Sprites.bushyTail
        case .raccoon:  // rings
            var t = Sprites.bushyTail
            for y in 0..<t.height {
                for x in 0..<t.width where t[x, y] != nil && t[x, y] != .ink && (x - y + 40) % 3 == 0 { t[x, y] = .ink }
            }
            return t
        case .mouse: return Sprites.thinTail
        case .capybara: return nil  // capybaras have next to no tail
        case .bunny: return Sprites.puffTail
        }
    }

    /// Where the legs start (columns of the side sprite).
    var legsX: [Int] { self == .capybara ? [11, 15, 22, 26] : [11, 15, 20, 24] }  // CAPI is longer

    var hasTongue: Bool { true }
}
