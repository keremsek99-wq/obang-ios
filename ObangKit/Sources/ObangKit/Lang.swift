import Foundation

/// A language the interface is written in. English is the base: every text has an English form, and any
/// other language falls back to it.
///
/// To add a language:
/// 1. `python3 scripts/l10n.py --new <code>` writes Catalog+<code>.swift with every text empty; fill it in.
/// 2. Add a case here and the table to `Catalog.tables`.
/// 3. Decide its `nameReading`: an existing one, or a new case of `NameReading` with its own list and rules.
/// 4. Add the code to `CFBundleLocalizations` in Obang/Info.plist.
/// scripts/l10n.py, run in CI, fails while a table is incomplete.
public enum Lang: String, CaseIterable, Sendable {
    case en
    case es
    case ja
    /// Brazilian Portuguese. A phone set to the Portuguese of Portugal also gets it.
    case pt

    /// The two or three letters sent with the anonymous usage counts.
    public var code: String { rawValue }

    /// How a reader of this language says a name written in Latin letters.
    public var nameReading: NameReading {
        switch self {
        case .en: return .english
        case .es: return .spanish
        case .ja: return .japanese
        case .pt: return .portuguese
        }
    }

    /// The first of the phone's preferred languages that the app is written in, as iOS itself chooses:
    /// `["fr-FR", "es-MX", "en"]` gives Spanish. English when none matches.
    public static func pick(_ preferred: [String]) -> Lang {
        for tag in preferred {
            let lower = tag.lowercased().replacingOccurrences(of: "_", with: "-")
            // The longest match first, so a regional table (pt-br) would win over a plain one (pt).
            let byLength = allCases.sorted { $0.rawValue.count > $1.rawValue.count }
            for lang in byLength {
                let code = lang.rawValue.lowercased()
                if lower == code || lower.hasPrefix(code + "-") { return lang }
            }
        }
        return .en
    }
}

/// How a name written in Latin letters is read before it is spelled in Hangul. Korean spells a name by how it
/// is said, and the same letters are said differently by readers of different languages (David, Julia, Hugo).
public enum NameReading: String, CaseIterable, Sendable {
    case english
    case spanish
    /// The name is typed in kana or romaji and spelled from the kana; see NameSpelling+Japanese.swift.
    case japanese
    /// Spelled by the Portuguese sound rules, in their Brazilian form; see NameSpelling+Portuguese.swift.
    case portuguese
}
