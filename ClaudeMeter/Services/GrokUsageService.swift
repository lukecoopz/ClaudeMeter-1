import Foundation
import os

/// Fetches Grok usage for the menu bar.
/// Prefers Cursor dashboard period usage (Grok Models / Other Models), then
/// `grok usage --json`, then the classic CLI billing proxy.
actor GrokUsageService: GrokUsageServiceProtocol {
    private static let logger = Logger(subsystem: "com.claudemeter", category: "GrokUsageService")
    private static let dashboardUsageURL = "https://api2.cursor.sh/aiserver.v1.DashboardService/GetCurrentPeriodUsage"
    private static let botUsageURL = "https://api2.cursor.sh/aiserver.v1.DashboardService/GetSandUsageStatus"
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
        let token = try? await authRepository.loadAccessToken()
        let planHint = try? await authRepository.loadPlanHint()

        if let token {
            do {
                return try await fetchViaCursorDashboard(token: token, planName: planHint)
            } catch {
                Self.logger.debug("Cursor dashboard usage failed: \(error.localizedDescription)")
            }
        }

        do {
            return try await fetchViaCLI(planName: planHint)
        } catch {
            Self.logger.debug("grok usage --json failed: \(error.localizedDescription)")
        }

        return try await fetchViaBillingAPI()
    }

    // MARK: - Cursor dashboard (Grok Models / Other Models)

    private func fetchViaCursorDashboard(token: String, planName: String?) async throws -> GrokUsageData {
        let decoded: CursorDashboardUsageResponse = try await postDashboard(Self.dashboardUsageURL, token: token)

        guard let planUsage = decoded.planUsage else {
            throw GrokUsageError.invalidResponse
        }

        let renewsAt = decoded.billingCycleEndDate()
            ?? Date().addingTimeInterval(Constants.Pacing.monthlyWindow)
        let grokPct = max(0, min(100, planUsage.autoPercentUsed ?? planUsage.totalPercentUsed ?? 0))
        let otherPct = max(0, min(100, planUsage.apiPercentUsed ?? 0))
        let resolvedPlan = planName ?? "Pro"

        return GrokUsageData(
            grokModels: UsageLimit(utilization: grokPct, resetAt: renewsAt),
            otherModels: UsageLimit(utilization: otherPct, resetAt: renewsAt),
            planName: resolvedPlan,
            planPriceLabel: GrokUsageData.priceLabel(forPlan: resolvedPlan),
            renewsAt: renewsAt,
            totalPercentUsed: planUsage.totalPercentUsed,
            lastUpdated: Date()
        )
    }

    // MARK: - Grok Bot (weekly)

    func fetchBotUsage() async throws -> UsageLimit {
        let token: String
        do {
            token = try await authRepository.loadAccessToken()
        } catch let error as GrokAuthError {
            throw GrokUsageError.notSignedIn(error)
        }

        let response: GrokBotUsageResponse = try await postDashboard(Self.botUsageURL, token: token)

        // Pooled enterprise seats have no personal weekly meter.
        guard response.usesPooledEnterpriseAllowance != true,
              let percent = response.usagePercent else {
            throw GrokUsageError.invalidResponse
        }

        return UsageLimit(
            utilization: max(0, percent),
            resetAt: parseDate(response.nextResetTimestampUtc)
                ?? Date().addingTimeInterval(Constants.Pacing.weeklyWindow)
        )
    }

    private func postDashboard<T: Decodable>(_ urlString: String, token: String) async throws -> T {
        guard let url = URL(string: urlString) else {
            throw GrokUsageError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.httpBody = Data("{}".utf8)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        return try await send(request)
    }

    // MARK: - CLI (`grok usage --json`)

    private func fetchViaCLI(planName: String?) async throws -> GrokUsageData {
        guard let executable = resolveGrokExecutable() else {
            throw GrokUsageError.invalidResponse
        }

        let data = try await runGrokUsageJSON(executable: executable)
        let response: GrokCLIUsageResponse
        do {
            response = try JSONDecoder().decode(GrokCLIUsageResponse.self, from: data)
        } catch {
            throw GrokUsageError.decodingFailed
        }

        guard response.status.lowercased() == "ok" else {
            throw GrokUsageError.authenticationFailed
        }

        let utilization = max(0, min(100, response.usedPercent))
        let resetAt = parseDate(response.resetsAt)
            ?? Date().addingTimeInterval(Constants.Pacing.monthlyWindow)
        let limit = UsageLimit(utilization: utilization, resetAt: resetAt)
        let resolvedPlan = response.plan ?? planName

        // CLI only exposes one pooled percent — mirror into both dashboard bars.
        return GrokUsageData(
            grokModels: limit,
            otherModels: limit,
            planName: resolvedPlan,
            planPriceLabel: GrokUsageData.priceLabel(forPlan: resolvedPlan),
            renewsAt: resetAt,
            totalPercentUsed: utilization,
            lastUpdated: Date()
        )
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
                let errText = String(data: stderr.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""

                if process.terminationStatus != 0 {
                    if errText.localizedCaseInsensitiveContains("not signed in")
                        || errText.localizedCaseInsensitiveContains("authenticate") {
                        continuation.resume(throwing: GrokUsageError.authenticationFailed)
                    } else {
                        continuation.resume(throwing: GrokUsageError.httpError(statusCode: Int(process.terminationStatus)))
                    }
                    return
                }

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
        guard let text = String(data: data, encoding: .utf8),
              let start = text.lastIndex(of: "{"),
              let end = text.lastIndex(of: "}"),
              let sliceData = String(text[start...end]).data(using: .utf8),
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
            let path = String(data: pipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8)?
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
        let url = URL(string: "\(Self.billingBaseURL)?format=credits")!
        let credits: GrokCreditsBillingResponse = try await request(
            url: url,
            token: token,
            clientVersion: clientVersion
        )

        let utilization = max(0, credits.config.creditUsagePercent ?? 0)
        let resetRaw = credits.config.currentPeriod?.end ?? credits.config.billingPeriodEnd
        let resetAt = parseDate(resetRaw) ?? Date().addingTimeInterval(Constants.Pacing.weeklyWindow)
        let limit = UsageLimit(utilization: utilization, resetAt: resetAt)

        return GrokUsageData(
            grokModels: limit,
            otherModels: limit,
            planName: nil,
            planPriceLabel: nil,
            renewsAt: resetAt,
            totalPercentUsed: utilization,
            lastUpdated: Date()
        )
    }

    private func request<T: Decodable>(url: URL, token: String, clientVersion: String) async throws -> T {
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("xai-grok-cli", forHTTPHeaderField: "x-xai-token-auth")
        request.setValue(clientVersion, forHTTPHeaderField: "x-grok-client-version")
        request.setValue("grok-build", forHTTPHeaderField: "x-grok-client-surface")

        return try await send(request)
    }

    private func send<T: Decodable>(_ request: URLRequest) async throws -> T {
        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch {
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
            Self.logger.error("Failed to decode Grok usage: \(error.localizedDescription)")
            throw GrokUsageError.decodingFailed
        }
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
