import Foundation

/// One currency: the ISO 4217 code shown by the amount, plus the long label used as a card badge.
struct CurrencyDef: Equatable, Sendable {
    let code: String
    let name: String
}

enum CalcCurrency {
    static let categoryName = String(localized: "Currency")

    /// `10 usd to kg`: a currency on one side, a measurement unit on the other, as `from`/`to` names.
    static func parseMismatch(_ tokens: [CalcToken]) -> (from: String, to: String)? {
        let tokens = amountFirst(tokens)
        guard tokens.count >= 3, CalcUnits.isConnector(tokens[tokens.count - 2]),
            case .ident(let toName) = tokens[tokens.count - 1],
            case .ident(let fromName) = tokens[tokens.count - 3]
        else { return nil }

        // A side that is neither currency nor unit is just a typo, and gets no card.
        switch (byName[fromName], byName[toName]) {
        case (.some, nil):
            guard let to = CalcUnits.byName[toName] else { return nil }
            return (categoryName, to.category.displayName)
        case (nil, .some):
            guard let from = CalcUnits.byName[fromName] else { return nil }
            return (from.category.displayName, categoryName)
        default:
            return nil
        }
    }

    /// Money is written sign-first (`€20`), so swap it back into the `amount currency` order.
    private static func amountFirst(_ tokens: [CalcToken]) -> [CalcToken] {
        guard tokens.count >= 2, case .ident(let name) = tokens[0], byName[name] != nil,
            numberToken(tokens[1])
        else { return tokens }
        var reordered = tokens
        reordered.swapAt(0, 1)
        return reordered
    }

    private static func numberToken(_ token: CalcToken) -> Bool {
        switch token {
        case .number, .compactNumber:
            return true
        default:
            return false
        }
    }

    /// Hand-written because CLDR won't assign a shared noun. docs/features/calculator.md
    private static let contested: [String: [String]] = [
        "USD": ["dollar", "dollars"],
        "CHF": ["franc", "francs"],
        "GBP": ["pound", "pounds"],
        "MXN": ["peso", "pesos"],
        "INR": ["rupee", "rupees"],
        "KES": ["shilling", "shillings"],
        "AED": ["dirham", "dirhams"],
        "KRW": ["won"],
        "RON": ["leu", "lei"],
        "RUB": ["ruble", "rubles"],
        "SAR": ["riyal", "riyals"]
    ]

    /// ISO 4217's own names where CLDR differs; the standard is the source of truth.
    private static let isoNames: [String: [String]] = [
        "CNY": ["rmb", "renminbi"]  // ISO 4217 names CNY "Yuan Renminbi"; CLDR says "Chinese Yuan"
    ]

    /// Codes daily use spells from CLDR's sign, not ISO 4217. docs/features/calculator.md
    private static let signCodes: [String: [String]] = [
        "TWD": ["ntd"]  // CLDR writes TWD "NT$", so Taiwan types the sign's code, not TWD
    ]

    /// Hand-written because no standards body names a coin. docs/features/calculator.md
    static let crypto: [(code: String, name: String, aliases: [String])] = [
        ("ADA", "Cardano", ["cardano"]),
        ("AVAX", "Avalanche", ["avalanche"]),
        ("BCH", "Bitcoin Cash", []),
        ("BNB", "BNB", ["binance"]),
        ("BSV", "Bitcoin SV", []),
        ("BTC", "Bitcoin", ["bitcoin"]),
        ("DASH", "Dash", []),
        ("DOGE", "Dogecoin", ["dogecoin"]),
        ("DOT", "Polkadot", ["polkadot"]),
        ("EOS", "EOS", []),
        ("ETC", "Ethereum Classic", []),
        ("ETH", "Ethereum", ["ethereum", "ether"]),
        ("LTC", "Litecoin", ["litecoin"]),
        ("LUNA", "Terra", ["terra"]),
        ("NEO", "Neo", []),
        ("POL", "Polygon", ["polygon"]),
        ("SHIB", "Shiba Inu", ["shiba"]),
        ("SOL", "Solana", ["solana"]),
        ("TRX", "TRON", ["tron"]),
        ("USDT", "Tether", ["tether"]),
        ("XLM", "Stellar", ["stellar"]),
        ("XMR", "Monero", ["monero"]),
        ("XRP", "XRP", ["ripple"])
    ]

    static let satoshi = CurrencyDef(code: "SATS", name: "Satoshi")

    /// Lookup by lowercased ident, generated data first so the hand-written tables above win.
    static let byName: [String: CurrencyDef] = {
        var defs: [String: CurrencyDef] = [:]
        var table: [String: CurrencyDef] = [:]
        defs.reserveCapacity(CurrencyData.all.count + crypto.count)
        table.reserveCapacity(CurrencyData.all.count + CurrencyData.aliases.count + crypto.count)
        for entry in CurrencyData.all {
            let def = CurrencyDef(code: entry.code, name: entry.name)
            defs[entry.code] = def
            table[entry.code.lowercased()] = def
        }
        for (word, code) in CurrencyData.aliases { table[word] = defs[code] }
        // After the generated nouns, so a ticker beats one: `sol` is Solana, `soles` stays PEN.
        for entry in crypto {
            let def = CurrencyDef(code: entry.code, name: entry.name)
            defs[entry.code] = def
            table[entry.code.lowercased()] = def
            for word in entry.aliases { table[word] = def }
        }
        table[satoshi.code.lowercased()] = satoshi
        for (code, words) in contested {
            guard let def = defs[code] else { continue }
            for word in words { table[word] = def }
        }
        for (code, words) in isoNames {
            guard let def = defs[code] else { continue }
            for word in words { table[word] = def }
        }
        for (code, words) in signCodes {
            guard let def = defs[code] else { continue }
            for word in words { table[word] = def }
        }
        return table
    }()
}
