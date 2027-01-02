import Foundation
import ObangKit

/// Interface text, in the language picked once from the phone's preferred languages.
/// The English text is the key; the other languages are in ObangKit's `Catalog`.
enum L {
    static let lang: Lang = Lang.pick(Locale.preferredLanguages)

    /// `args` fill the numbered places of the text, {0} and {1}, in the order given.
    static func t(_ key: String, _ args: Any...) -> String {
        Catalog.text(key, in: lang, args: args)
    }

    static func t(_ line: Line) -> String { line.text(in: lang) }
}
