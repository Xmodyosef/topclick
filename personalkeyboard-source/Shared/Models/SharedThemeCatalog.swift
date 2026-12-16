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
        .init(id: "light", title: "لؤلؤي", red: 0.910, green: 0.933, blue: 0.953, dark: false, legacy: false, bg: "C9D5DE", bgEnd: "DBE0EB", keyTop: "F5F8F9", text: "122D3F", accent: "097990", border: "5995C0"),
        .init(id: "dark", title: "فحمي", red: 0.110, green: 0.165, blue: 0.290, dark: true, legacy: false, bg: "0D1321", bgEnd: "141734", keyTop: "253B6F", text: "F1F3F8", accent: "6464F7", border: "97ABD8"),
        .init(id: "obsidian", title: "زجاج ليلي", red: 0.145, green: 0.175, blue: 0.255, dark: true, legacy: false),
        .init(id: "glass", title: "منشور", red: 0.867, green: 0.835, blue: 0.925, dark: false, legacy: false, bg: "C2B6D8", bgEnd: "D9C8E5", keyTop: "ECE8F3", text: "23123F", accent: "730990", border: "7E59C0"),
        .init(id: "ocean", title: "محيط", red: 0.055, green: 0.298, blue: 0.384, dark: true, legacy: false, bg: "0A252E", bgEnd: "0C2B45", keyTop: "106D8E", text: "F1F6F8", accent: "64F7C8", border: "97C7D8"),
        .init(id: "cobalt", title: "كوبالت", red: 0.051, green: 0.165, blue: 0.467, dark: true, legacy: false, bg: "0D1B3F", bgEnd: "0F1457", keyTop: "0D36A5", text: "F1F3F8", accent: "64D5F7", border: "97A9D8"),
        .init(id: "violet", title: "بنفسج", red: 0.231, green: 0.082, blue: 0.396, dark: true, legacy: false, bg: "200C37", bgEnd: "38104C", keyTop: "50198F", text: "F5F1F8", accent: "F764EF", border: "B597D8"),
        .init(id: "orchid", title: "أوركيد", red: 0.443, green: 0.078, blue: 0.259, dark: true, legacy: false, bg: "3F0D26", bgEnd: "570F25", keyTop: "9C1659", text: "F8F1F5", accent: "F764EB", border: "D897B8"),
        .init(id: "hailey", title: "دم", red: 0.376, green: 0.063, blue: 0.102, dark: true, legacy: false, bg: "2E0A0F", bgEnd: "45100C", keyTop: "8C1222", text: "F8F1F2", accent: "F77C64", border: "D897A0"),
        .init(id: "ember", title: "جمر", red: 0.443, green: 0.200, blue: 0.035, dark: true, legacy: false, bg: "371D0C", bgEnd: "4E340E", keyTop: "A04508", text: "F8F4F1", accent: "F7D564", border: "D8B197"),
        .init(id: "forest", title: "غابة", red: 0.078, green: 0.322, blue: 0.192, dark: true, legacy: false, bg: "092516", bgEnd: "0E392B", keyTop: "1A7A47", text: "F1F8F5", accent: "64F764", border: "97D8B5"),
        .init(id: "matrix", title: "ماتريكس", red: 0.020, green: 0.239, blue: 0.075, dark: true, legacy: false, bg: "041509", bgEnd: "051E11", keyTop: "066B1F", text: "F1F8F3", accent: "64F789", border: "97D8A8"),
        .init(id: "nord", title: "نورد", red: 0.800, green: 0.839, blue: 0.878, dark: false, legacy: false, bg: "B0BDC9", bgEnd: "C0C7D8", keyTop: "DEE3E8", text: "12293F", accent: "098590", border: "598CC0"),
        .init(id: "morning", title: "صباح هادئ", red: 0.925, green: 0.878, blue: 0.796, dark: false, legacy: false, bg: "D8C8AC", bgEnd: "E4DFBE", keyTop: "F0EAE0", text: "3F2F12", accent: "903609", border: "C09A59"),
        .init(id: "evening", title: "مساء مخملي", red: 0.090, green: 0.098, blue: 0.310, dark: true, legacy: false, bg: "0A0B24", bgEnd: "171037", keyTop: "1E2176", text: "F1F1F8", accent: "F7D264", border: "979AD8"),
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
        .init(id: "e4", title: "حبر", red: 0.110, green: 0.153, blue: 0.251, dark: true, legacy: false, bg: "0B0F19", bgEnd: "12152B", keyTop: "263864", text: "F1F3F8", accent: "F79A64", border: "97ABD8"),
        .init(id: "e5", title: "برقوق", red: 0.267, green: 0.098, blue: 0.341, dark: true, legacy: false, bg: "220D2B", bgEnd: "3B123F", keyTop: "62207E", text: "F6F1F8", accent: "646BF7", border: "C497D8"),
        .init(id: "e6", title: "نبيذ", red: 0.365, green: 0.078, blue: 0.180, dark: true, legacy: false, bg: "2E0A17", bgEnd: "430E17", keyTop: "861840", text: "F8F1F4", accent: "F76B64", border: "D897AF"),
        .init(id: "e7", title: "غابة", red: 0.122, green: 0.361, blue: 0.278, dark: true, legacy: false, bg: "12362A", bgEnd: "184942", keyTop: "297A5F", text: "F8FCFB", accent: "64A1F7", border: "97D8C2"),
        .init(id: "e8", title: "زمرد", red: 0.059, green: 0.322, blue: 0.271, dark: true, legacy: false, bg: "082620", bgEnd: "0B3D3D", keyTop: "157562", text: "F8FCFB", accent: "64F790", border: "97D8CB"),
        .init(id: "e9", title: "محيط", red: 0.059, green: 0.224, blue: 0.341, dark: true, legacy: false, bg: "081926", bgEnd: "0B1E3D", keyTop: "125381", text: "F1F5F8", accent: "64F7D2", border: "97BDD8"),
        .init(id: "e10", title: "كوبالت ليلي", red: 0.094, green: 0.094, blue: 0.545, dark: true, legacy: false, bg: "131358", bgEnd: "261471", keyTop: "1A1AB7", text: "F1F1F8", accent: "64EBF7", border: "9797D8"),
        .init(id: "e11", title: "جمر ليلي", red: 0.384, green: 0.153, blue: 0.055, dark: true, legacy: false, bg: "2E150A", bgEnd: "45290C", keyTop: "8E3610", text: "F8F3F1", accent: "F7D564", border: "D8AB97"),
        .init(id: "e12", title: "نحاس", red: 0.427, green: 0.247, blue: 0.090, dark: true, legacy: false, bg: "3F250D", bgEnd: "543E12", keyTop: "98551B", text: "F8F5F1", accent: "F77C64", border: "D8B597"),
        .init(id: "e13", title: "بنفسج ليلي", red: 0.200, green: 0.094, blue: 0.384, dark: true, legacy: false, bg: "1C0D35", bgEnd: "321249", keyTop: "461D8B", text: "F4F1F8", accent: "F764F2", border: "AF97D8"),
        .init(id: "e14", title: "أوركيد ليلي", red: 0.396, green: 0.082, blue: 0.302, dark: true, legacy: false, bg: "370C2A", bgEnd: "4C102E", keyTop: "8F196C", text: "F8F1F6", accent: "D964F7", border: "D897C4"),
        .init(id: "e15", title: "رماد", red: 0.180, green: 0.231, blue: 0.298, dark: true, legacy: false, bg: "192029", bgEnd: "222739", keyTop: "3B506D", text: "F1F4F8", accent: "F7A164", border: "97B2D8"),
        .init(id: "e16", title: "دخان", red: 0.176, green: 0.176, blue: 0.224, dark: true, legacy: false, bg: "14141A", bgEnd: "211F28", keyTop: "3D3D57", text: "F1F1F8", accent: "C6F764", border: "9797D8"),
        .init(id: "e17", title: "قهوة", red: 0.310, green: 0.184, blue: 0.090, dark: true, legacy: false, bg: "24150A", bgEnd: "372910", keyTop: "76441E", text: "F8F4F1", accent: "F7D564", border: "D8B397"),
        .init(id: "e18", title: "صحراء", red: 0.384, green: 0.259, blue: 0.094, dark: true, legacy: false, bg: "35240D", bgEnd: "493D12", keyTop: "8B5B1D", text: "F8F5F1", accent: "F78164", border: "D8BC97"),
        .init(id: "e19", title: "ملكي", red: 0.149, green: 0.071, blue: 0.329, dark: true, legacy: false, bg: "110826", bgEnd: "240C3B", keyTop: "35167E", text: "F3F1F8", accent: "F7D964", border: "AB97D8"),
        .init(id: "e20", title: "فجر", red: 0.341, green: 0.098, blue: 0.149, dark: true, legacy: false, bg: "2B0D13", bgEnd: "3F1212", keyTop: "7E2033", text: "F8F1F3", accent: "F79C64", border: "D897A4"),
        .init(id: "aurora", title: "شفق", red: 0.059, green: 0.322, blue: 0.314, dark: true, legacy: false, bg: "072221", bgEnd: "0A3138", keyTop: "127D79", text: "F1F8F8", accent: "B564F7", border: "97D8D6"),
        .init(id: "lavender", title: "لافندر", red: 0.227, green: 0.122, blue: 0.478, dark: true, legacy: false, bg: "25134E", bgEnd: "3D1862", keyTop: "4A23A4", text: "F3F1F8", accent: "64BFF7", border: "AB97D8"),
        .init(id: "sunset", title: "غروب", red: 0.506, green: 0.118, blue: 0.055, dark: true, legacy: false, bg: "48170F", bgEnd: "5F2B11", keyTop: "AF240E", text: "F8F2F1", accent: "F7D564", border: "D8A097"),
        .init(id: "mint", title: "نعناع ليلي", red: 0.075, green: 0.345, blue: 0.278, dark: true, legacy: false, bg: "0A2E25", bgEnd: "0E4341", keyTop: "1A7A62", text: "F8FCFB", accent: "64F77C", border: "97D8C8"),
        .init(id: "rose", title: "وردي", red: 0.475, green: 0.082, blue: 0.239, dark: true, legacy: false, bg: "480F26", bgEnd: "5F1121", keyTop: "A51850", text: "F8F1F4", accent: "F764E3", border: "D897B1"),
        .init(id: "mono", title: "أحادي", red: 0.239, green: 0.255, blue: 0.282, dark: true, legacy: false, bg: "232529", bgEnd: "2F3037", keyTop: "4E5565", text: "F1F4F8", accent: "F7DE64", border: "97ADD8"),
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
