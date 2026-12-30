//
//  MenuBarManager.swift
//  KiwiGauge
//
//  Created by Edd on 2026-01-14.
//

import AppKit
import Observation
import SwiftUI

/// Manages NSStatusItem(s) and NSPopover presentation.
@MainActor
final class MenuBarManager {
    private let appModel: AppModel
    private var claudeStatusItem: NSStatusItem?
    private var grokStatusItem: NSStatusItem?
    private var popover: NSPopover?
    private let iconCache = IconCache()
    private let iconRenderer = MenuBarIconRenderer()
    private var openUsageObserver: NSObjectProtocol?

    init(appModel: AppModel) {
        self.appModel = appModel
    }

    func start() {
        updateClaudeStatusItemVisibility()
        updateGrokStatusItemVisibility()
        createPopover()
        observeIconUpdates()
        observeOpenPopoverRequests()

        Task {
            await appModel.bootstrap()
        }
    }

    #if DEBUG
    /// Starts the menu bar without calling bootstrap.
    /// Used in demo mode when state is pre-configured.
    func startWithoutBootstrap() {
        updateClaudeStatusItemVisibility()
        updateGrokStatusItemVisibility()
        createPopover()
        observeIconUpdates()
        observeOpenPopoverRequests()
    }
    #endif

    deinit {
        if let openUsageObserver {
            NotificationCenter.default.removeObserver(openUsageObserver)
        }
    }

    // MARK: - Setup

    private func setupClaudeStatusItem() {
        claudeStatusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        guard let button = claudeStatusItem?.button else { return }

        button.target = self
        button.action = #selector(claudeStatusItemClicked(_:))
        button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        button.imagePosition = .imageOnly
        button.setAccessibilityLabel("Claude usage")
        button.toolTip = "Claude usage"

        updateClaudeIcon()
    }

    private func updateClaudeStatusItemVisibility() {
        if appModel.settings.isClaudeIconShown {
            if claudeStatusItem == nil {
                setupClaudeStatusItem()
            }
        } else if let claudeStatusItem {
            NSStatusBar.system.removeStatusItem(claudeStatusItem)
            self.claudeStatusItem = nil
        }
    }

    private func updateGrokStatusItemVisibility() {
        if appModel.settings.isGrokUsageShown {
            if grokStatusItem == nil {
                setupGrokStatusItem()
            }
            updateGrokIcon()
        } else if let grokStatusItem {
            NSStatusBar.system.removeStatusItem(grokStatusItem)
            self.grokStatusItem = nil
        }
    }

    private func setupGrokStatusItem() {
        grokStatusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        guard let button = grokStatusItem?.button else { return }

        button.target = self
        button.action = #selector(grokStatusItemClicked(_:))
        button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        button.imagePosition = .imageOnly
        button.setAccessibilityLabel("Grok usage")
        button.toolTip = "Grok usage"

        updateGrokIcon()
    }

    private func createPopover() {
        let popoverView = MenuBarPopoverView(appModel: appModel) { [weak self] in
            self?.closePopover()
        }
        let hostingController = NSHostingController(rootView: popoverView)

        let popover = NSPopover()
        popover.contentViewController = hostingController
        popover.behavior = .transient
        popover.animates = true

        self.popover = popover
    }

    private func observeOpenPopoverRequests() {
        openUsageObserver = NotificationCenter.default.addObserver(
            forName: .openUsagePopover,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.showPopover(focus: .claude, relativeTo: self?.claudeStatusItem?.button)
            }
        }
    }

    // MARK: - Observation

    private func observeIconUpdates() {
        withObservationTracking {
            _ = appModel.usageData
            _ = appModel.grokUsageData
            _ = appModel.isLoading
            _ = appModel.isRefreshingGrok
            _ = appModel.settings.iconStyle
            _ = appModel.settings.isColoredIcon
            _ = appModel.settings.grokIconStyle
            _ = appModel.settings.grokIsColoredIcon
            _ = appModel.settings.isGrokUsageShown
            _ = appModel.settings.isClaudeUsageShown
            _ = appModel.settings.grokBarFillColorHex
            _ = appModel.grokBotUsage
            _ = appModel.settings.isGrokBotMenuBarShown
            _ = appModel.settings.isSplitPercentageShown
            _ = appModel.settings.menuBarScopedModel
            _ = appModel.settings.grokIsSplitPercentageShown
            _ = appModel.settings.grokBotBarFillColorHex
            _ = appModel.grokErrorMessage
            _ = appModel.popoverFocus
        } onChange: { [weak self] in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.updateClaudeStatusItemVisibility()
                self.updateGrokStatusItemVisibility()
                self.updateClaudeIcon()
                self.updateGrokIcon()
                self.observeIconUpdates()
            }
        }
    }

    private func updateClaudeIcon() {
        guard let button = claudeStatusItem?.button else { return }

        let percentage = clamped(appModel.usageData?.primaryUsage.percentage ?? 0)
        let weeklyPercentage = clamped(appModel.usageData?.weeklyUsage.percentage ?? 0)
        let status = appModel.usageData?.primaryStatus ?? .safe
        let hasSessionLimit = appModel.usageData.map { $0.sessionUsage != nil } ?? true
        let isStale = appModel.usageData?.isStale ?? false
        let isLoading = appModel.isLoading
        let style = appModel.settings.iconStyle
        let isColored = appModel.settings.isColoredIcon

        // Nil when none is picked, or the API has stopped reporting the picked one.
        let model = appModel.usageData?.scopedUsage.first { $0.name == appModel.settings.menuBarScopedModel }
        let showsSplit = appModel.settings.isSplitPercentageShown
        if showsSplit || model != nil {
            var percentages = hasSessionLimit ? [percentage, weeklyPercentage] : [weeklyPercentage]
            var colors: [Color] = hasSessionLimit ? [status.color, .purple] : [status.color]
            if let model {
                percentages.append(clamped(model.limit.percentage))
                colors.append(.cyan)
            }
            let icon = StackedBarIcon(
                percentages: percentages,
                colors: isColored ? colors : colors.map { _ in .black },
                isLoading: isLoading,
                isStale: isStale,
                showsEachPercentage: showsSplit
            )
            button.image = iconRenderer.image(of: icon, isColored: isColored)
            return
        }

        button.image = renderIcon(
            percentage: percentage,
            weeklyPercentage: weeklyPercentage,
            status: status,
            isLoading: isLoading,
            isStale: isStale,
            style: style,
            isColored: isColored,
            hasSessionLimit: hasSessionLimit
        )
    }

    private func updateGrokIcon() {
        guard appModel.settings.isGrokUsageShown, let button = grokStatusItem?.button else { return }

        let usage = appModel.grokUsageData?.primaryUsage
        let percentage = clamped(usage?.percentage ?? 0)
        let otherPercentage = clamped(appModel.grokUsageData?.otherModels.percentage ?? percentage)
        let status = usage?.status ?? .safe
        let isLoading = appModel.isRefreshingGrok && appModel.grokUsageData == nil
        let isStale = appModel.grokErrorMessage != nil
        let style = appModel.settings.grokIconStyle
        let isColored = appModel.settings.grokIsColoredIcon

        let showsBot = appModel.settings.isGrokBotMenuBarShown
        let showsSplit = appModel.settings.grokIsSplitPercentageShown
        if showsBot || showsSplit {
            // Draws its own colors: the single-color tint below would hide the bot color.
            let grokColor = isColored ? Color(hex: appModel.settings.grokBarFillColorHex) ?? .white : .black
            var percentages = [percentage, otherPercentage]
            var colors = [grokColor, grokColor]
            if showsBot {
                percentages.append(clamped(appModel.grokBotUsage?.percentage ?? 0))
                colors.append(isColored ? Color(hex: appModel.settings.grokBotBarFillColorHex) ?? .white : .black)
            }
            let icon = StackedBarIcon(
                percentages: percentages,
                colors: colors,
                isLoading: isLoading,
                isStale: isStale,
                showsEachPercentage: showsSplit
            )
            button.image = iconRenderer.image(of: icon, isColored: isColored)
            return
        }

        let image = renderIcon(
            percentage: percentage,
            weeklyPercentage: otherPercentage,
            status: status,
            isLoading: isLoading,
            isStale: isStale,
            style: style,
            isColored: isColored
        )

        if isColored,
           let fill = Color(hex: appModel.settings.grokBarFillColorHex),
           let tinted = tintedTemplate(image, color: NSColor(fill)) {
            button.image = tinted
        } else {
            button.image = image
        }
    }

    private func renderIcon(
        percentage: Double,
        weeklyPercentage: Double,
        status: UsageStatus,
        isLoading: Bool,
        isStale: Bool,
        style: IconStyle,
        isColored: Bool,
        hasSessionLimit: Bool = true
    ) -> NSImage {
        if let cachedImage = iconCache.get(
            percentage: percentage,
            status: status,
            isLoading: isLoading,
            isStale: isStale,
            iconStyle: style,
            weeklyPercentage: weeklyPercentage,
            hasSessionLimit: hasSessionLimit,
            isColored: isColored
        ) {
            return cachedImage
        }

        let image = iconRenderer.render(
            percentage: percentage,
            status: status,
            isLoading: isLoading,
            isStale: isStale,
            iconStyle: style,
            weeklyPercentage: weeklyPercentage,
            hasSessionLimit: hasSessionLimit,
            isColored: isColored
        )

        iconCache.set(
            image,
            percentage: percentage,
            status: status,
            isLoading: isLoading,
            isStale: isStale,
            iconStyle: style,
            weeklyPercentage: weeklyPercentage,
            hasSessionLimit: hasSessionLimit,
            isColored: isColored
        )

        return image
    }

    private func tintedTemplate(_ image: NSImage, color: NSColor) -> NSImage? {
        let size = image.size
        guard size.width > 0, size.height > 0 else { return image }

        let tinted = NSImage(size: size)
        tinted.lockFocus()
        color.set()
        let rect = NSRect(origin: .zero, size: size)
        image.draw(in: rect, from: .zero, operation: .sourceOver, fraction: 1.0)
        rect.fill(using: .sourceAtop)
        tinted.unlockFocus()
        tinted.isTemplate = false
        return tinted
    }

    private func clamped(_ value: Double) -> Double {
        max(0, min(value, 100))
    }

    // MARK: - Popover Control

    @objc private func claudeStatusItemClicked(_ sender: NSStatusBarButton?) {
        togglePopover(focus: .claude, sender: sender ?? claudeStatusItem?.button)
    }

    @objc private func grokStatusItemClicked(_ sender: NSStatusBarButton?) {
        togglePopover(focus: .grok, sender: sender ?? grokStatusItem?.button)
    }

    private func togglePopover(focus: UsagePopoverFocus, sender: NSView?) {
        guard let popover else { return }
        if popover.isShown, appModel.popoverFocus == focus {
            closePopover()
        } else {
            if popover.isShown {
                closePopover()
            }
            showPopover(focus: focus, relativeTo: sender)
        }
    }

    private func showPopover(focus: UsagePopoverFocus, relativeTo button: NSView?) {
        guard let popover else { return }
        let anchor: NSView?
        switch focus {
        case .claude:
            anchor = button ?? claudeStatusItem?.button
        case .grok:
            anchor = button ?? grokStatusItem?.button
        }
        guard let anchor else { return }

        appModel.popoverFocus = focus
        popover.show(relativeTo: anchor.bounds, of: anchor, preferredEdge: .minY)
        NSApp.activate(ignoringOtherApps: true)
    }

    private func closePopover() {
        popover?.performClose(nil)
    }
}
