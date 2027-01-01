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

    public var iconResourceName: String {
        switch self {
        case .monkeyTools: return "MonkeyTools"
        case .pliwPad: return "PliwPad"
        case .pliwFace: return "PliwFace"
        case .pliwMix: return "PliwMix"
        case .pliwNotch: return "PliwNotch"
        }
    }

    public func title(lang: SuiteLanguage) -> String {
        switch self {
        case .monkeyTools: return "Monkey Tools"
        case .pliwPad: return "Pliw Pad"
        case .pliwFace: return "Pliw Face"
        case .pliwMix: return "Pliw Mix"
        case .pliwNotch: return "Pliw Shelf"
        }
    }

    public func subtitle(lang: SuiteLanguage) -> String {
        switch (self, lang) {
        case (.monkeyTools, .th): return "คลิปบอร์ด แปลภาษา อีโมจิ"
        case (.monkeyTools, .en): return "Clipboard, translate, emoji"
        case (.pliwPad, .th): return "แทร็กแพด คลิกกลาง"
        case (.pliwPad, .en): return "Trackpad & middle-click"
        case (.pliwFace, .th): return "สแกนหน้าปลดล็อก"
        case (.pliwFace, .en): return "Face unlock"
        case (.pliwMix, .th): return "เสียงแยกแอป"
        case (.pliwMix, .en): return "App volume"
        case (.pliwNotch, .th): return "พักไฟล์ & Finder"
        case (.pliwNotch, .en): return "Shelf & Finder"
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
