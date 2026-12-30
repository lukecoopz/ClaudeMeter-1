import Foundation

protocol GrokUsageServiceProtocol: Sendable {
    func fetchUsage() async throws -> GrokUsageData
    func fetchBotUsage() async throws -> UsageLimit
}

enum GrokUsageError: LocalizedError, Sendable {
    case notSignedIn(GrokAuthError)
    case authenticationFailed
    case invalidURL
    case invalidResponse
    case decodingFailed
    case httpError(statusCode: Int)
    case networkUnavailable

    var errorDescription: String? {
        switch self {
        case .notSignedIn(let authError):
            return authError.localizedDescription
        case .authenticationFailed:
            return "Grok authentication failed. Run `grok login` in Terminal."
        case .invalidURL:
            return "Invalid Grok usage endpoint URL."
        case .invalidResponse:
            return "Grok returned an invalid usage response."
        case .decodingFailed:
            return "Unable to parse Grok usage data."
        case .httpError(let statusCode):
            return "Grok usage request failed (status \(statusCode))."
        case .networkUnavailable:
            return "No internet connection while fetching Grok usage."
        }
    }
}
