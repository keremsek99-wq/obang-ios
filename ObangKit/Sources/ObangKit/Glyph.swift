import Foundation

/// A point in a letter's 100 × 100 drawing box, y pointing down.
public struct Pt: Hashable, Sendable {
    public let x: Double
    public let y: Double

    public init(x: Double, y: Double) {
        self.x = x
        self.y = y
    }
}

/// The strokes of each letter, in writing order, as the app draws and traces them.
/// The shapes are the plain printed forms. ㅈ, ㅊ and ㅉ follow the printed form, where the bar and the two
/// legs are separate strokes; handwriting joins the bar and the left leg.
public enum Glyph {
    public static func strokes(_ char: Character) -> [[Pt]] {
        table[char] ?? []
    }

    /// Points along a stroke, `spacing` apart, including both ends. Tracing follows these in order.
    public static func samples(_ stroke: [Pt], spacing: Double = 6) -> [Pt] {
        guard let first = stroke.first else { return [] }
        var out = [first]
        var carry = 0.0
        for (a, b) in zip(stroke, stroke.dropFirst()) {
            let dx = b.x - a.x
            let dy = b.y - a.y
            let length = (dx * dx + dy * dy).squareRoot()
            guard length > 0 else { continue }
            var at = spacing - carry
            while at <= length {
                out.append(Pt(x: a.x + dx * at / length, y: a.y + dy * at / length))
                at += spacing
            }
            carry = length - (at - spacing)
        }
        if let last = stroke.last, out.last != last { out.append(last) }
        return out
    }

    /// How far a finger at `point` moves the trace along `samples`, starting from `progress`.
    /// The finger has to pass near each point in order; `tolerance` keeps it forgiving.
    public static func advance(_ progress: Int, along samples: [Pt], to point: Pt, tolerance: Double = 18) -> Int {
        var index = progress
        while index < samples.count {
            let dx = samples[index].x - point.x
            let dy = samples[index].y - point.y
            if (dx * dx + dy * dy).squareRoot() > tolerance { break }
            index += 1
        }
        return index
    }

    private static func line(_ points: (Double, Double)...) -> [Pt] {
        points.map { Pt(x: $0.0, y: $0.1) }
    }

    /// Counter-clockwise from the top, the way ㅇ is written.
    private static func circle(_ cx: Double, _ cy: Double, _ r: Double) -> [Pt] {
        (0...24).map { step in
            let angle = -Double.pi / 2 - Double(step) / 24 * 2 * Double.pi
            return Pt(x: cx + r * cos(angle), y: cy + r * sin(angle))
        }
    }

    /// A double consonant is its base letter written twice, side by side.
    private static func doubled(_ base: [[Pt]]) -> [[Pt]] {
        let left = base.map { $0.map { Pt(x: $0.x * 0.5 - 1, y: $0.y) } }
        let right = base.map { $0.map { Pt(x: $0.x * 0.5 + 51, y: $0.y) } }
        return left + right
    }

    private static let table: [Character: [[Pt]]] = makeTable()

    private static func makeTable() -> [Character: [[Pt]]] {
        var t: [Character: [[Pt]]] = [:]

        // Consonants.
        t["ㄱ"] = [line((20, 24), (78, 24), (78, 84))]
        t["ㅋ"] = [line((20, 22), (78, 22), (78, 86)), line((20, 52), (78, 52))]
        t["ㄴ"] = [line((22, 18), (22, 78), (82, 78))]
        t["ㄷ"] = [line((20, 22), (80, 22)), line((22, 22), (22, 80), (82, 80))]
        t["ㅌ"] = [line((20, 18), (80, 18)), line((22, 50), (78, 50)), line((22, 18), (22, 84), (82, 84))]
        t["ㄹ"] = [line((20, 18), (78, 18), (78, 50)), line((22, 50), (78, 50)), line((22, 50), (22, 84), (82, 84))]
        t["ㅁ"] = [line((22, 20), (22, 82)), line((22, 20), (80, 20), (80, 82)), line((22, 82), (80, 82))]
        t["ㅂ"] = [line((24, 16), (24, 84)), line((78, 16), (78, 84)), line((24, 50), (78, 50)), line((24, 84), (78, 84))]
        t["ㅍ"] = [line((16, 20), (84, 20)), line((36, 20), (36, 82)), line((64, 20), (64, 82)), line((16, 82), (84, 82))]
        t["ㅅ"] = [line((50, 16), (18, 84)), line((50, 16), (82, 84))]
        t["ㅈ"] = [line((18, 22), (82, 22)), line((50, 22), (18, 86)), line((50, 22), (82, 86))]
        t["ㅊ"] = [line((36, 10), (64, 10)), line((18, 32), (82, 32)), line((50, 32), (20, 88)), line((50, 32), (80, 88))]
        t["ㅇ"] = [circle(50, 50, 32)]
        t["ㅎ"] = [line((36, 8), (64, 8)), line((16, 30), (84, 30)), circle(50, 66, 22)]
        t["ㄲ"] = doubled(t["ㄱ"] ?? [])
        t["ㄸ"] = doubled(t["ㄷ"] ?? [])
        t["ㅃ"] = doubled(t["ㅂ"] ?? [])
        t["ㅆ"] = doubled(t["ㅅ"] ?? [])
        t["ㅉ"] = doubled(t["ㅈ"] ?? [])

        // Basic vowels.
        t["ㅣ"] = [line((50, 10), (50, 90))]
        t["ㅡ"] = [line((10, 50), (90, 50))]
        t["ㅏ"] = [line((40, 10), (40, 90)), line((40, 50), (72, 50))]
        t["ㅑ"] = [line((40, 10), (40, 90)), line((40, 36), (72, 36)), line((40, 64), (72, 64))]
        t["ㅓ"] = [line((28, 50), (60, 50)), line((60, 10), (60, 90))]
        t["ㅕ"] = [line((28, 36), (60, 36)), line((28, 64), (60, 64)), line((60, 10), (60, 90))]
        t["ㅗ"] = [line((50, 28), (50, 62)), line((10, 62), (90, 62))]
        t["ㅛ"] = [line((36, 28), (36, 62)), line((64, 28), (64, 62)), line((10, 62), (90, 62))]
        t["ㅜ"] = [line((10, 40), (90, 40)), line((50, 40), (50, 76))]
        t["ㅠ"] = [line((10, 40), (90, 40)), line((36, 40), (36, 76)), line((64, 40), (64, 76))]

        // Vowels built from two.
        t["ㅐ"] = [line((30, 10), (30, 90)), line((30, 50), (64, 50)), line((64, 10), (64, 90))]
        t["ㅒ"] = [line((30, 10), (30, 90)), line((30, 36), (64, 36)), line((30, 64), (64, 64)), line((64, 10), (64, 90))]
        t["ㅔ"] = [line((18, 50), (46, 50)), line((46, 10), (46, 90)), line((72, 10), (72, 90))]
        t["ㅖ"] = [line((18, 36), (46, 36)), line((18, 64), (46, 64)), line((46, 10), (46, 90)), line((72, 10), (72, 90))]
        t["ㅘ"] = [line((32, 34), (32, 64)), line((8, 64), (58, 64)), line((72, 10), (72, 90)), line((72, 48), (94, 48))]
        t["ㅙ"] = [line((28, 34), (28, 64)), line((6, 64), (50, 64)), line((62, 10), (62, 90)), line((62, 48), (84, 48)), line((84, 10), (84, 90))]
        t["ㅚ"] = [line((34, 34), (34, 64)), line((8, 64), (62, 64)), line((78, 10), (78, 90))]
        t["ㅝ"] = [line((8, 40), (56, 40)), line((32, 40), (32, 76)), line((50, 58), (76, 58)), line((76, 10), (76, 90))]
        t["ㅞ"] = [line((6, 40), (48, 40)), line((27, 40), (27, 76)), line((40, 58), (62, 58)), line((62, 10), (62, 90)), line((84, 10), (84, 90))]
        t["ㅟ"] = [line((8, 40), (60, 40)), line((34, 40), (34, 76)), line((78, 10), (78, 90))]
        t["ㅢ"] = [line((8, 60), (64, 60)), line((80, 10), (80, 90))]
        return t
    }
}
