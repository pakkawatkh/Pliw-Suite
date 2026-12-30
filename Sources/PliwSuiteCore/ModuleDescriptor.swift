import Foundation

public enum PliwFeatureID: String, CaseIterable, Identifiable, Codable, Sendable {
    case monkeyTools = "monkey-tools"
    case pliwPad = "pliw-pad"
    case pliwFace = "pliw-face"
    case pliwMix = "pliw-mix"
    case pliwNotch = "pliw-notch"

    public var id: String { rawValue }

    public var iconName: String {
        switch self {
        case .monkeyTools: return "doc.on.clipboard"
        case .pliwPad: return "computermouse.fill"
        case .pliwFace: return "faceid"
        case .pliwMix: return "slider.horizontal.3"
        case .pliwNotch: return "macbook"
        }
    }

    public func title(lang: SuiteLanguage) -> String {
        switch self {
        case .monkeyTools: return "Monkey Tools"
        case .pliwPad: return "Pliw Pad"
        case .pliwFace: return "Pliw Face"
        case .pliwMix: return "Pliw Mix"
        case .pliwNotch: return "Pliw Notch"
        }
    }

    public func subtitle(lang: SuiteLanguage) -> String {
        switch (self, lang) {
        case (.monkeyTools, .th): return "ประวัติคลิปบอร์ด, แปลภาษา และอีโมจิ"
        case (.monkeyTools, .en): return "Clipboard history, translator & emoji"
        case (.pliwPad, .th): return "ขอบ Trackpad, คลิกกลาง & Autoscroll"
        case (.pliwPad, .en): return "Trackpad edge sliders, middle-click & autoscroll"
        case (.pliwFace, .th): return "ปลดล็อก Mac ด้วยใบหน้าแบบออฟไลน์"
        case (.pliwFace, .en): return "On-device face unlock"
        case (.pliwMix, .th): return "ปรับระดับเสียงแยกแต่ละแอป"
        case (.pliwMix, .en): return "Per-app audio volume mixer"
        case (.pliwNotch, .th): return "Finder ด่วน, ถาดพักไฟล์ & AirDrop บน Notch"
        case (.pliwNotch, .en): return "Notch express Finder, file shelf & AirDrop"
        }
    }
}

public enum SuiteLanguage: String, CaseIterable, Codable, Sendable {
    case th
    case en

    public var label: String {
        switch self {
        case .th: return "ไทย"
        case .en: return "EN"
        }
    }
}
