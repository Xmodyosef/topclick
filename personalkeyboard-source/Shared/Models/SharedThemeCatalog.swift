import Foundation

/// Single theme table for the container app and the keyboard extension.
/// Paint formulas stay in NaqraPalette; this file is only id, name, RGB, legacy.
struct SharedThemeSpec {
    let id: String
    let title: String
    let red: Double
    let green: Double
    let blue: Double
    let dark: Bool
    let legacy: Bool
    // Full real palette (hex RRGGBB) for non-legacy themes; nil = legacy/auto/custom.
    // red/green/blue above always mirror the key color for swatches.
    var bg: String? = nil
    var bgEnd: String? = nil
    var keyTop: String? = nil
    var text: String? = nil
    var accent: String? = nil
    var border: String? = nil
}

enum SharedThemeCatalog {
    static let specs: [SharedThemeSpec] = [
        .init(id: "auto", title: "يتبدّل مع الوقت", red: 0.16, green: 0.18, blue: 0.23, dark: true, legacy: false),
        .init(id: "light", title: "لؤلؤي", red: 0.484, green: 0.722, blue: 0.930, dark: false, legacy: false, bg: "5790C2", bgEnd: "7393DE", keyTop: "B1DAFC", text: "0F2C45", accent: "075E70", border: "376E9E"),
        .init(id: "dark", title: "فحمي", red: 0.083, green: 0.198, blue: 0.460, dark: true, legacy: false, bg: "0B1426", bgEnd: "161840", keyTop: "274996", text: "B2CAFF", accent: "7373FF", border: "81A1EB"),
        .init(id: "obsidian", title: "زجاج ليلي", red: 0.145, green: 0.175, blue: 0.255, dark: true, legacy: false),
        .init(id: "glass", title: "منشور", red: 0.642, green: 0.484, blue: 0.930, dark: false, legacy: false, bg: "7D57C2", bgEnd: "B373DE", keyTop: "CCB1FC", text: "220F45", accent: "5A0770", border: "5C379E"),
        .init(id: "ocean", title: "محيط", red: 0.054, green: 0.291, blue: 0.375, dark: true, legacy: false, bg: "051E26", bgEnd: "092340", keyTop: "1D6781", text: "B2EBFF", accent: "2EFFBC", border: "81CFEB"),
        .init(id: "cobalt", title: "كوبالت", red: 0.059, green: 0.191, blue: 0.540, dark: true, legacy: false, bg: "040E26", bgEnd: "070740", keyTop: "2046AB", text: "B2C7FF", accent: "2ECFFF", border: "819EEB"),
        .init(id: "violet", title: "بنفسج", red: 0.281, green: 0.089, blue: 0.494, dark: true, legacy: false, bg: "160826", bgEnd: "330D40", keyTop: "61299F", text: "D7B2FF", accent: "FF2EF4", border: "B381EB"),
        .init(id: "orchid", title: "أوركيد", red: 0.420, green: 0.074, blue: 0.246, dark: true, legacy: false, bg: "260716", bgEnd: "400B17", keyTop: "8C2458", text: "FFB2D8", accent: "FF2EEE", border: "EB81B5"),
        .init(id: "hailey", title: "دم", red: 0.443, green: 0.074, blue: 0.120, dark: true, legacy: false, bg: "26060A", bgEnd: "40120B", keyTop: "922432", text: "FFB2BC", accent: "FF502E", border: "EB818E"),
        .init(id: "ember", title: "جمر", red: 0.420, green: 0.190, blue: 0.033, dark: true, legacy: false, bg: "261103", bgEnd: "402D05", keyTop: "8C4616", text: "FFD1B2", accent: "FFCF2E", border: "EBAC81"),
        .init(id: "forest", title: "غابة", red: 0.057, green: 0.319, blue: 0.180, dark: true, legacy: false, bg: "092617", bgEnd: "0F4033", keyTop: "1E7345", text: "B2FFD6", accent: "2EFF2E", border: "81EBB2"),
        .init(id: "matrix", title: "ماتريكس", red: 0.025, green: 0.300, blue: 0.094, dark: true, legacy: false, bg: "03260C", bgEnd: "054024", keyTop: "126E29", text: "85FFA3", accent: "2EFF63", border: "81EB9C"),
        .init(id: "nord", title: "نورد", red: 0.554, green: 0.697, blue: 0.840, dark: false, legacy: false, bg: "578DC2", bgEnd: "738FDE", keyTop: "C7E2FC", text: "0F2A45", accent: "076870", border: "376B9E"),
        .init(id: "morning", title: "صباح هادئ", red: 0.930, green: 0.767, blue: 0.484, dark: false, legacy: false, bg: "C29B57", bgEnd: "DED173", keyTop: "FCE1B1", text: "45310F", accent: "702A07", border: "9E7937"),
        .init(id: "evening", title: "مساء مخملي", red: 0.086, green: 0.101, blue: 0.480, dark: true, legacy: false, bg: "0B0C26", bgEnd: "1D1340", keyTop: "282D9C", text: "B2B5FF", accent: "FFCA2E", border: "8185EB"),
        .init(id: "m1", title: "رملي", red: 0.93, green: 0.86, blue: 0.72, dark: false, legacy: true),
        .init(id: "m2", title: "قش", red: 0.9, green: 0.82, blue: 0.62, dark: false, legacy: true),
        .init(id: "m3", title: "خوخ", red: 0.96, green: 0.78, blue: 0.68, dark: false, legacy: true),
        .init(id: "m4", title: "مشمش", red: 0.96, green: 0.72, blue: 0.48, dark: false, legacy: true),
        .init(id: "m5", title: "عاج", red: 0.95, green: 0.92, blue: 0.84, dark: false, legacy: true),
        .init(id: "m6", title: "حليب", red: 0.96, green: 0.94, blue: 0.9, dark: false, legacy: true),
        .init(id: "m7", title: "نعناع", red: 0.74, green: 0.9, blue: 0.82, dark: false, legacy: true),
        .init(id: "m8", title: "مريمية", red: 0.7, green: 0.8, blue: 0.72, dark: false, legacy: true),
        .init(id: "m9", title: "سماء", red: 0.7, green: 0.84, blue: 0.94, dark: false, legacy: true),
        .init(id: "m10", title: "بحيرة", red: 0.55, green: 0.78, blue: 0.86, dark: false, legacy: true),
        .init(id: "m11", title: "لافندر", red: 0.82, green: 0.76, blue: 0.9, dark: false, legacy: true),
        .init(id: "m12", title: "ورد", red: 0.94, green: 0.74, blue: 0.8, dark: false, legacy: true),
        .init(id: "m13", title: "ذهب", red: 0.9, green: 0.76, blue: 0.4, dark: false, legacy: true),
        .init(id: "m14", title: "عسل", red: 0.88, green: 0.68, blue: 0.36, dark: false, legacy: true),
        .init(id: "m15", title: "زيتون", red: 0.62, green: 0.66, blue: 0.4, dark: false, legacy: true),
        .init(id: "m16", title: "طين", red: 0.72, green: 0.52, blue: 0.4, dark: false, legacy: true),
        .init(id: "m17", title: "ورق", red: 0.78, green: 0.84, blue: 0.72, dark: false, legacy: true),
        .init(id: "m18", title: "ضباب", red: 0.82, green: 0.84, blue: 0.86, dark: false, legacy: true),
        .init(id: "m19", title: "مرجان", red: 0.92, green: 0.55, blue: 0.5, dark: false, legacy: true),
        .init(id: "m20", title: "فستق", red: 0.7, green: 0.82, blue: 0.58, dark: false, legacy: true),
        .init(id: "e1", title: "فحم", red: 0.12, green: 0.12, blue: 0.13, dark: true, legacy: true),
        .init(id: "e2", title: "كحلي", red: 0.08, green: 0.12, blue: 0.22, dark: true, legacy: true),
        .init(id: "e3", title: "ليل", red: 0.07, green: 0.09, blue: 0.16, dark: true, legacy: true),
        .init(id: "e4", title: "حبر", red: 0.073, green: 0.174, blue: 0.405, dark: true, legacy: false, bg: "0B1426", bgEnd: "161840", keyTop: "234288", text: "B2CAFF", accent: "FF7B2E", border: "81A1EB"),
        .init(id: "e5", title: "برقوق", red: 0.337, green: 0.081, blue: 0.449, dark: true, legacy: false, bg: "1E0B26", bgEnd: "3E1240", keyTop: "722694", text: "E8B2FF", accent: "7379FF", border: "CA81EB"),
        .init(id: "e6", title: "نبيذ", red: 0.371, green: 0.067, blue: 0.175, dark: true, legacy: false, bg: "260813", bgEnd: "400E12", keyTop: "802143", text: "FFB2CE", accent: "FF382E", border: "EB81A7"),
        .init(id: "e7", title: "غابة", red: 0.048, green: 0.265, blue: 0.189, dark: true, legacy: false, bg: "0B261D", bgEnd: "16403C", keyTop: "1A654B", text: "B2FFE4", accent: "73ADFF", border: "81EBC6"),
        .init(id: "e8", title: "زمرد", red: 0.057, green: 0.319, blue: 0.268, dark: true, legacy: false, bg: "072620", bgEnd: "0C3C40", keyTop: "1E7362", text: "B2FFF0", accent: "2EFF6C", border: "81EBD6"),
        .init(id: "e9", title: "محيط", red: 0.058, green: 0.219, blue: 0.334, dark: true, legacy: false, bg: "071926", bgEnd: "0B1C40", keyTop: "1E5276", text: "B2DFFF", accent: "2EFFCA", border: "81BFEB"),
        .init(id: "e10", title: "كوبالت ليلي", red: 0.100, green: 0.100, blue: 0.580, dark: true, legacy: false, bg: "070726", bgEnd: "190B40", keyTop: "2E2EB5", text: "B2B2FF", accent: "2EEEFF", border: "8181EB"),
        .init(id: "e11", title: "جمر ليلي", red: 0.360, green: 0.144, blue: 0.052, dark: true, legacy: false, bg: "260F05", bgEnd: "402809", keyTop: "7D391C", text: "FFC9B2", accent: "FFCF2E", border: "EBA081"),
        .init(id: "e12", title: "نحاس", red: 0.380, green: 0.214, blue: 0.068, dark: true, legacy: false, bg: "261608", bgEnd: "40320D", keyTop: "824F22", text: "FFD6B2", accent: "FF502E", border: "EBB281"),
        .init(id: "e13", title: "بنفسج ليلي", red: 0.221, green: 0.083, blue: 0.460, dark: true, legacy: false, bg: "140926", bgEnd: "2E1040", keyTop: "502797", text: "CEB2FF", accent: "FF2EF8", border: "A881EB"),
        .init(id: "e14", title: "أوركيد ليلي", red: 0.414, green: 0.074, blue: 0.312, dark: true, legacy: false, bg: "26081D", bgEnd: "400D23", keyTop: "8B246C", text: "FFB2E8", accent: "D42EFF", border: "EB81CB"),
        .init(id: "e15", title: "رماد", red: 0.050, green: 0.148, blue: 0.277, dark: true, legacy: false, bg: "0B1726", bgEnd: "161D40", keyTop: "1B3C68", text: "B2D4FF", accent: "FF852E", border: "81AFEB"),
        .init(id: "e16", title: "دخان", red: 0.073, green: 0.073, blue: 0.405, dark: true, legacy: false, bg: "0B0B26", bgEnd: "221640", keyTop: "232388", text: "B2B2FF", accent: "B9FF2E", border: "8181EB"),
        .init(id: "e17", title: "قهوة", red: 0.270, green: 0.143, blue: 0.049, dark: true, legacy: false, bg: "26170B", bgEnd: "403213", keyTop: "663B1B", text: "FFD3B2", accent: "FFCF2E", border: "EBAE81"),
        .init(id: "e18", title: "صحراء", red: 0.300, green: 0.194, blue: 0.054, dark: true, legacy: false, bg: "261A09", bgEnd: "403810", keyTop: "6E4B1D", text: "FFDEB2", accent: "FF572E", border: "EBBD81"),
        .init(id: "e19", title: "ملكي", red: 0.171, green: 0.072, blue: 0.400, dark: true, legacy: false, bg: "110826", bgEnd: "2A0E40", keyTop: "412387", text: "CAB2FF", accent: "FFD42E", border: "A181EB"),
        .init(id: "e20", title: "فجر", red: 0.319, green: 0.057, blue: 0.112, dark: true, legacy: false, bg: "260B11", bgEnd: "401512", keyTop: "721E30", text: "FFB2C3", accent: "FF7E2E", border: "EB8197"),
        .init(id: "aurora", title: "شفق", red: 0.048, green: 0.264, blue: 0.258, dark: true, legacy: false, bg: "072625", bgEnd: "0C3340", keyTop: "1A6462", text: "B2FFFD", accent: "C073FF", border: "81EBE7"),
        .init(id: "lavender", title: "لافندر", red: 0.228, green: 0.097, blue: 0.540, dark: true, legacy: false, bg: "120A26", bgEnd: "2B1040", keyTop: "522CAB", text: "C9B2FF", accent: "2EAFFF", border: "A081EB"),
        .init(id: "sunset", title: "غروب", red: 0.440, green: 0.103, blue: 0.048, dark: true, legacy: false, bg: "260904", bgEnd: "401E07", keyTop: "912C1B", text: "FFBDB2", accent: "FFCF2E", border: "EB9081"),
        .init(id: "mint", title: "نعناع ليلي", red: 0.037, green: 0.205, blue: 0.163, dark: true, legacy: false, bg: "08261F", bgEnd: "0E3F40", keyTop: "165546", text: "B2FFEC", accent: "2EFF50", border: "81EBD0"),
        .init(id: "rose", title: "وردي", red: 0.255, green: 0.044, blue: 0.128, dark: true, legacy: false, bg: "260713", bgEnd: "400B12", keyTop: "621936", text: "FFB2D1", accent: "FF2EE3", border: "EB81AB"),
        .init(id: "mono", title: "أحادي", red: 0.194, green: 0.203, blue: 0.220, dark: true, legacy: false, bg: "0B1526", bgEnd: "161B40", keyTop: "565759", text: "B2CFFF", accent: "FFDB2E", border: "81A8EB"),
        .init(id: "custom", title: "مخصص", red: 0.55, green: 0.62, blue: 0.7, dark: true, legacy: false),
    ]

    static func spec(_ id: String) -> SharedThemeSpec? {
        specs.first { $0.id == id }
    }

    static var titles: [String: String] {
        Dictionary(uniqueKeysWithValues: specs.map { ($0.id, $0.title) })
    }

    static let order: [String] = specs.map(\.id)

    /// m1…m20 and e1…e3: exact key RGB, painted with the historical delta.
    static var legacyRGB: [String: (Double, Double, Double, Bool)] {
        var out: [String: (Double, Double, Double, Bool)] = [:]
        for spec in specs where spec.legacy {
            out[spec.id] = (spec.red, spec.green, spec.blue, spec.dark)
        }
        return out
    }
}
