//
//  AppSettings.swift
//  KiwiGauge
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

    /// Model-scoped limits the user has switched off, by API display name.
    /// Empty by default, so a newly reported model appears without any setup.
    var hiddenScopedModels: Set<String>

    /// Model-scoped limit shown as an extra bar in the Claude menu bar icon, by API display name
    var menuBarScopedModel: String?

    /// Whether to show Grok usage meters in the popover
    var isGrokUsageShown: Bool

    /// Hex RGB fill color for Grok usage bars (no `#`), default white
    var grokBarFillColorHex: String

    /// Whether to show the Claude menu bar icon
    var isClaudeUsageShown: Bool

    /// The Claude icon stays visible while Grok is off, so the app is never left without an icon
    var isClaudeIconShown: Bool { isClaudeUsageShown || !isGrokUsageShown }

    /// Whether to show the Grok Bot weekly usage bar in the Grok popover
    var isGrokBotUsageShown: Bool

    /// Whether the Grok menu bar icon stacks Grok Bot usage as a third bar
    var isGrokBotMenuBarShown: Bool

    /// Hex RGB fill color for the Grok Bot usage bar (no `#`), default white
    var grokBotBarFillColorHex: String

    /// Claude menu bar icon display style
    var iconStyle: IconStyle

    /// Whether the Claude menu bar icon is shown in color instead of monochrome.
    var isColoredIcon: Bool

    /// Whether the Claude icon shows stacked bars with a percentage for each
    var isSplitPercentageShown: Bool

    /// Whether the Grok icon shows stacked bars with a percentage for each
    var grokIsSplitPercentageShown: Bool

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
        hiddenScopedModels: [],
        menuBarScopedModel: nil,
        isGrokUsageShown: false,
        grokBarFillColorHex: "FFFFFF",
        isClaudeUsageShown: true,
        isGrokBotUsageShown: false,
        isGrokBotMenuBarShown: false,
        grokBotBarFillColorHex: "FFFFFF",
        iconStyle: .battery,
        isColoredIcon: true,
        isSplitPercentageShown: false,
        grokIsSplitPercentageShown: false,
        grokIconStyle: .battery,
        grokIsColoredIcon: true
    )

    enum CodingKeys: String, CodingKey {
        case refreshInterval = "refresh_interval"
        case hasNotificationsEnabled = "notifications_enabled"
        case notificationThresholds = "notification_thresholds"
        case isFirstLaunch = "is_first_launch"
        case cachedOrganizationId = "cached_organization_id"
        case hiddenScopedModels = "hidden_scoped_models"
        case menuBarScopedModel = "menu_bar_scoped_model"
        case isGrokUsageShown = "show_grok_usage"
        case grokBarFillColorHex = "grok_bar_fill_color_hex"
        case isClaudeUsageShown = "show_claude_usage"
        case isGrokBotUsageShown = "show_grok_bot_usage"
        case isGrokBotMenuBarShown = "show_grok_bot_in_menu_bar"
        case grokBotBarFillColorHex = "grok_bot_bar_fill_color_hex"
        case iconStyle = "icon_style"
        case isColoredIcon = "is_colored_icon"
        case isSplitPercentageShown = "show_split_percentage"
        case grokIsSplitPercentageShown = "grok_show_split_percentage"
        case grokIconStyle = "grok_icon_style"
        case grokIsColoredIcon = "grok_is_colored_icon"
    }

    /// Read-only: migrates settings saved before `hiddenScopedModels` existed.
    private enum LegacyCodingKeys: String, CodingKey {
        case showSonnetUsage = "show_sonnet_usage"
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
        menuBarScopedModel = try container.decodeIfPresent(String.self, forKey: .menuBarScopedModel)
        if let hidden = try container.decodeIfPresent(Set<String>.self, forKey: .hiddenScopedModels) {
            hiddenScopedModels = hidden
        } else {
            let legacy = try decoder.container(keyedBy: LegacyCodingKeys.self)
            let showSonnet = try legacy.decodeIfPresent(Bool.self, forKey: .showSonnetUsage)
            hiddenScopedModels = showSonnet == false ? ["Sonnet"] : defaults.hiddenScopedModels
        }
        isGrokUsageShown = try container.decodeIfPresent(Bool.self, forKey: .isGrokUsageShown) ?? defaults.isGrokUsageShown
        grokBarFillColorHex = try container.decodeIfPresent(String.self, forKey: .grokBarFillColorHex) ?? defaults.grokBarFillColorHex
        isClaudeUsageShown = try container.decodeIfPresent(Bool.self, forKey: .isClaudeUsageShown) ?? defaults.isClaudeUsageShown
        isGrokBotUsageShown = try container.decodeIfPresent(Bool.self, forKey: .isGrokBotUsageShown) ?? defaults.isGrokBotUsageShown
        isGrokBotMenuBarShown = try container.decodeIfPresent(Bool.self, forKey: .isGrokBotMenuBarShown) ?? defaults.isGrokBotMenuBarShown
        grokBotBarFillColorHex = try container.decodeIfPresent(String.self, forKey: .grokBotBarFillColorHex) ?? defaults.grokBotBarFillColorHex
        iconStyle = try container.decodeIfPresent(IconStyle.self, forKey: .iconStyle) ?? defaults.iconStyle
        isColoredIcon = try container.decodeIfPresent(Bool.self, forKey: .isColoredIcon) ?? defaults.isColoredIcon
        isSplitPercentageShown = try container.decodeIfPresent(Bool.self, forKey: .isSplitPercentageShown) ?? defaults.isSplitPercentageShown
        grokIsSplitPercentageShown = try container.decodeIfPresent(Bool.self, forKey: .grokIsSplitPercentageShown) ?? defaults.grokIsSplitPercentageShown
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

    /// Whether a model-scoped limit should appear in the popover
    func isScopedModelShown(_ name: String) -> Bool {
        !hiddenScopedModels.contains(name)
    }

    mutating func setScopedModel(_ name: String, isShown: Bool) {
        if isShown {
            hiddenScopedModels.remove(name)
        } else {
            hiddenScopedModels.insert(name)
        }
    }
}
