import Foundation
import os

/// Fetches Grok / Cursor Build usage.
/// Prefers `grok usage --json` (supports `cursor::session` logins), then falls back
/// to the CLI billing proxy for classic `auth.x.ai` tokens.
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
        do {
            return try await fetchViaCLI()
        } catch {
            Self.logger.debug("grok usage --json failed, trying billing API: \(error.localizedDescription)")
        }

        return try await fetchViaBillingAPI()
    }

    // MARK: - CLI (`grok usage --json`)

    private func fetchViaCLI() async throws -> GrokUsageData {
        guard let executable = resolveGrokExecutable() else {
            throw GrokUsageError.invalidResponse
        }

        let data = try await runGrokUsageJSON(executable: executable)
        let response: GrokCLIUsageResponse
        do {
            response = try JSONDecoder().decode(GrokCLIUsageResponse.self, from: data)
        } catch {
            Self.logger.error("Failed to decode grok usage --json: \(error.localizedDescription)")
            throw GrokUsageError.decodingFailed
        }

        guard response.status.lowercased() == "ok" else {
            throw GrokUsageError.authenticationFailed
        }

        let utilization = max(0, min(100, response.usedPercent))
        let resetAt = parseDate(response.resetsAt)
            ?? Date().addingTimeInterval(Constants.Pacing.monthlyWindow)
        let limit = UsageLimit(utilization: utilization, resetAt: resetAt)

        let period = (response.period ?? "monthly").lowercased()
        if period.contains("week") {
            return GrokUsageData(weeklyUsage: limit, monthlyUsage: nil, lastUpdated: Date())
        }

        // Monthly (and unknown) periods: expose as monthly + mirror into weekly so the
        // popover can still show two identifying bars for Cursor/Grok Build plans.
        return GrokUsageData(weeklyUsage: limit, monthlyUsage: limit, lastUpdated: Date())
    }

    private func runGrokUsageJSON(executable: String) async throws -> Data {
        try await withCheckedThrowingContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                let process = Process()
                process.executableURL = URL(fileURLWithPath: executable)
                process.arguments = ["usage", "--json"]
                process.environment = ProcessInfo.processInfo.environment

                let stdout = Pipe()
                let stderr = Pipe()
                process.standardOutput = stdout
                process.standardError = stderr

                do {
                    try process.run()
                    process.waitUntilExit()
                } catch {
                    continuation.resume(throwing: GrokUsageError.networkUnavailable)
                    return
                }

                let data = stdout.fileHandleForReading.readDataToEndOfFile()
                let errData = stderr.fileHandleForReading.readDataToEndOfFile()
                let errText = String(data: errData, encoding: .utf8) ?? ""

                if process.terminationStatus != 0 {
                    Self.logger.error("grok usage --json exited \(process.terminationStatus): \(errText)")
                    if errText.localizedCaseInsensitiveContains("not signed in")
                        || errText.localizedCaseInsensitiveContains("authenticate") {
                        continuation.resume(throwing: GrokUsageError.authenticationFailed)
                    } else {
                        continuation.resume(throwing: GrokUsageError.httpError(statusCode: Int(process.terminationStatus)))
                    }
                    return
                }

                // CLI may print progress lines before JSON — take the last JSON object.
                if let jsonData = Self.extractJSONObject(from: data) {
                    continuation.resume(returning: jsonData)
                } else {
                    continuation.resume(throwing: GrokUsageError.decodingFailed)
                }
            }
        }
    }

    private static func extractJSONObject(from data: Data) -> Data? {
        if let _ = try? JSONSerialization.jsonObject(with: data) {
            return data
        }
        guard let text = String(data: data, encoding: .utf8) else { return nil }
        guard let start = text.lastIndex(of: "{"), let end = text.lastIndex(of: "}") else {
            return nil
        }
        let slice = String(text[start...end])
        guard let sliceData = slice.data(using: .utf8),
              let _ = try? JSONSerialization.jsonObject(with: sliceData) else {
            return nil
        }
        return sliceData
    }

    private func resolveGrokExecutable() -> String? {
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        let candidates = [
            "\(home)/.local/bin/grok",
            "\(home)/.grok/bin/grok",
            "/opt/homebrew/bin/grok",
            "/usr/local/bin/grok"
        ]
        for path in candidates where FileManager.default.isExecutableFile(atPath: path) {
            return path
        }

        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/which")
        process.arguments = ["grok"]
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = Pipe()
        do {
            try process.run()
            process.waitUntilExit()
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            let path = String(data: data, encoding: .utf8)?
                .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            if !path.isEmpty, FileManager.default.isExecutableFile(atPath: path) {
                return path
            }
        } catch {
            return nil
        }
        return nil
    }

    // MARK: - Billing API fallback

    private func fetchViaBillingAPI() async throws -> GrokUsageData {
        let token: String
        do {
            token = try await authRepository.loadAccessToken()
        } catch let error as GrokAuthError {
            throw GrokUsageError.notSignedIn(error)
        }

        let clientVersion = await authRepository.clientVersionHint()

        async let weeklyTask = fetchCreditsBilling(token: token, clientVersion: clientVersion)
        async let monthlyTask = fetchMonthlyBilling(token: token, clientVersion: clientVersion)

        do {
            let weeklyResponse = try await weeklyTask
            let monthlyResponse = try? await monthlyTask
            let weeklyUsage = try mapWeeklyUsage(from: weeklyResponse)
            let monthlyUsage = monthlyResponse.flatMap { mapMonthlyUsage(from: $0) }
            return GrokUsageData(
                weeklyUsage: weeklyUsage,
                monthlyUsage: monthlyUsage,
                lastUpdated: Date()
            )
        } catch {
            throw error
        }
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
