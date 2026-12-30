import Foundation
import Combine

public final class SuiteConfig: ObservableObject {
    private let defaults: UserDefaults
    private let enabledKey = "pliwSuite.enabledFeatures"
    private let languageKey = "pliwSuite.language"

    @Published public var enabledFeatures: Set<PliwFeatureID> {
        didSet {
            let raw = enabledFeatures.map(\.rawValue).sorted()
            defaults.set(raw, forKey: enabledKey)
        }
    }

    @Published public var language: SuiteLanguage {
        didSet {
            defaults.set(language.rawValue, forKey: languageKey)
        }
    }

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults

        if let stored = defaults.stringArray(forKey: enabledKey) {
            self.enabledFeatures = Set(stored.compactMap(PliwFeatureID.init(rawValue:)))
        } else {
            self.enabledFeatures = []
        }

        if let rawLang = defaults.string(forKey: languageKey),
           let parsed = SuiteLanguage(rawValue: rawLang) {
            self.language = parsed
        } else {
            let preferred = Locale.preferredLanguages.first ?? "en"
            self.language = preferred.hasPrefix("th") ? .th : .en
        }
    }

    public func isEnabled(_ feature: PliwFeatureID) -> Bool {
        enabledFeatures.contains(feature)
    }

    public func setEnabled(_ feature: PliwFeatureID, _ enabled: Bool) {
        if enabled {
            enabledFeatures.insert(feature)
        } else {
            enabledFeatures.remove(feature)
        }
    }
}

public enum SuiteL10n {
    public static func t(_ th: String, _ en: String, lang: SuiteLanguage) -> String {
        lang == .th ? th : en
    }
}
