import Foundation
import ObangKit

/// Interface text in English and Spanish, picked once from the phone's language.
enum L {
    static let isSpanish: Bool = {
        let first = Locale.preferredLanguages.first ?? "en"
        return first.lowercased().hasPrefix("es")
    }()

    static func t(_ en: String, _ es: String) -> String { isSpanish ? es : en }

    static func t(_ line: Line) -> String { isSpanish ? line.es : line.en }
}
