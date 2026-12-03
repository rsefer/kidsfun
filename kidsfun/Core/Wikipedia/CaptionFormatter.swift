import Foundation

/// Turns Wikimedia Commons metadata (HTML fragments, filenames) into short, readable captions.
nonisolated enum CaptionFormatter {
    static let maxCaptionLength = 160
    static let maxArtistLength = 40

    static func caption(description: String?, objectName: String?) -> String {
        let described = plainText(fromHTML: description ?? "")
        if isUsable(described) {
            return truncated(described, to: maxCaptionLength)
        }
        let named = plainText(fromHTML: objectName ?? "").replacing("_", with: " ")
        return truncated(named, to: maxCaptionLength)
    }

    static func credit(artistHTML: String?, license: String?) -> String? {
        let artist = truncated(plainText(fromHTML: artistHTML ?? ""), to: maxArtistLength)
        let license = plainText(fromHTML: license ?? "")
        switch (artist.isEmpty, license.isEmpty) {
        case (false, false): return "Photo: \(artist) · \(license)"
        case (false, true): return "Photo: \(artist)"
        case (true, false): return license
        case (true, true): return nil
        }
    }

    /// Strips tags, prefers the English block of multilingual descriptions, decodes entities, collapses whitespace.
    static func plainText(fromHTML html: String) -> String {
        var text = html
        if let english = text.firstMatch(of: /lang="en[^"]*"[^>]*>(.*?)<\/(?:div|span)>/.dotMatchesNewlines()) {
            text = String(english.1)
        }
        text = text.replacing(/<br\s*\/?>/, with: " ")
        text = text.replacing(/<[^>]*>/, with: "")
        text = decodeEntities(in: text)
        return text.split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }

    static func truncated(_ text: String, to limit: Int) -> String {
        guard text.count > limit else { return text }
        let clipped = text.prefix(limit)
        let atWord = clipped.lastIndex(of: " ").map { clipped[..<$0] } ?? clipped
        return atWord.trimmingCharacters(in: .punctuationCharacters.union(.whitespaces)) + "…"
    }

    /// Descriptions that are empty or just echo a filename make poor captions.
    private static func isUsable(_ description: String) -> Bool {
        guard description.contains(where: \.isLetter) else { return false }
        return description.firstMatch(of: /^[\w\-. ()]+\.(jpe?g|png|tiff?)$/.ignoresCase()) == nil
    }

    private static let namedEntities = [
        "&amp;": "&", "&lt;": "<", "&gt;": ">", "&quot;": "\"", "&apos;": "'", "&nbsp;": " ",
    ]

    private static func decodeEntities(in text: String) -> String {
        var result = text
        for (entity, value) in namedEntities {
            result = result.replacing(entity, with: value)
        }
        result = result.replacing(/&#(\d+);/) { match in
            Int(match.1).flatMap(Unicode.Scalar.init).map { String(Character($0)) } ?? String(match.0)
        }
        return result.replacing(/&#[xX]([0-9a-fA-F]+);/) { match in
            Int(match.1, radix: 16).flatMap(Unicode.Scalar.init).map { String(Character($0)) } ?? String(match.0)
        }
    }
}
