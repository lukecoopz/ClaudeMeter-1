import Foundation

/// Grok usage meters matching the web dashboard layout.
struct GrokUsageData: Equatable, Sendable {
    /// "Grok Models" pool (auto / first-party models).
    let grokModels: UsageLimit

    /// "Other Models" pool (third-party / API named models).
    let otherModels: UsageLimit

    /// Plan label from the account (e.g. "Pro").
    let planName: String?

    /// Optional price label (e.g. "$16/mo") when known.
    let planPriceLabel: String?

    /// Billing cycle end / renew date.
    let renewsAt: Date

    /// Overall included usage percent when provided by the API.
    let totalPercentUsed: Double?

    /// When this snapshot was fetched.
    let lastUpdated: Date

    /// Primary meter for the menu bar icon (prefer Grok Models).
    var primaryUsage: UsageLimit { grokModels }
}

extension GrokUsageData {
    /// Known Grok/Cursor Build plan list prices for dashboard-style headers.
    static func priceLabel(forPlan planName: String?) -> String? {
        guard let planName else { return nil }
        switch planName.lowercased() {
        case "hobby", "free":
            return "$0/mo"
        case "pro":
            return "$16/mo"
        case "pro+", "proplus", "pro_plus":
            return "$60/mo"
        case "ultra":
            return "$160/mo"
        default:
            return nil
        }
    }
}
