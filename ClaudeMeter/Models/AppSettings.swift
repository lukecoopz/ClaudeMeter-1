//
//  AppSettings.swift
//  ClaudeMeter
//
//  Created by Edd on 2025-11-14.
//

import Foundation

/// User preferences and app configuration
struct AppSettings: Codable, Equatable, Sendable {
    /// Refresh interval in seconds (60-600)
    var refreshInterval: TimeInterval

    /// Whether notifications are enabled
    var hasNotificationsEnabled: Bool

    /// Notification thresholds
    var notificationThresholds: NotificationThresholds

    /// Whether this is first launch
    var isFirstLaunch: Bool

    /// Last known organization ID (cached)
    var cachedOrganizationId: UUID?

    /// Whether to show Sonnet usage in the popover
    var isSonnetUsageShown: Bool

    /// Whether to show Grok usage meters in the popover
    var isGrokUsageShown: Bool

    /// Hex RGB fill color for Grok usage bars (no `#`), default white
    var grokBarFillColorHex: String

    /// Claude menu bar icon display style
    var iconStyle: IconStyle

    /// Whether the Claude menu bar icon is shown in color instead of monochrome.
    var isColoredIcon: Bool

    /// Grok menu bar icon display style
    var grokIconStyle: IconStyle

    /// Whether the Grok menu bar icon is shown in color instead of monochrome.
    var grokIsColoredIcon: Bool

    static let `default` = AppSettings(
        refreshInterval: 60,
        hasNotificationsEnabled: true,
        notificationThresholds: .default,
        isFirstLaunch: true,
        cachedOrganizationId: nil,
        isSonnetUsageShown: false,
        isGrokUsageShown: false,
        grokBarFillColorHex: "FFFFFF",
        iconStyle: .battery,
        isColoredIcon: true,
        grokIconStyle: .battery,
        grokIsColoredIcon: true
    )

    enum CodingKeys: String, CodingKey {
        case refreshInterval = "refresh_interval"
        case hasNotificationsEnabled = "notifications_enabled"
        case notificationThresholds = "notification_thresholds"
        case isFirstLaunch = "is_first_launch"
        case cachedOrganizationId = "cached_organization_id"
        case isSonnetUsageShown = "show_sonnet_usage"
        case isGrokUsageShown = "show_grok_usage"
        case grokBarFillColorHex = "grok_bar_fill_color_hex"
        case iconStyle = "icon_style"
        case isColoredIcon = "is_colored_icon"
        case grokIconStyle = "grok_icon_style"
        case grokIsColoredIcon = "grok_is_colored_icon"
    }
}

extension AppSettings {
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let defaults = AppSettings.default

        refreshInterval = try container.decodeIfPresent(TimeInterval.self, forKey: .refreshInterval) ?? defaults.refreshInterval
        hasNotificationsEnabled = try container.decodeIfPresent(Bool.self, forKey: .hasNotificationsEnabled) ?? defaults.hasNotificationsEnabled
        notificationThresholds = try container.decodeIfPresent(NotificationThresholds.self, forKey: .notificationThresholds) ?? defaults.notificationThresholds
        isFirstLaunch = try container.decodeIfPresent(Bool.self, forKey: .isFirstLaunch) ?? defaults.isFirstLaunch
        cachedOrganizationId = try container.decodeIfPresent(UUID.self, forKey: .cachedOrganizationId)
        isSonnetUsageShown = try container.decodeIfPresent(Bool.self, forKey: .isSonnetUsageShown) ?? defaults.isSonnetUsageShown
        isGrokUsageShown = try container.decodeIfPresent(Bool.self, forKey: .isGrokUsageShown) ?? defaults.isGrokUsageShown
        grokBarFillColorHex = try container.decodeIfPresent(String.self, forKey: .grokBarFillColorHex) ?? defaults.grokBarFillColorHex
        iconStyle = try container.decodeIfPresent(IconStyle.self, forKey: .iconStyle) ?? defaults.iconStyle
        isColoredIcon = try container.decodeIfPresent(Bool.self, forKey: .isColoredIcon) ?? defaults.isColoredIcon
        // Fall back to the previous shared Claude style when older settings are loaded.
        grokIconStyle = try container.decodeIfPresent(IconStyle.self, forKey: .grokIconStyle) ?? iconStyle
        grokIsColoredIcon = try container.decodeIfPresent(Bool.self, forKey: .grokIsColoredIcon) ?? isColoredIcon
    }
}

extension AppSettings {
    /// Validate refresh interval is within bounds
    mutating func setRefreshInterval(_ interval: TimeInterval) {
        refreshInterval = max(60, min(600, interval))
    }
}
