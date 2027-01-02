import Foundation
import ObangKit

/// Interface text, in the language picked once from the phone's preferred languages.
enum L {
    static let lang: Lang = Lang.pick(Locale.preferredLanguages)

    static var isSpanish: Bool { lang == .es }

    static func t(_ en: String, _ es: String) -> String { isSpanish ? es : en }

    static func t(_ line: Line) -> String { isSpanish ? line.es : line.en }
}
