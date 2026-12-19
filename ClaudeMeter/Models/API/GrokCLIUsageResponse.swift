import Foundation

/// Output of `grok usage --json` (works with Cursor-session logins).
struct GrokCLIUsageResponse: Decodable, Sendable {
    let status: String
    let plan: String?
    let period: String?
    let usedPercent: Double
    let resetsAt: String?
}
