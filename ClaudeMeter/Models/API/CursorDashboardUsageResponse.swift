import Foundation

/// `POST api2.cursor.sh/aiserver.v1.DashboardService/GetCurrentPeriodUsage`
struct CursorDashboardUsageResponse: Decodable, Sendable {
    let billingCycleStart: String?
    let billingCycleEnd: String?
    let planUsage: PlanUsage?
    let displayMessage: String?
    let autoModelSelectedDisplayMessage: String?
    let namedModelSelectedDisplayMessage: String?

    struct PlanUsage: Decodable, Sendable {
        let autoPercentUsed: Double?
        let apiPercentUsed: Double?
        let totalPercentUsed: Double?
        let totalSpend: Double?
        let includedSpend: Double?
        let limit: Double?
    }

    func billingCycleEndDate() -> Date? {
        Self.parseEpochMillis(billingCycleEnd)
    }

    func billingCycleStartDate() -> Date? {
        Self.parseEpochMillis(billingCycleStart)
    }

    private static func parseEpochMillis(_ raw: String?) -> Date? {
        guard let raw, let millis = Double(raw) else { return nil }
        return Date(timeIntervalSince1970: millis / 1000)
    }
}

/// `POST api2.cursor.sh/aiserver.v1.DashboardService/GetSandUsageStatus` (Grok Bot weekly usage)
struct GrokBotUsageResponse: Decodable, Sendable {
    let usagePercent: Double?
    let nextResetTimestampUtc: String?
    let usesPooledEnterpriseAllowance: Bool?
}
