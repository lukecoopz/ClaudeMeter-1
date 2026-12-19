import Foundation

/// Reads the local Grok CLI OAuth credential written by `grok login`.
protocol GrokAuthRepositoryProtocol: Sendable {
    /// Returns the Bearer access token when a non-expired login exists.
    func loadAccessToken() async throws -> String

    /// Best-effort plan name from the auth file when present.
    func loadPlanHint() async -> String?

    /// Whether a usable Grok login is present on disk.
    func isSignedIn() async -> Bool
}

enum GrokAuthError: LocalizedError, Sendable {
    case authFileMissing
    case noValidCredential
    case tokenExpired
    case readFailed

    var errorDescription: String? {
        switch self {
        case .authFileMissing:
            return "Grok is not signed in. Run `grok login` in Terminal."
        case .noValidCredential:
            return "No usable Grok login found. Run `grok login` in Terminal."
        case .tokenExpired:
            return "Grok login expired. Run `grok login` in Terminal."
        case .readFailed:
            return "Unable to read Grok login from ~/.grok/auth.json"
        }
    }
}
