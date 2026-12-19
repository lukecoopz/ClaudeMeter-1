import Foundation

/// Grok Build usage meters fetched from the CLI billing proxy.
struct GrokUsageData: Equatable, Sendable {
    /// Weekly credit pool utilization.
    let weeklyUsage: UsageLimit

    /// Monthly dollar allowance utilization (nil when the account has no monthly limit).
    let monthlyUsage: UsageLimit?

    /// When this snapshot was fetched.
    let lastUpdated: Date
}
