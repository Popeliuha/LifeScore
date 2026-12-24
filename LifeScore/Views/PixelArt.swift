import SwiftUI

/// Blocky pixel-art pieces for the HP card: our own drawings in a retro
/// game style (not copied from any game).

/// A pixel heart. `.poisoned` is the HP-at-zero look: sickly olive with
/// dark blotches.
struct PixelHeart: View {
    enum Look {
        case healthy(Color)
        case poisoned
    }

    let look: Look
    var size: CGFloat = 22

    // O outline, F fill, H highlight, S shade, D blotch (poisoned only).
    private static let pattern = [
        "..OOO.OOO..",
        ".OHHFOFFFO.",
        "OHHFFFFFFSO",
        "OHFFFFFFFSO",
        "OFFFFFFFFSO",
        ".OFFFFFFSO.",
        "..OFFFFSO..",
        "...OFFSO...",
        "....OSO....",
        ".....O.....",
    ]
    private static let blotches: Set<String> = ["3,6", "4,3", "5,6", "2,7", "6,4"]

    var body: some View {
        Canvas { context, canvas in
            let rows = Self.pattern.count
            let columns = Self.pattern[0].count
            let pixel = min(canvas.width / CGFloat(columns), canvas.height / CGFloat(rows))
            for (y, row) in Self.pattern.enumerated() {
                for (x, symbol) in row.enumerated() {
                    guard let color = color(for: symbol, x: x, y: y) else { continue }
                    let rect = CGRect(x: CGFloat(x) * pixel, y: CGFloat(y) * pixel, width: pixel, height: pixel)
                    // A hair of overlap hides seams between pixels.
                    context.fill(Path(rect.insetBy(dx: -0.25, dy: -0.25)), with: .color(color))
                }
            }
        }
        .frame(width: size, height: size * 10 / 11)
        .accessibilityHidden(true)
    }

    private func color(for symbol: Character, x: Int, y: Int) -> Color? {
        let outline = Color(red: 0.08, green: 0.08, blue: 0.09)
        switch look {
        case .healthy(let base):
            switch symbol {
            case "O": return outline
            case "F": return base
            case "H": return base.blended(with: .white, by: 0.55)
            case "S": return base.blended(with: .black, by: 0.3)
            default: return nil
            }
        case .poisoned:
            let olive = Color(red: 0.55, green: 0.58, blue: 0.16)
            if symbol == "F", Self.blotches.contains("\(y),\(x)") {
                return Color(red: 0.25, green: 0.3, blue: 0.08)
            }
            switch symbol {
            case "O": return outline
            case "F": return olive
            case "H": return olive.blended(with: .white, by: 0.4)
            case "S": return olive.blended(with: .black, by: 0.35)
            default: return nil
            }
        }
    }
}

/// A pixel trophy for streak achievements, coloured by tier. Diamond also
/// gets a few sparkle pixels.
struct PixelTrophy: View {
    var tier: TrophyTier = .gold
    var size: CGFloat = 26

    private var base: Color {
        switch tier {
        case .bronze: Color(red: 0.80, green: 0.50, blue: 0.24)
        case .silver: Color(red: 0.74, green: 0.76, blue: 0.80)
        case .gold: Color(red: 1.0, green: 0.76, blue: 0.12)
        case .diamond: Color(red: 0.36, green: 0.80, blue: 0.98)
        }
    }

    private static let sparkles: Set<String> = ["1,5", "2,4", "3,7"]

    // O outline, F fill, H highlight, S shade.
    private static let pattern = [
        "..OOOOOOOOO..",
        "OOOHHFFFFSOOO",
        "O.OHFFFFFSO.O",
        "O.OHFFFFFSO.O",
        ".OOHFFFFFSOO.",
        "...OHFFFSO...",
        "....OFFSO....",
        ".....OFO.....",
        ".....OFO.....",
        "....OOFOO....",
        "...OHFFFSO...",
        "...OOOOOOO...",
    ]

    var body: some View {
        let base = base
        let diamond = tier == .diamond
        let outline = Color(red: 0.08, green: 0.08, blue: 0.09)
        Canvas { context, canvas in
            let rows = Self.pattern.count
            let columns = Self.pattern[0].count
            let pixel = min(canvas.width / CGFloat(columns), canvas.height / CGFloat(rows))
            for (y, row) in Self.pattern.enumerated() {
                for (x, symbol) in row.enumerated() {
                    let color: Color
                    switch symbol {
                    case "O": color = outline
                    case "F" where diamond && Self.sparkles.contains("\(y),\(x)"): color = .white
                    case "F": color = base
                    case "H": color = base.blended(with: .white, by: 0.6)
                    case "S": color = base.blended(with: .black, by: 0.3)
                    default: continue
                    }
                    let rect = CGRect(x: CGFloat(x) * pixel, y: CGFloat(y) * pixel, width: pixel, height: pixel)
                    context.fill(Path(rect.insetBy(dx: -0.25, dy: -0.25)), with: .color(color))
                }
            }
        }
        .frame(width: size, height: size * 12 / 13)
        .accessibilityHidden(true)
    }
}

/// A stat's pixel icon. Two looks:
/// - `.color`: 16×16 items with a dark outline, highlight and shade,
///   our own drawings in a retro inventory style (the one in use);
/// - `.mono`: the earlier one-colour 9×9 glyphs, kept as an alternative.
/// Switch with `PixelStatIcon.style`.
struct PixelStatIcon: View {
    enum Style { case color, mono }
    static let style: Style = .color

    let stat: Stat
    /// Ink of the mono look (near-black on a chip, the stat colour on an outline).
    var ink: Color
    /// Height of the icon in points (whole device pixels keep edges crisp).
    var size: CGFloat = 16

    private static let outline = "#16161A"

    private var monoPattern: [String] {
        switch stat {
        case .strength: [      // dumbbell
            ".........",
            ".#.....#.",
            "##.....##",
            "##.....##",
            "#########",
            "##.....##",
            "##.....##",
            ".#.....#.",
            ".........",
        ]
        case .agility: [       // lightning bolt
            "....###..",
            "...###...",
            "..###....",
            ".#######.",
            "....###..",
            "...###...",
            "..###....",
            ".###.....",
            ".##......",
        ]
        case .intelligence: [  // book
            "..######.",
            ".#.....##",
            "#######.#",
            "#.....#.#",
            "#.###.#.#",
            "#.....#.#",
            "#.###.#.#",
            "#.....##.",
            "#######..",
        ]
        case .charisma: [      // crown
            ".........",
            "#...#...#",
            "##.###.##",
            "#########",
            "#########",
            "#########",
            ".........",
            "#########",
            ".........",
        ]
        case .endurance: [     // running figure
            ".....##..",
            ".....##..",
            "..####...",
            ".#..####.",
            "...##....",
            "...#####.",
            "..#....#.",
            ".#....#..",
            "#....#...",
        ]
        }
    }

    /// Rows of palette letters ("." is empty, "O" the outline) and each letter's colour.
    private var colorSprite: (rows: [String], palette: [Character: String]) {
        switch stat {
        case .strength: (      // dumbbell
            [
                "................",
                "................",
                "................",
                ".OOO........OOO.",
                "OWLGO......OWLGO",
                "OWLGO......OWLGO",
                "OWLGOOOOOOOOWLGO",
                "OWLGOMMMMMMOWLGO",
                "OWLGOSSSSSSOWLGO",
                "OWLGOOOOOOOOWLGO",
                "OWLGO......OWLGO",
                "OWLGO......OWLGO",
                ".OOO........OOO.",
                "................",
                "................",
                "................",
            ],
            ["W": "#d8dce2", "L": "#9aa0aa", "G": "#5a5f69", "M": "#c9cdd3", "S": "#6f747c"]
        )
        case .agility: (      // lightning bolt
            [
                "..........OOOO..",
                ".........OHYYSO.",
                "........OHYYSO..",
                ".......OHYYSO...",
                "......OHYYSO....",
                ".....OHYYYOOOO..",
                "....OHYYYYYYYSO.",
                ".....OOOOHYYSO..",
                ".......OHYYSO...",
                "......OHYSOO....",
                ".....OHYSO......",
                "....OHSOO.......",
                "...OHSO.........",
                "..OYOO..........",
                ".OYO............",
                "..O.............",
            ],
            ["H": "#fff3a0", "Y": "#ffd21f", "S": "#e08a00"]
        )
        case .intelligence: (      // book
            [
                "................",
                ".OOOOOOOOOOOOO..",
                ".OcCCCCCCCCCDO..",
                ".OcCCCCCCCCCDPO.",
                ".OcCCGGGGCCCDPO.",
                ".OcCCGCCGCCCDpO.",
                ".OcCCGGGGCCCDPO.",
                ".OcCCCCCCCCCDpO.",
                ".OcCCCCCCCCCDPO.",
                ".OcCCCCCCCCCDpO.",
                ".OcCCCCCCCCCDPO.",
                ".OcCCCCCCCCCDpO.",
                ".ODDDDDDDDDDDPO.",
                "..OPpPpPpPpPpPO.",
                "...OOOOOOOOOOOO.",
                "................",
            ],
            ["c": "#b0453a", "C": "#8a2a22", "D": "#5c1813", "G": "#f2c230", "P": "#f4ead2", "p": "#c9b98f"]
        )
        case .charisma: (      // crown
            [
                "................",
                "................",
                ".O.....O.....O..",
                "OHO...OHO...OYO.",
                "OHO...OHO...OSO.",
                "OHYO.OHYYO.OYSO.",
                "OHYYOHYYYYOYYSO.",
                "OHYYYYYYYYYYYSO.",
                "OHYYYYYYYYYYYSO.",
                "OHYRYYYBYYYRYSO.",
                "OHYYYYYYYYYYYSO.",
                "OHYYYYYYYYYYYSO.",
                "OSSSSSSSSSSSSSO.",
                ".OOOOOOOOOOOOO..",
                "................",
                "................",
            ],
            ["H": "#fff0a0", "Y": "#ffc61a", "S": "#c98a00", "R": "#e0283a", "B": "#2f7cf6"]
        )
        case .endurance: (      // running figure
            [
                "..........OOO...",
                ".........ONNNO..",
                ".........ONKKO..",
                ".........OKKKO..",
                ".........OKKKO..",
                "........OTTTOOO.",
                ".......OKTTTKKKO",
                ".....OOKTTTOOOO.",
                "....OKKOTTTO....",
                ".....OOTTTOOO...",
                "......OBBBBBKO..",
                ".....OBBOOOOOKO.",
                "....OKOO...OKO..",
                "..OOKO....OKO...",
                ".ORRRO...ORRRO..",
                "..OOO.....OOO...",
            ],
            ["K": "#f1c29b", "N": "#4a2c1a", "T": "#ffffff", "B": "#2d5bd8", "R": "#e0283a"]
        )
        }
    }

    var body: some View {
        Canvas { context, canvas in
            let rows: [String]
            let colorFor: (Character) -> Color?
            switch Self.style {
            case .color:
                let sprite = colorSprite
                rows = sprite.rows
                colorFor = { symbol in
                    if symbol == "O" { return Color(hex: Self.outline) }
                    return sprite.palette[symbol].map { Color(hex: $0) }
                }
            case .mono:
                rows = monoPattern
                colorFor = { $0 == "#" ? ink : nil }
            }
            let pixel = canvas.height / CGFloat(rows.count)
            for (y, row) in rows.enumerated() {
                for (x, symbol) in row.enumerated() {
                    guard let color = colorFor(symbol) else { continue }
                    let rect = CGRect(x: CGFloat(x) * pixel, y: CGFloat(y) * pixel, width: pixel, height: pixel)
                    context.fill(Path(rect.insetBy(dx: -0.1, dy: -0.1)), with: .color(color))
                }
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

private extension Color {
    /// "#RRGGBB"
    init(hex: String) {
        let value = Int(hex.dropFirst(), radix: 16) ?? 0
        self.init(
            red: Double((value >> 16) & 0xFF) / 255,
            green: Double((value >> 8) & 0xFF) / 255,
            blue: Double(value & 0xFF) / 255
        )
    }
}

/// A segmented pixel bar: black outline, dark track, yellow fill with a light
/// top row and a darker bottom row, split into ten blocks.
struct PixelBar: View {
    let fraction: Double
    var height: CGFloat = 16

    private let fill = Color(red: 1.0, green: 0.82, blue: 0.1)

    var body: some View {
        Canvas { context, canvas in
            let pixel = (canvas.height / 8).rounded(.down).clamped(min: 1)
            let width = (canvas.width / pixel).rounded(.down) * pixel
            let outline = Color(red: 0.08, green: 0.08, blue: 0.09)
            let track = Color(red: 0.24, green: 0.22, blue: 0.2)

            func rect(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> Path {
                Path(CGRect(x: x, y: y, width: w, height: h))
            }

            // Outline with notched corners, the blocky way.
            context.fill(rect(pixel, 0, width - 2 * pixel, 8 * pixel), with: .color(outline))
            context.fill(rect(0, pixel, width, 6 * pixel), with: .color(outline))

            // Inside: rows 1…6, columns 1…(n-2), in whole pixels.
            let innerX = pixel
            let innerWidth = width - 2 * pixel
            context.fill(rect(innerX, pixel, innerWidth, 6 * pixel), with: .color(track))

            let clamped = min(max(fraction, 0), 1)
            let filled = (innerWidth * clamped / pixel).rounded() * pixel
            if filled > 0 {
                context.fill(rect(innerX, pixel, filled, 6 * pixel), with: .color(fill))
                context.fill(rect(innerX, pixel, filled, pixel), with: .color(fill.blended(with: .white, by: 0.55)))
                context.fill(rect(innerX, 2 * pixel, filled, pixel), with: .color(fill.blended(with: .white, by: 0.25)))
                context.fill(rect(innerX, 6 * pixel, filled, pixel), with: .color(fill.blended(with: .black, by: 0.28)))
            }

            // Ten blocks: a one-pixel dark gap between them.
            for index in 1 ..< 10 {
                let x = innerX + (innerWidth * CGFloat(index) / 10 / pixel).rounded() * pixel
                context.fill(rect(x, pixel, pixel, 6 * pixel), with: .color(outline.opacity(0.85)))
            }
        }
        .frame(height: height)
        .animation(.easeOut, value: fraction)
        .accessibilityHidden(true)
    }
}

extension Color {
    /// Mixes towards `other` (iOS 17 has no Color.mix).
    func blended(with other: Color, by amount: Double) -> Color {
        var (r1, g1, b1, a1): (CGFloat, CGFloat, CGFloat, CGFloat) = (0, 0, 0, 0)
        var (r2, g2, b2, a2): (CGFloat, CGFloat, CGFloat, CGFloat) = (0, 0, 0, 0)
        UIColor(self).getRed(&r1, green: &g1, blue: &b1, alpha: &a1)
        UIColor(other).getRed(&r2, green: &g2, blue: &b2, alpha: &a2)
        let t = CGFloat(amount)
        return Color(red: r1 + (r2 - r1) * t, green: g1 + (g2 - g1) * t, blue: b1 + (b2 - b1) * t)
    }
}

private extension CGFloat {
    func clamped(min lower: CGFloat) -> CGFloat { Swift.max(self, lower) }
}
