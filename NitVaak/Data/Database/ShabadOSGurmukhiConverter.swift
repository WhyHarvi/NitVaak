import Foundation

/// Exact Swift port of Shabad OS `gurmukhi-utils` 3.2.2 `toUnicode`.
/// The stable 4.8.7 database stores Gurbani in this legacy ASCII representation.
enum ShabadOSGurmukhiConverter {
    static func toUnicode(_ source: String) -> String {
        let regexReplacements: [(String, String)] = [
            (#"i(.)"#, "$1i"),
            ("®", "R"),
            (#"([iMµyY])([R®H§ÍÏçœ˜†])"#, "$2$1"),
            (#"([MµyY])([uU])"#, "$2$1"),
            (#"`([wWIoOyYR®H§´ÍÏçœ˜†uU])"#, "$1`"),
            (#"i([´Î])"#, "$1i"),
            ("uo", "ou")
        ]

        var result = source
        for (pattern, replacement) in regexReplacements {
            result = result.replacingOccurrences(of: pattern, with: replacement, options: .regularExpression)
        }
        // NSString replacement works over UTF-16 code units, matching JavaScript's
        // String.replace behavior. Swift.String cannot find a Latin base character
        // after an earlier mapping turns its following vowel into a combining mark.
        let mapped = NSMutableString(string: result)
        for (source, replacement) in literalMappings {
            mapped.replaceOccurrences(
                of: source,
                with: replacement,
                options: .literal,
                range: NSRange(location: 0, length: mapped.length)
            )
        }
        return mapped as String
    }

    private static let literalMappings: [(String, String)] = [
        ("ei", "ਇ"), ("au", "ਉ"), ("aU", "ਊ"), ("eI", "ਈ"), ("ey", "ਏ"),
        ("Aw", "ਆ"), ("AY", "ਐ"), ("AO", "ਔ"), ("AW", "ਆਂ"), ("<>", "ੴ"),
        ("ÅÆ", "ੴ"), ("ƒ", "ਨੂੰ"), ("†", "੍ਟ"), ("˜", "੍ਨ"), ("Î", "੍ਯ"),
        ("î", "੍ਯ"), ("ç", "੍ਚ"), ("œ", "੍ਤ"), ("M", "ੰ"), ("H", "੍ਹ"),
        ("§", "੍ਹੂ"), ("i", "ਿ"), ("I", "ੀ"), ("u", "ੁ"), ("U", "ੂ"),
        ("y", "ੇ"), ("Y", "ੈ"), ("N", "ਂ"), ("o", "ੋ"), ("O", "ੌ"),
        ("R", "੍ਰ"), ("W", "ਾਂ"), ("w", "ਾ"), ("®", "੍ਰ"), ("´", "ੵ"),
        ("Ï", "ੵ"), ("µ", "ੰ"), ("μ", "ੰ"), ("@", "ੑ"), ("`", "ੱ"),
        ("~", "ੱ"), ("Í", "੍ਵ"), ("Ú", "ਃ"), ("ü", "ੁ"), ("|", "ਙ"),
        ("¨", "ੂ"), ("Ø", ""), ("ˆ", "ਂ"), ("¤", "ੱ"), ("a", "ੳ"),
        ("A", "ਅ"), ("b", "ਬ"), ("B", "ਭ"), ("c", "ਚ"), ("C", "ਛ"),
        ("d", "ਦ"), ("D", "ਧ"), ("e", "ੲ"), ("E", "ਓ"), ("f", "ਡ"),
        ("F", "ਢ"), ("g", "ਗ"), ("G", "ਘ"), ("h", "ਹ"), ("j", "ਜ"),
        ("J", "ਝ"), ("k", "ਕ"), ("K", "ਖ"), ("l", "ਲ"), ("L", "ਲ਼"),
        ("m", "ਮ"), ("n", "ਨ"), ("p", "ਪ"), ("P", "ਫ"), ("q", "ਤ"),
        ("Q", "ਥ"), ("r", "ਰ"), ("s", "ਸ"), ("S", "ਸ਼"), ("t", "ਟ"),
        ("T", "ਠ"), ("v", "ਵ"), ("V", "ੜ"), ("x", "ਣ"), ("X", "ਯ"),
        ("z", "ਜ਼"), ("Z", "ਗ਼"), ("1", "੧"), ("2", "੨"), ("3", "੩"),
        ("4", "੪"), ("5", "੫"), ("6", "੬"), ("^", "ਖ਼"), ("7", "੭"),
        ("&", "ਫ਼"), ("8", "੮"), ("9", "੯"), ("0", "੦"), ("[", "।"),
        ("]", "॥"), ("Ò", "॥"), ("\\", "ਞ"), ("ï", "ਯ"), ("Ç", "☬"),
        ("¡", "ੴ"), ("æ", "਼"), ("‚", "❁")
    ]
}
