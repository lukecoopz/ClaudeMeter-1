import Foundation
import os

/// Fetches Grok Build usage from the CLI billing proxy using the local `grok login` token.
actor GrokUsageService: GrokUsageServiceProtocol {
    private static let logger = Logger(subsystem: "com.claudemeter", category: "GrokUsageService")
    private static let billingBaseURL = "https://cli-chat-proxy.grok.com/v1/billing"

    private let authRepository: GrokAuthRepository
    private let session: URLSession

    init(
        authRepository: GrokAuthRepository = GrokAuthRepository(),
        session: URLSession = .shared
    ) {
        self.authRepository = authRepository
        self.session = session
    }

    func fetchUsage() async throws -> GrokUsageData {
        let token: String
        do {
            token = try await authRepository.loadAccessToken()
        } catch let error as GrokAuthError {
            throw GrokUsageError.notSignedIn(error)
        }

        let clientVersion = await authRepository.clientVersionHint()

        async let weeklyTask = fetchCreditsBilling(token: token, clientVersion: clientVersion)
        async let monthlyTask = fetchMonthlyBilling(token: token, clientVersion: clientVersion)

        let weeklyResponse = try await weeklyTask
        let monthlyResponse = try? await monthlyTask

        let weeklyUsage = try mapWeeklyUsage(from: weeklyResponse)
        let monthlyUsage = monthlyResponse.flatMap { mapMonthlyUsage(from: $0) }

        return GrokUsageData(
            weeklyUsage: weeklyUsage,
            monthlyUsage: monthlyUsage,
            lastUpdated: Date()
        )
    }

    private func fetchCreditsBilling(token: String, clientVersion: String) async throws -> GrokCreditsBillingResponse {
        let url = URL(string: "\(Self.billingBaseURL)?format=credits")!
        return try await request(url: url, token: token, clientVersion: clientVersion)
    }

    private func fetchMonthlyBilling(token: String, clientVersion: String) async throws -> GrokMonthlyBillingResponse {
        let url = URL(string: Self.billingBaseURL)!
        return try await request(url: url, token: token, clientVersion: clientVersion)
    }

    private func request<T: Decodable>(url: URL, token: String, clientVersion: String) async throws -> T {
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("xai-grok-cli", forHTTPHeaderField: "x-xai-token-auth")
        request.setValue(clientVersion, forHTTPHeaderField: "x-grok-client-version")
        request.setValue("grok-build", forHTTPHeaderField: "x-grok-client-surface")

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            Self.logger.error("Grok billing request failed: \(error.localizedDescription)")
            throw GrokUsageError.networkUnavailable
        }

        guard let httpResponse = response as? HTTPURLResponse else {
            throw GrokUsageError.invalidResponse
        }

        switch httpResponse.statusCode {
        case 200...299:
            break
        case 401, 403:
            throw GrokUsageError.authenticationFailed
        default:
            throw GrokUsageError.httpError(statusCode: httpResponse.statusCode)
        }

        do {
            return try JSONDecoder().decode(T.self, from: data)
        } catch {
            Self.logger.error("Failed to decode Grok billing response: \(error.localizedDescription)")
            throw GrokUsageError.decodingFailed
        }
    }

    private func mapWeeklyUsage(from response: GrokCreditsBillingResponse) throws -> UsageLimit {
        let utilization = max(0, response.config.creditUsagePercent ?? 0)
        let resetRaw = response.config.currentPeriod?.end ?? response.config.billingPeriodEnd
        let resetAt = parseDate(resetRaw) ?? Date().addingTimeInterval(Constants.Pacing.weeklyWindow)
        return UsageLimit(utilization: utilization, resetAt: resetAt)
    }

    private func mapMonthlyUsage(from response: GrokMonthlyBillingResponse) -> UsageLimit? {
        guard let limit = response.config.monthlyLimit?.val, limit > 0 else {
            return nil
        }
        let used = max(0, response.config.used?.val ?? 0)
        let utilization = min(100, (used / limit) * 100)
        let resetAt = parseDate(response.config.billingPeriodEnd)
            ?? Date().addingTimeInterval(Constants.Pacing.monthlyWindow)
        return UsageLimit(utilization: utilization, resetAt: resetAt)
    }

    private func parseDate(_ rawValue: String?) -> Date? {
        guard let rawValue else { return nil }

        let fractional = ISO8601DateFormatter()
        fractional.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let date = fractional.date(from: rawValue) {
            return date
        }

        let whole = ISO8601DateFormatter()
        whole.formatOptions = [.withInternetDateTime]
        return whole.date(from: rawValue)
    }
}
