import SwiftUI
import UIKit
import CoreText
import ObangKit

extension Color {
    init(hex: UInt32) {
        self.init(red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255)
    }
}

/// Hanji paper, ink, a seal's vermilion, and the five traditional colours, one per consonant family.
/// The app is drawn in light appearance only.
enum Palette {
    static let paper = Color(hex: 0xF4F1EA)
    static let ink = Color(hex: 0x16140F)
    static let gray = Color(hex: 0x5E594F)
    static let line = Color(hex: 0xA9A396)
    static let faint = Color(hex: 0xD9D6D0)
    static let white = Color(hex: 0xFFFFFF)
    static let red = Color(hex: 0xC4321E)
    static let blue = Color(hex: 0x2A4FD0)
    static let yellow = Color(hex: 0xF2B705)
    static let vowel = Color(hex: 0xE9E4D8)
    static let good = Color(hex: 0x1F7A4D)

    /// The solid colour of a learned letter.
    static func fill(_ family: Family) -> Color {
        switch family {
        case .g: return blue
        case .n: return red
        case .m: return yellow
        case .s: return white
        case .ng: return ink
        case .vowel: return vowel
        }
    }

    /// Text on `fill`.
    static func on(_ family: Family) -> Color {
        switch family {
        case .g, .n, .ng: return paper
        case .m, .s, .vowel: return ink
        }
    }

    /// The pale tile of a letter not yet learned.
    static func tint(_ family: Family) -> Color {
        switch family {
        case .g: return Color(hex: 0xD8DAE6)
        case .n: return Color(hex: 0xEED6CE)
        case .m: return Color(hex: 0xF4E4B8)
        case .s: return Color(hex: 0xFBFAF7)
        case .ng: return Color(hex: 0xD9D6D0)
        case .vowel: return Color(hex: 0xFBFAF7)
        }
    }

    /// Text on `tint`.
    static func onTint(_ family: Family) -> Color {
        switch family {
        case .g: return Color(hex: 0x1D3BA8)
        case .n: return Color(hex: 0x9C2414)
        case .m: return Color(hex: 0x806200)
        case .s, .vowel: return gray
        case .ng: return Color(hex: 0x3A372F)
        }
    }
}

enum Face {
    /// Space Grotesk is a variable font; the weight axis is set directly. 300 to 700.
    static func ui(_ size: CGFloat, weight: CGFloat = 700) -> Font {
        let axis = 2_003_265_652 // 'wght'
        let variation = UIFontDescriptor.AttributeName(rawValue: kCTFontVariationAttribute as String)
        let descriptor = UIFontDescriptor(fontAttributes: [.name: "SpaceGrotesk-Light", variation: [axis: weight]])
        return Font(UIFont(descriptor: descriptor, size: size) as CTFont)
    }

    /// Hangul on tiles and in words: the system's Korean face, heavy.
    static func korean(_ size: CGFloat, weight: Font.Weight = .heavy) -> Font {
        .system(size: size, weight: weight)
    }

    /// Hangul on the seal: the system's Korean serif when the phone has it.
    static func seal(_ size: CGFloat) -> Font {
        if UIFont(name: "AppleMyungjo", size: size) != nil {
            return .custom("AppleMyungjo", fixedSize: size)
        }
        return .system(size: size, weight: .black)
    }
}

enum Haptic {
    static func tap() { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
    static func stamp() { UIImpactFeedbackGenerator(style: .heavy).impactOccurred() }
    static func good() { UINotificationFeedbackGenerator().notificationOccurred(.success) }
    static func miss() { UINotificationFeedbackGenerator().notificationOccurred(.warning) }
}
