import Foundation

/// Pasteboard HTML read here rather than by WebKit's importer, so a copy can never fetch anything.
enum HTMLPlainText {
    static func text(from data: Data) -> String? {
        (String(data: data, encoding: .utf8) ?? String(data: data, encoding: .isoLatin1))
            .map(text(from:))
    }

    static func text(from html: String) -> String {
        let scalars = Array(html.unicodeScalars)
        var lines: [String] = []
        var line = String.UnicodeScalarView()
        var index = 0
        while index < scalars.count {
            let scalar = scalars[index]
            if scalar == "<", let tag = tag(in: scalars, at: index) {
                index = tag.end
                if lineBreakingTags.contains(tag.name) {
                    lines.append(String(line))
                    line = String.UnicodeScalarView()
                } else if cellTags.contains(tag.name) {
                    line.append(" ")
                }
                if !tag.isClosing, hiddenTags.contains(tag.name) {
                    index = end(ofHidden: tag.name, in: scalars, from: index)
                }
            } else if scalar == "&", let decoded = entity(in: scalars, at: index) {
                line.append(contentsOf: decoded.scalars)
                index = decoded.end
            } else {
                line.append(scalar)
                index += 1
            }
        }
        lines.append(String(line))
        return lines
            .map { $0.split(whereSeparator: \.isWhitespace).joined(separator: " ") }
            .filter { !$0.isEmpty }
            .joined(separator: "\n")
    }

    private struct Tag {
        let name: String
        let isClosing: Bool
        let end: Int
    }

    /// A `<` that opens no tag (`a < b`) is text, as a browser reads it.
    private static func tag(in scalars: [Unicode.Scalar], at start: Int) -> Tag? {
        guard start + 1 < scalars.count else { return nil }
        let next = scalars[start + 1]
        if next == "!" || next == "?" {
            if matches("<!--", in: scalars, at: start) {
                let close = find(Array("-->".unicodeScalars), in: scalars, from: start + 4)
                return Tag(name: "", isClosing: false, end: close.map { $0 + 3 } ?? scalars.count)
            }
            return Tag(name: "", isClosing: false, end: closingBracket(in: scalars, from: start))
        }
        let isClosing = next == "/"
        var cursor = start + (isClosing ? 2 : 1)
        var name = ""
        while cursor < scalars.count, scalars[cursor].isASCII,
            scalars[cursor].properties.isAlphabetic || ("0"..."9").contains(scalars[cursor])
        {
            name.unicodeScalars.append(scalars[cursor])
            cursor += 1
        }
        guard !name.isEmpty else { return nil }
        return Tag(name: name.lowercased(), isClosing: isClosing, end: closingBracket(in: scalars, from: cursor))
    }

    /// The index past the tag's `>`, skipping any inside a quoted attribute value.
    private static func closingBracket(in scalars: [Unicode.Scalar], from start: Int) -> Int {
        var quote: Unicode.Scalar?
        var cursor = start
        while cursor < scalars.count {
            let scalar = scalars[cursor]
            if let open = quote {
                if scalar == open { quote = nil }
            } else if scalar == "\"" || scalar == "'" {
                quote = scalar
            } else if scalar == ">" {
                return cursor + 1
            }
            cursor += 1
        }
        return scalars.count
    }

    private static func end(ofHidden name: String, in scalars: [Unicode.Scalar], from start: Int) -> Int {
        let closing = Array("</\(name)".unicodeScalars)
        var cursor = start
        while let found = find(closing, in: scalars, from: cursor, caseInsensitive: true) {
            let after = found + closing.count
            if after >= scalars.count || !scalars[after].properties.isAlphabetic {
                return closingBracket(in: scalars, from: after)
            }
            cursor = after
        }
        return scalars.count
    }

    private static func entity(
        in scalars: [Unicode.Scalar], at start: Int
    ) -> (scalars: String.UnicodeScalarView, end: Int)? {
        var semicolon = start + 1
        while semicolon < scalars.count, semicolon - start <= maxEntityLength,
            scalars[semicolon] != ";"
        {
            semicolon += 1
        }
        guard semicolon < scalars.count, scalars[semicolon] == ";", semicolon > start + 1 else {
            return nil
        }
        var body = String.UnicodeScalarView()
        body.append(contentsOf: scalars[(start + 1)..<semicolon])
        let name = String(body)
        if name.hasPrefix("#") {
            let digits = name.dropFirst()
            let isHex = digits.first == "x" || digits.first == "X"
            let value = isHex ? UInt32(digits.dropFirst(), radix: 16) : UInt32(digits, radix: 10)
            guard let value, digits.allSatisfy({ $0 != "+" && $0 != "-" }),
                let scalar = Unicode.Scalar(value)
            else { return nil }
            return (String(Character(scalar)).unicodeScalars, semicolon + 1)
        }
        guard let named = namedEntities[name] else { return nil }
        return (named.unicodeScalars, semicolon + 1)
    }

    private static func matches(_ text: String, in scalars: [Unicode.Scalar], at start: Int) -> Bool {
        find(Array(text.unicodeScalars), in: scalars, from: start) == start
    }

    private static func find(
        _ needle: [Unicode.Scalar], in scalars: [Unicode.Scalar], from start: Int,
        caseInsensitive: Bool = false
    ) -> Int? {
        guard !needle.isEmpty, needle.count <= scalars.count else { return nil }
        var cursor = start
        while cursor + needle.count <= scalars.count {
            let hit = needle.indices.allSatisfy { offset in
                let scalar = scalars[cursor + offset]
                return scalar == needle[offset]
                    || (caseInsensitive && lowercased(scalar) == lowercased(needle[offset]))
            }
            if hit { return cursor }
            cursor += 1
        }
        return nil
    }

    private static func lowercased(_ scalar: Unicode.Scalar) -> Unicode.Scalar {
        ("A"..."Z").contains(scalar) ? Unicode.Scalar(scalar.value + 32)! : scalar
    }

    private static let maxEntityLength = 32
    private static let hiddenTags: Set<String> = ["script", "style", "template", "noscript"]
    private static let cellTags: Set<String> = ["td", "th"]
    private static let lineBreakingTags: Set<String> = [
        "address", "article", "aside", "blockquote", "br", "dd", "div", "dl", "dt", "figcaption",
        "figure", "footer", "form", "h1", "h2", "h3", "h4", "h5", "h6", "header", "hr", "li", "main",
        "nav", "ol", "p", "pre", "section", "table", "title", "tr", "ul"
    ]
    private static let namedEntities: [String: String] = [
        "amp": "&", "lt": "<", "gt": ">", "quot": "\"", "apos": "'", "nbsp": "\u{00A0}",
        "copy": "©", "reg": "®", "trade": "™", "hellip": "…", "mdash": "—", "ndash": "–",
        "lsquo": "‘", "rsquo": "’", "ldquo": "“", "rdquo": "”", "bull": "•", "middot": "·",
        "euro": "€", "pound": "£", "yen": "¥", "cent": "¢", "deg": "°", "times": "×",
        "divide": "÷"
    ]
}
