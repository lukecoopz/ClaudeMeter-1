import Foundation

/// Response for `GET /v1/billing?format=credits` (weekly pool).
struct GrokCreditsBillingResponse: Decodable, Sendable {
    let config: CreditsConfig

    struct CreditsConfig: Decodable, Sendable {
        let creditUsagePercent: Double?
        let currentPeriod: CurrentPeriod?
        let billingPeriodEnd: String?

        enum CodingKeys: String, CodingKey {
            case creditUsagePercent
            case currentPeriod
            case billingPeriodEnd
        }
    }

    struct CurrentPeriod: Decodable, Sendable {
        let type: String?
        let start: String?
        let end: String?
    }
}

/// Response for `GET /v1/billing` (monthly allowance in USD cents).
struct GrokMonthlyBillingResponse: Decodable, Sendable {
    let config: MonthlyConfig

    struct MonthlyConfig: Decodable, Sendable {
        let monthlyLimit: CentValue?
        let used: CentValue?
        let billingPeriodStart: String?
        let billingPeriodEnd: String?
    }

    struct CentValue: Decodable, Sendable {
        let val: Double?
    }
}
