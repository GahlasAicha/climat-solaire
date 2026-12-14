
import Foundation

enum AppConfig {
    static var firmsKey: String {
        let v = Bundle.main.object(forInfoDictionaryKey: "FIRMS_MAP_KEY") as? String ?? ""
        return v.hasPrefix("$(") ? "" : v
    }
}
