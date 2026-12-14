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
    case capybara, bunny, dachshund  // Android premium only

    /// Pals that exist only on Android, with premium (Google Play). Mac and Windows don't show them.
    var androidOnly: Bool { self == .capybara || self == .bunny || self == .dachshund }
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
        case .bunny: "POMPÓN"
        case .dachshund: "MOCHI"
        }
    }

    var species: String { tr("species." + rawValue) }

    var unlock: Unlock {
        switch self {
        case .opossum: .free
        case .raccoon: .pomodoros(10)
        case .fox: .goalDays(3)
        case .mouse: .streak(5)
        // Premium pals have harder goals.
        case .capybara: .pomodoros(50)
        case .bunny: .goalDays(10)
        case .dachshund: .streak(10)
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
        case .dachshund: return Sprites.dachshundSide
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
        case .bunny: return nil  // the cotton tail is drawn into the body
        case .dachshund: return nil  // so is the dog's
        }
    }

    /// Where the legs start (columns of the side sprite).
    var legsX: [Int] {
        switch self {
        case .capybara: [7, 11, 16, 20]
        case .bunny: [11, 15, 19, 22]
        case .dachshund: [11, 15, 22, 26]
        default: [11, 15, 20, 24]
        }
    }

    // Drawn from the maker's own designs, CAPI and POMPÓN don't follow the first four pals' template exactly:
    /// Rows of the side sprite above the template's top row (POMPÓN's tall ears).
    var headroom: Int { self == .bunny ? 2 : 0 }
    /// Where the eyes go (left column of each 2 x 2 eye) and their top row, in template coordinates.
    var eyesX: [Int] { self == .capybara ? [7] : [6, 10] }
    var eyeY: Int { self == .capybara ? 5 : 6 }
    /// Leg rows hidden under the body: short, stubby legs.
    var legTrim: Int { androidOnly ? 1 : 0 }
    /// The pink cheeks and the twitching nose (CAPI's snout and POMPÓN's nose are drawn in).
    var hasCheeks: Bool { self != .capybara }
    var sniffs: Bool { !androidOnly }

    var hasTongue: Bool { true }
}
