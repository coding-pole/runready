/// An external entry point into the app. Every `-route <name>` launch argument becomes one and goes through
/// `AppRouter.apply` (architecture D-13).
enum DeepLink: String, Hashable, Codable {
    case onboarding
    case today
    case week

    /// The link named by `-route <name>`, or `nil` when the argument is absent or unknown.
    init?(arguments: [String]) {
        guard let index = arguments.firstIndex(of: "-route"), arguments.indices.contains(index + 1),
            let link = DeepLink(rawValue: arguments[index + 1])
        else { return nil }
        self = link
    }
}
