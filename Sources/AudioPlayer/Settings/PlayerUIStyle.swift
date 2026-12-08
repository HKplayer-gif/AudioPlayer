import Foundation

enum PlayerUIStyle: String, Codable, CaseIterable, Hashable {
    case classic
    case vinyl

    var displayName: String {
        rawValue.capitalized
    }
}
