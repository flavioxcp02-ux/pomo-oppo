import Foundation

/// Hand-drawn sprites. One character = one pixel:
/// K = ink (outlines), M = mid, L = paper (fills), "." = transparent.
enum Sprites {
    // MARK: Logo

    /// Opossum side-view silhouette: long snout, round ear, naked curly tail.
    static let silhouette = PixelBuffer(sprite: [
        "................KKK........",
        "...............KKKKK.......",
        ".......KKKKKK..KKKKK.......",
        ".....KKKKKKKKKK.KKKK.......",
        "....KKKKKKKKKKKKKKKKKK.....",
        "...KKKKKKKKKKKKKKKKKK.KK...",
        "...KKKKKKKKKKKKKKKKKKKKKKKK",
        "...KKKKKKKKKKKKKKKKKKKKKK..",
        "...KKKKKKKKKKKKKKKKKKK.....",
        "..KKKKKKKKKKKKKKKKKK.......",
        ".K..KK...KK...KK..KK.......",
        "K...KK...KK...KK..KK.......",
        "K..........................",
        "K...K......................",
        ".KKK.......................",
    ])

    // MARK: Pals, side view facing left (no legs or tail; those are drawn separately).
    // All share one template. Eyes sit at columns 6-7 and 10-11, rows 6-7. The nose is at the far left.

    static let opossumSide = PixelBuffer(sprite: [
        ".....KKK....KKK",
        "....KMMMK..KMMMKKKKKKKKK",
        "....KMMMK..KMMMKMMMMMMMMMKK",
        ".....KMMKKKKMMKMMMMMMMMMMMMK",
        "......KMMMMMMMMMMMMMMMMMMMMMK",
        "....KKLLLLMMMMMMMMMMMMMMMMMMK",
        "...KLLLLLLLLMMMMMMMMMMMMMMMMK",
        "..KLLLLLLLLLLMMMMMMMMMMMMMMMK",
        "..KLLLLLLLLLLMMMMMMMMMMMMMMMK",
        ".KLLLLLLLLLLLMMMMMMMMMMMMMMMK",
        "KMMLLLLLLLLLMMMMMMMMMMMMMMMK",
        ".KKKLLLLLLLMMMMMMMMMMMMMMMK",
        "....KKKKKKKKMMMMMMMMMMMMMKK",
        "...........KKKKKKKKKKKKKK",
    ])

    /// Same shape as Oppo, with cool sunglasses and pale ear tips.
    static let raccoonSide = PixelBuffer(sprite: [
        ".....KK.....KK",
        "....KLMK...KLMKKKKKKKKK",
        "....KMMMK..KMMMKMMMMMMMMMKK",
        ".....KMMKKKKMMKMMMMMMMMMMMMK",
        "......KMMMMMMMMMMMMMMMMMMMMMK",
        "....KKLLLLMMMMMMMMMMMMMMMMMMK",
        "...KLKKKKKKKKKKKMMMMMMMMMMMMK",
        "..KLLKKKKLKKKKMMMMMMMMMMMMMMK",
        "..KLLLKKLLLKKMMMMMMMMMMMMMMMK",
        ".KLLLLLLLLLLLMMMMMMMMMMMMMMMK",
        "KKKLLLLLLLLLMMMMMMMMMMMMMMMK",
        ".KKKLLLLLLLMMMMMMMMMMMMMMMK",
        "....KKKKKKKKMMMMMMMMMMMMMKK",
        "...........KKKKKKKKKKKKKK",
    ])

    /// Same shape as Oppo: pointy ears, orange face, white muzzle.
    static let foxSide = PixelBuffer(sprite: [
        "....K....K",
        "....KK...KK...KKKKKKKKK",
        "....KMK..KMK..KMMMMMMMMMKK",
        "....KMMKKKMMKKMMMMMMMMMMMMK",
        "......KMMMMMMMMMMMMMMMMMMMMMK",
        "....KKMMMMMMMMMMMMMMMMMMMMMMK",
        "...KMMMMMMMMMMMMMMMMMMMMMMMMK",
        "..KMMMMMMMMMMMMMMMMMMMMMMMMMK",
        "..KLLLLLLLLLMMMMMMMMMMMMMMMMK",
        ".KLLLLLLLLLLLMMMMMMMMMMMMMMMK",
        "KKKLLLLLLLLLMMMMMMMMMMMMMMMK",
        ".KKKLLLLLLLMMMMMMMMMMMMMMMK",
        "....KKKKKKKKMMMMMMMMMMMMMKK",
        "...........KKKKKKKKKKKKKK",
    ])

    /// Same shape as Oppo: a mouse with big round ears.
    static let mouseSide = PixelBuffer(sprite: [
        "....KKKK...KKKK",
        "...KMMMMK.KMMMMKKKKKKKK",
        "...KMLLMK.KMLLMKMMMMMMMMKK",
        "...KMLLMKKKMLLMKMMMMMMMMMMMK",
        "....KMMKMMMKMMKMMMMMMMMMMMMMK",
        "....KKLLLLMMMMMMMMMMMMMMMMMMK",
        "...KLLLLLLLLMMMMMMMMMMMMMMMMK",
        "..KLLLLLLLLLLMMMMMMMMMMMMMMMK",
        "..KLLLLLLLLLLMMMMMMMMMMMMMMMK",
        ".KLLLLLLLLLLLMMMMMMMMMMMMMMMK",
        "KMMLLLLLLLLLMMMMMMMMMMMMMMMK",
        ".KKKLLLLLLLMMMMMMMMMMMMMMMK",
        "....KKKKKKKKMMMMMMMMMMMMMKK",
        "...........KKKKKKKKKKKKKK",
    ])

    /// Android premium: CAPI the capybara, from the maker's drawing. One eye (Animal.eyesX), dark snout (J: solid, so it stays visible on dark palettes), short legs.
    static let capybaraSide = PixelBuffer(sprite: [
        "",
        ".......K..KK",
        "......KJKKJMK.KKKKKKK",
        ".....KMMMMKMKKMMMMMMMKK",
        "...KKMMMMMMKJMMMMMMMMMMK",
        ".KKMMMMMMMMMMMMMMMMMMMMMK",
        "KNNNNMMMMMMMMMMMMMMMMMMMK",
        "KDNDNMMMLLMMMMMMMMMMMMMMK",  // the snout: N (snout color) with dark lines (D), in both modes
        "KNDNNMMMMMMMMMMMMMMMMMMMK",
        "KNDNNMMMMMMMMMMMMMMMMMMMK",
        "KNDNNMMMMMMMMMMMMMMMMMMMK",
        ".KNDNMMMMMMMMMMMMMMMMMMK",
        "..KKKKKKKMMMMMMMMMMMMMMK",
        "........KKKKKKKKKKKKKKK",
    ])

    /// Android premium: POMPÓN the bunny, from the maker's drawing. Tall ears (2 rows of headroom), cotton tail.
    static let bunnySide = PixelBuffer(sprite: [
        ".......KK...KK",
        "......KMMK.KMMK",
        "......KMMK.KMMK",
        "......KMMK.KMMK",
        "......KMMK.KMMKKKKKKKK",
        ".......KMKKKMKMMMMMMMMKK",
        "......KMMMMMMMMMMMMMMMMMK",
        ".....KLLLLMMMMMMMMMMMMMMMK",
        "....KLLLLLLLLMMMMMMMMMMMMK",
        "...KLLLLLLLLLMMMMMMMMMMMMKKK",
        "...KLLLLLLLLLMMMMMMMMMMMMKLLK",
        "..KMMLLLLLLLLMMMMMMMMMMMMKLLK",
        "..KMLLLLLLLLMMMMMMMMMMMMMKLK",
        "...KKLLLLLLMMMMMMMMMMMMMKKK",
        ".....KKKKKKKMMMMMMMMMMMKK",
        "...........KKKKKKKKKKKKK",
    ])

    /// Android premium: MOCHI the dachshund, from the maker's drawing. Floppy ear, big nose, tail up.
    static let dachshundSide = PixelBuffer(sprite: [
        "",
        ".............................M",
        "........KKKKKKK...............M",
        ".......KMMMMMMMKKKKKKKKKKK....M",
        "......KMMMMMMMMMKMMMMMMMMMKK.MM",
        ".....KLLMMLLMKMMMKMMMMMMMMMMKMM",
        ".....KLLLLLLLKMMMKMMMMMMMMMMMK",
        ".KKKKLLLLLLLLKMMMKMMMMMMMMMMMK",
        ".KKLLLLLLLLLLKMMMKMMMMMMMMMMMK",
        ".KLLLLLLLLLLLKMMMKMMMMMMMMMMMK",
        "..KLLLLLLLLLMMKKKMMMMMMMMMMMMK",
        "...KKKKKKKKMMMMMMMMMMMMMMMMMK",
        "...........KMMMMMMMMMMMMKMMMK",
        "...........KKKKKKKKKKKKKKKKK",
    ])

    /// Android premium: TIMBU the cat, from the maker's drawing. Faces you, with a white blaze and its tail up.
    static let catSide = PixelBuffer(sprite: [
        "...KK......KK",
        "..KIMK....KMIK",
        "..KIIMKKKKMIIK",
        "..KIMMMMMMMMIK",
        "..KMMMMLMMMMMK",
        "..KMMMLLLMMMMMK.....K",
        "..KMMMLLLMMMMMK....KMK",
        "KKKMMMLLLMMMMMKK...KMMK",
        ".KMMMLLKLLMMMMK.....KMK",
        "K.KLLLLLLLLLMK.K....KMK",
        "...KLLLLLLLMKKKKKK.KMMK",
        "....KKKKKKKKMMMMMMKMMK",
        ".....KMMMMLMMMMMMMMKK",
        ".....KLLLLMMMMMMMMMK",
        ".....KMLLMMMMMMMMMMK",
        "......KLLMMMMMMKMMMK",
        "......KKKKKKKKKKKKKK",
    ])

    // MARK: Tails (drawn behind the body, curving up)

    static let opossumTail = PixelBuffer(sprite: [
        "........MM.",
        ".........MM",
        ".........MM",
        "........MM.",
        "......MMM..",
        "MMMMMMMM...",
        "MMMMMM.....",
    ])

    static let thinTail = PixelBuffer(sprite: [
        "..........M.",
        "...........M",
        "...........M",
        "..........M.",
        ".........M..",
        "MMMMMMMMM...",
    ])

    static let bushyTail = PixelBuffer(sprite: [
        ".......KKK..",
        "......KLLLK.",
        "......KMMMMK",
        ".....KMMMMMK",
        "KKKKKMMMMMK.",
        "KMMMMMMMMK..",
        "KKKKKKKKK...",
    ])

    // MARK: Props

    /// Retro computer with a chunky CRT (15 x 13). The screen is rows 3-6, columns 3-11.
    static let computer = PixelBuffer(sprite: [
        ".KKKKKKKKKKKKK.",
        "KLLLLLLLLLLLLLK",
        "KLKKKKKKKKKKKLK",
        "KLKKKKKKKKKKKLK",
        "KLKKKKKKKKKKKLK",
        "KLKKKKKKKKKKKLK",
        "KLKKKKKKKKKKKLK",
        "KLKKKKKKKKKKKLK",
        "KLLLLLLLLLLMLLK",
        ".KKKKKKKKKKKKK.",
        "....KLLLLLK....",
        "...KLLLLLLLK...",
        "...KKKKKKKKK...",
    ])

    static let keyboard = PixelBuffer(sprite: [
        ".KMKMKMKMKMK.",
        "KKKKKKKKKKKKK",
    ])

    static let mug = PixelBuffer(sprite: [
        "KKKK..",
        "KMMKK.",
        "KMMK.K",
        "KMMKK.",
        ".KK...",
    ])

    static let heart = PixelBuffer(sprite: [
        "MM.MM",
        "MMMMM",
        ".MMM.",
        "..M..",
    ])

    static let zee = PixelBuffer(sprite: [
        "MMMM",
        "..M.",
        ".M..",
        "MMMM",
    ])

    static let sparkle = PixelBuffer(sprite: [
        ".M.",
        "MMM",
        ".M.",
    ])




    // MARK: UI

    static let star = PixelBuffer(sprite: [
        "..K..",
        ".KKK.",
        "KKKKK",
        ".KKK.",
        ".K.K.",
    ])

    /// On the GET PREMIUM button (Android).
    static let crown = PixelBuffer(sprite: [
        "K....K....K",
        "KK..KKK..KK",
        "KKK.KKK.KKK",
        "KKKKKKKKKKK",
        "KK.KK.KK.KK",
        "KKKKKKKKKKK",
        "...........",
        ".KKKKKKKKK.",
    ])

    static let dotFull = PixelBuffer(sprite: [
        ".KK.",
        "KKKK",
        "KKKK",
        ".KK.",
    ])

    static let dotEmpty = PixelBuffer(sprite: [
        ".MM.",
        "M..M",
        "M..M",
        ".MM.",
    ])

    static let checkOn = PixelBuffer(sprite: [
        "KKKKK",
        "KKKKK",
        "KKKKK",
        "KKKKK",
        "KKKKK",
    ])

    static let checkOff = PixelBuffer(sprite: [
        "KKKKK",
        "K...K",
        "K...K",
        "K...K",
        "KKKKK",
    ])
}
