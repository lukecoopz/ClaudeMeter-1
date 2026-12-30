import Foundation

/// Reads `~/.grok/auth.json` (or `$GROK_HOME/auth.json`) written by `grok login`.
actor GrokAuthRepository: GrokAuthRepositoryProtocol {
    private let fileManager: FileManager
    private let grokHomeOverride: URL?

    init(fileManager: FileManager = .default, grokHomeOverride: URL? = nil) {
        self.fileManager = fileManager
        self.grokHomeOverride = grokHomeOverride
    }

    func isSignedIn() async -> Bool {
        (try? await loadAccessToken()) != nil
    }

    func loadPlanHint() async -> String? {
        // Cursor/Grok Build plan name lives in Cursor prefs more often than auth.json.
        // Prefer stripe membership type when present.
        if let membership = readCursorMembershipType(), !membership.isEmpty {
            return membership.capitalized
        }
        return nil
    }

    func loadAccessToken() async throws -> String {
        let authURL = try authFileURL()
        guard fileManager.fileExists(atPath: authURL.path) else {
            throw GrokAuthError.authFileMissing
        }

        let data: Data
        do {
            data = try Data(contentsOf: authURL)
        } catch {
            throw GrokAuthError.readFailed
        }

        let entries: [String: AuthEntry]
        do {
            entries = try JSONDecoder().decode([String: AuthEntry].self, from: data)
        } catch {
            throw GrokAuthError.readFailed
        }

        let preferred = preferredEntries(from: entries)
        guard let entry = preferred.first else {
            throw GrokAuthError.noValidCredential
        }

        if let expiresAt = entry.expiresAtDate, expiresAt <= Date() {
            throw GrokAuthError.tokenExpired
        }

        let token = entry.key.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !token.isEmpty else {
            throw GrokAuthError.noValidCredential
        }

        return token
    }

    private func readCursorMembershipType() -> String? {
        let dbPath = fileManager.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Application Support/Cursor/User/globalStorage/state.vscdb")
            .path
        guard fileManager.fileExists(atPath: dbPath) else { return nil }

        // Lightweight sqlite query via `sqlite3` CLI to avoid linking SQLite.
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/sqlite3")
        process.arguments = [
            dbPath,
            "SELECT value FROM ItemTable WHERE key = 'cursorAuth/stripeMembershipType' LIMIT 1;"
        ]
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = Pipe()
        do {
            try process.run()
            process.waitUntilExit()
            let value = String(data: pipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8)?
                .trimmingCharacters(in: .whitespacesAndNewlines)
            return (value?.isEmpty == false) ? value : nil
        } catch {
            return nil
        }
    }

    func clientVersionHint() -> String {
        let versionURL = grokHomeURL().appendingPathComponent("version.json")
        if let data = try? Data(contentsOf: versionURL),
           let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
            if let version = json["version"] as? String, !version.isEmpty {
                return version
            }
            if let version = json["cliVersion"] as? String, !version.isEmpty {
                return version
            }
        }
        return "2.0.0"
    }

    private func authFileURL() throws -> URL {
        grokHomeURL().appendingPathComponent("auth.json")
    }

    private func grokHomeURL() -> URL {
        if let grokHomeOverride {
            return grokHomeOverride
        }
        if let envHome = ProcessInfo.processInfo.environment["GROK_HOME"], !envHome.isEmpty {
            return URL(fileURLWithPath: envHome, isDirectory: true)
        }
        return fileManager.homeDirectoryForCurrentUser.appendingPathComponent(".grok", isDirectory: true)
    }

    private func preferredEntries(from entries: [String: AuthEntry]) -> [AuthEntry] {
        let authXAI = entries
            .filter { $0.key.hasPrefix("https://auth.x.ai") }
            .compactMap(\.value)
            .filter { !$0.key.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

        if !authXAI.isEmpty {
            return authXAI
        }

        let legacy = entries
            .filter { $0.key.contains("accounts.x.ai") }
            .compactMap(\.value)
            .filter { !$0.key.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

        if !legacy.isEmpty {
            return legacy
        }

        return entries.values.filter { !$0.key.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    }
}

private struct AuthEntry: Decodable, Sendable {
    let key: String
    let refreshToken: String?
    let expiresAt: String?
    let email: String?
    let authMode: String?

    enum CodingKeys: String, CodingKey {
        case key
        case refreshToken = "refresh_token"
        case expiresAt = "expires_at"
        case email
        case authMode = "auth_mode"
    }

    var expiresAtDate: Date? {
        guard let expiresAt else { return nil }

        let fractional = ISO8601DateFormatter()
        fractional.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let date = fractional.date(from: expiresAt) {
            return date
        }

        let whole = ISO8601DateFormatter()
        whole.formatOptions = [.withInternetDateTime]
        return whole.date(from: expiresAt)
    }
}
