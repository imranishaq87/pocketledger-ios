/// A supported ISO 4217 currency. The table is source code because the number of decimals
/// defines what a stored integer means: entries are never removed or re-scaled.
public struct Currency: Hashable, Sendable {
    public let code: String
    public let fractionDigits: Int

    private init(validCode: String, fractionDigits: Int) {
        code = validCode
        self.fractionDigits = fractionDigits
    }

    /// Trims and uppercases `code` before looking it up.
    public init(code: String) throws(LedgerError) {
        let text = String(code.drop(while: \.isWhitespace).reversed().drop(while: \.isWhitespace).reversed())
        guard let currency = Self.byCode[text.uppercased()] else { throw .invalidCurrency(code) }
        self = currency
    }

    /// Every supported currency, sorted by code.
    public static let supported: [Currency] = byCode.values.sorted { $0.code < $1.code }

    private static let byCode: [String: Currency] = {
        var table: [String: Currency] = [:]
        for (digits, codes) in [(0, zeroDecimals), (2, twoDecimals), (3, threeDecimals)] {
            for code in codes.split(whereSeparator: \.isWhitespace) {
                table[String(code)] = Currency(validCode: String(code), fractionDigits: digits)
            }
        }
        return table
    }()

    private static let zeroDecimals = "BIF CLP DJF GNF ISK JPY KMF KRW PYG RWF UGX VND VUV XAF XOF XPF"

    private static let threeDecimals = "BHD IQD JOD KWD LYD OMR TND"

    private static let twoDecimals = """
        AED AFN ALL AMD AOA ARS AUD AWG AZN BAM BBD BDT BMD BND BOB BRL BSD BTN BWP BYN BZD CAD CDF CHF
        CNY COP CRC CUP CVE CZK DKK DOP DZD EGP ERN ETB EUR FJD FKP GBP GEL GHS GIP GMD GTQ GYD HKD HNL
        HTG HUF IDR ILS INR IRR JMD KES KGS KHR KPW KYD KZT LAK LBP LKR LRD LSL MAD MDL MGA MKD MMK MNT
        MOP MRU MUR MVR MWK MXN MYR MZN NAD NGN NIO NOK NPR NZD PAB PEN PGK PHP PKR PLN QAR RON RSD RUB
        SAR SBD SCR SDG SEK SGD SHP SLE SOS SRD SSP STN SVC SYP SZL THB TJS TMT TOP TRY TTD TWD TZS UAH
        USD UYU UZS VED VES WST XCD XCG YER ZAR ZMW ZWG
        """
}
