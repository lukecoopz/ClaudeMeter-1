//
//  MenuBarManager.swift
//  ClaudeMeter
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
    private var cursorStatusItem: NSStatusItem?
    private var popover: NSPopover?
    private let iconCache = IconCache()
    private let iconRenderer = MenuBarIconRenderer()
    private var openUsageObserver: NSObjectProtocol?

    init(appModel: AppModel) {
        self.appModel = appModel
    }

    func start() {
        setupClaudeStatusItem()
        updateCursorStatusItemVisibility()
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
        setupClaudeStatusItem()
        updateCursorStatusItemVisibility()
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
        button.action = #selector(statusItemClicked(_:))
        button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        button.imagePosition = .imageOnly
        button.setAccessibilityLabel("Claude usage")
        button.toolTip = "Claude usage"

        updateClaudeIcon()
    }

    private func updateCursorStatusItemVisibility() {
        if appModel.settings.isGrokUsageShown {
            if cursorStatusItem == nil {
                setupCursorStatusItem()
            }
            updateCursorIcon()
        } else if let cursorStatusItem {
            NSStatusBar.system.removeStatusItem(cursorStatusItem)
            self.cursorStatusItem = nil
        }
    }

    private func setupCursorStatusItem() {
        cursorStatusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        guard let button = cursorStatusItem?.button else { return }

        button.target = self
        button.action = #selector(statusItemClicked(_:))
        button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        button.imagePosition = .imageOnly
        button.setAccessibilityLabel("Cursor usage")
        button.toolTip = "Cursor / Grok Build usage"

        updateCursorIcon()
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
                self?.showPopover(relativeTo: self?.claudeStatusItem?.button)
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
            _ = appModel.settings.isGrokUsageShown
            _ = appModel.settings.grokBarFillColorHex
            _ = appModel.grokErrorMessage
        } onChange: { [weak self] in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.updateCursorStatusItemVisibility()
                self.updateClaudeIcon()
                self.updateCursorIcon()
                self.observeIconUpdates()
            }
        }
    }

    private func updateClaudeIcon() {
        guard let button = claudeStatusItem?.button else { return }

        let percentage = clamped(appModel.usageData?.sessionUsage.percentage ?? 0)
        let weeklyPercentage = clamped(appModel.usageData?.weeklyUsage.percentage ?? 0)
        let status = appModel.usageData?.primaryStatus ?? .safe
        let isStale = appModel.usageData?.isStale ?? false
        let isLoading = appModel.isLoading
        let style = appModel.settings.iconStyle
        let isColored = appModel.settings.isColoredIcon

        button.image = renderIcon(
            percentage: percentage,
            weeklyPercentage: weeklyPercentage,
            status: status,
            isLoading: isLoading,
            isStale: isStale,
            style: style,
            isColored: isColored
        )
    }

    private func updateCursorIcon() {
        guard appModel.settings.isGrokUsageShown, let button = cursorStatusItem?.button else { return }

        let usage = appModel.grokUsageData?.monthlyUsage ?? appModel.grokUsageData?.weeklyUsage
        let percentage = clamped(usage?.percentage ?? 0)
        let weeklyPercentage = clamped(appModel.grokUsageData?.weeklyUsage.percentage ?? percentage)
        let status = usage?.status ?? .safe
        let isLoading = appModel.isRefreshingGrok && appModel.grokUsageData == nil
        let isStale = appModel.grokErrorMessage != nil
        let style = appModel.settings.iconStyle

        // Cursor/Grok icon always uses the user-selected Grok fill as a tinted colored icon.
        let image = renderIcon(
            percentage: percentage,
            weeklyPercentage: weeklyPercentage,
            status: status,
            isLoading: isLoading,
            isStale: isStale,
            style: style,
            isColored: true
        )

        if let fill = Color(hex: appModel.settings.grokBarFillColorHex),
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
        isColored: Bool
    ) -> NSImage {
        if let cachedImage = iconCache.get(
            percentage: percentage,
            status: status,
            isLoading: isLoading,
            isStale: isStale,
            iconStyle: style,
            weeklyPercentage: weeklyPercentage,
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

    @objc private func statusItemClicked(_ sender: NSStatusBarButton?) {
        guard let popover else { return }
        if popover.isShown {
            closePopover()
        } else {
            showPopover(relativeTo: sender ?? claudeStatusItem?.button)
        }
    }

    private func showPopover(relativeTo button: NSView?) {
        guard let popover else { return }
        let anchor = button ?? claudeStatusItem?.button ?? cursorStatusItem?.button
        guard let anchor else { return }
        guard !popover.isShown else { return }

        popover.show(relativeTo: anchor.bounds, of: anchor, preferredEdge: .minY)
        NSApp.activate(ignoringOtherApps: true)
    }

    private func closePopover() {
        popover?.performClose(nil)
    }
}
