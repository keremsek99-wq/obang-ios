import Foundation

/// The interface text in every language but English. The code holds the English text, which is the key;
/// each language has one file, Catalog+<code>.swift, with a `text` table and a `words` table. A text that is
/// missing or empty in a table is shown in English. scripts/l10n.py checks that no table is incomplete.
public enum Catalog {
    struct Table {
        let text: [String: String]
        let words: [String: String]
    }

    static let tables: [Lang: Table] = [
        .es: Table(text: CatalogES.text, words: CatalogES.words),
        .ja: Table(text: CatalogJA.text, words: CatalogJA.words),
        .pt: Table(text: CatalogPT.text, words: CatalogPT.words),
    ]

    /// The text for a key in a language, with `{0}`, `{1}` replaced by `args` in order.
    public static func text(_ key: String, in lang: Lang, kind: Line.Kind = .text, args: [Any] = []) -> String {
        if key.isEmpty { return "" }
        var template = key
        if let found = translation(of: key, in: lang, kind: kind) { template = found }
        return args.isEmpty ? template : fill(template, args)
    }

    /// The translation a table holds, or nil: for English, for a key it lacks, and for an empty entry.
    static func translation(of key: String, in lang: Lang, kind: Line.Kind = .text) -> String? {
        guard let table = tables[lang] else { return nil }
        let found = kind == .word ? table.words[key] : table.text[key]
        guard let found, !found.isEmpty else { return nil }
        return found
    }

    /// Numbered places, so that a translation can put the values in another order.
    public static func fill(_ template: String, _ args: [Any]) -> String {
        var out = template
        for (index, arg) in args.enumerated() {
            out = out.replacingOccurrences(of: "{\(index)}", with: String(describing: arg))
        }
        return out
    }

    /// The numbered places of a text, for the tests: "{0} of {1}" gives ["{0}", "{1}"].
    static func places(in text: String) -> [String] {
        var found: [String] = []
        for index in 0..<10 where text.contains("{\(index)}") { found.append("{\(index)}") }
        return found
    }
}
