//
//  ScopedUsageSettingsTests.swift
//  KiwiGaugeTests
//

import XCTest
@testable import KiwiGauge

final class ScopedUsageSettingsTests: XCTestCase {

    // MARK: - Settings migration

    func test_decode_withLegacyShowSonnetTrue_showsEverything() throws {
        let settings = try decodeSettings(#"{"show_sonnet_usage": true}"#)

        XCTAssertTrue(settings.isScopedModelShown("Sonnet"))
        XCTAssertTrue(settings.isScopedModelShown("Fable"))
    }

    func test_decode_withLegacyShowSonnetFalse_hidesOnlySonnet() throws {
        let settings = try decodeSettings(#"{"show_sonnet_usage": false}"#)

        XCTAssertFalse(settings.isScopedModelShown("Sonnet"))
        XCTAssertTrue(settings.isScopedModelShown("Fable"))
    }

    func test_decode_withNeitherKey_showsEverything() throws {
        let settings = try decodeSettings("{}")

        XCTAssertTrue(settings.isScopedModelShown("Fable"))
    }

    func test_setScopedModel_survivesRoundTrip() throws {
        var settings = AppSettings.default
        settings.setScopedModel("Fable", isShown: false)

        let decoded = try JSONDecoder().decode(AppSettings.self, from: JSONEncoder().encode(settings))

        XCTAssertFalse(decoded.isScopedModelShown("Fable"))
        XCTAssertTrue(decoded.isScopedModelShown("Opus"))
    }

    func test_menuBarScopedModel_defaultsToNoneAndSurvivesRoundTrip() throws {
        var settings = try decodeSettings("{}")
        XCTAssertNil(settings.menuBarScopedModel)

        settings.menuBarScopedModel = "Fable"
        let decoded = try JSONDecoder().decode(AppSettings.self, from: JSONEncoder().encode(settings))

        XCTAssertEqual(decoded.menuBarScopedModel, "Fable")
    }

    // MARK: - Public JSON export

    /// `~/.kiwigauge/usage.json` is a documented contract for statusline scripts.
    func test_export_stillEmitsSonnetUsageForExternalTools() throws {
        let json = try exportJSON(makeUsageData(percentage: 10, scoped: [("Sonnet", 25), ("Fable", 23)]))

        let sonnet = try XCTUnwrap(json["sonnet_usage"] as? [String: Any])
        XCTAssertEqual(sonnet["utilization"] as? Double, 25)

        let scoped = try XCTUnwrap(json["scoped_usage"] as? [[String: Any]])
        XCTAssertEqual(scoped.compactMap { $0["name"] as? String }, ["Sonnet", "Fable"])
    }

    func test_export_withoutSonnet_omitsLegacyKey() throws {
        let json = try exportJSON(makeUsageData(percentage: 10, scoped: [("Fable", 23)]))

        XCTAssertNil(json["sonnet_usage"])
        XCTAssertEqual((json["scoped_usage"] as? [[String: Any]])?.count, 1)
    }

    func test_decode_legacyCacheWithSonnetUsage_becomesScopedLimit() throws {
        let json = """
        {
          "session_usage": { "utilization": 40, "reset_at": "2026-07-13T21:19:59Z" },
          "weekly_usage": { "utilization": 50, "reset_at": "2026-07-19T10:59:59Z" },
          "sonnet_usage": { "utilization": 25, "reset_at": "2026-07-19T10:59:59Z" },
          "last_updated": "2026-07-13T18:00:00Z"
        }
        """.data(using: .utf8)!

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let data = try decoder.decode(UsageData.self, from: json)

        XCTAssertEqual(data.scopedUsage.map(\.name), ["Sonnet"])
        XCTAssertEqual(data.scopedUsage.first?.limit.utilization, 25)
    }

    // MARK: - Helpers

    func test_weeklyOnlyUsage_survivesCacheRoundTrip() throws {
        let data = UsageData(
            sessionUsage: nil,
            weeklyUsage: UsageLimit(utilization: 5, resetAt: Date(timeIntervalSince1970: 0)),
            scopedUsage: [],
            lastUpdated: Date(timeIntervalSince1970: 0)
        )

        let decoded = try JSONDecoder().decode(UsageData.self, from: JSONEncoder().encode(data))

        XCTAssertEqual(decoded, data)
    }

    private func decodeSettings(_ json: String) throws -> AppSettings {
        try JSONDecoder().decode(AppSettings.self, from: json.data(using: .utf8)!)
    }

    private func exportJSON(_ data: UsageData) throws -> [String: Any] {
        let encoded = try JSONEncoder().encode(UsageExportPayload(data))
        return try XCTUnwrap(JSONSerialization.jsonObject(with: encoded) as? [String: Any])
    }
}
