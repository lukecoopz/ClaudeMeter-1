//
//  UsagePopoverView.swift
//  ClaudeMeter
//
//  Created by Edd on 2025-11-14.
//

import SwiftUI
import AppKit

/// Usage popover view with detailed metrics for one provider at a time.
struct UsagePopoverView: View {
    @Bindable var appModel: AppModel
    let focus: UsagePopoverFocus
    let onRequestClose: (() -> Void)?
    @Environment(\.openSettings) private var openSettings

    private var grokBarColor: Color {
        Color(hex: appModel.settings.grokBarFillColorHex) ?? .white
    }

    private var title: String {
        switch focus {
        case .claude: return "Claude Usage"
        case .grok: return "Grok Usage"
        }
    }

    private var popoverHeight: CGFloat {
        switch focus {
        case .claude:
            return appModel.settings.isSonnetUsageShown ? 520 : 460
        case .grok:
            return 420
        }
    }

    private var isRefreshingFocused: Bool {
        switch focus {
        case .claude: return appModel.isRefreshing
        case .grok: return appModel.isRefreshingGrok
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text(title)
                    .font(.title2)
                    .fontWeight(.bold)

                Spacer()

                Button(action: {
                    Task {
                        switch focus {
                        case .claude:
                            await appModel.refreshUsage(forceRefresh: true)
                        case .grok:
                            await appModel.refreshGrokUsage()
                        }
                    }
                }) {
                    if isRefreshingFocused {
                        ProgressView()
                            .controlSize(.small)
                    } else {
                        Image(systemName: "arrow.clockwise")
                    }
                }
                .buttonStyle(.plain)
                .disabled(isRefreshingFocused)
                .help("Refresh usage data")
                .keyboardShortcut("r", modifiers: .command)
            }
            .padding()

            Divider()

            switch focus {
            case .claude:
                claudeContent
            case .grok:
                grokContent
            }

            Divider()

            HStack {
                Button("Settings") {
                    openSettingsFront()
                }
                .buttonStyle(.plain)
                .keyboardShortcut(",", modifiers: .command)
                .accessibilityLabel("Open settings window")

                Spacer()

                Button("Quit") {
                    NSApplication.shared.terminate(nil)
                }
                .buttonStyle(.plain)
                .keyboardShortcut("q", modifiers: .command)
                .accessibilityLabel("Quit application")
            }
            .padding()
        }
        .frame(width: 320, height: popoverHeight)
        .background(Color(nsColor: .windowBackgroundColor))
        .accessibilityElement(children: .contain)
        .accessibilityLabel(title)
    }

    @ViewBuilder
    private var claudeContent: some View {
        if let errorMessage = appModel.errorMessage {
            errorBanner(
                message: errorMessage,
                showsUpdateSessionKey: errorMessage.contains("invalid")
                    || errorMessage.contains("expired")
                    || errorMessage.contains("authentication")
            ) {
                Task { await appModel.refreshUsage(forceRefresh: true) }
            }
            Divider()
        }

        if let usageData = appModel.usageData {
            ScrollView {
                VStack(spacing: 16) {
                    UsageCardView(
                        title: "5-Hour Session",
                        usageLimit: usageData.sessionUsage,
                        icon: "gauge.with.dots.needle.67percent",
                        windowDuration: Constants.Pacing.sessionWindow
                    )

                    UsageCardView(
                        title: "Weekly Usage",
                        usageLimit: usageData.weeklyUsage,
                        icon: "calendar",
                        windowDuration: Constants.Pacing.weeklyWindow
                    )

                    if appModel.settings.isSonnetUsageShown, let sonnetUsage = usageData.sonnetUsage {
                        UsageCardView(
                            title: "Weekly Sonnet",
                            usageLimit: sonnetUsage,
                            icon: "sparkles",
                            windowDuration: Constants.Pacing.weeklyWindow
                        )
                    }
                }
                .padding()
            }
        } else {
            loadingState(text: "Loading usage data...")
        }
    }

    @ViewBuilder
    private var grokContent: some View {
        if let grokError = appModel.grokErrorMessage {
            errorBanner(message: grokError, showsUpdateSessionKey: false) {
                Task { await appModel.refreshGrokUsage() }
            }
            Divider()
        }

        if let grokUsage = appModel.grokUsageData {
            ScrollView {
                VStack(spacing: 16) {
                    UsageCardView(
                        title: "Plan Usage",
                        usageLimit: grokUsage.weeklyUsage,
                        icon: "cpu",
                        windowDuration: Constants.Pacing.weeklyWindow,
                        barColor: grokBarColor
                    )

                    if let monthlyUsage = grokUsage.monthlyUsage {
                        UsageCardView(
                            title: "Monthly Allowance",
                            usageLimit: monthlyUsage,
                            icon: "creditcard",
                            windowDuration: Constants.Pacing.monthlyWindow,
                            barColor: grokBarColor
                        )
                    }
                }
                .padding()
            }
        } else if appModel.grokErrorMessage == nil {
            loadingState(text: "Loading Grok usage...")
        } else {
            Spacer(minLength: 0)
        }
    }

    private func errorBanner(
        message: String,
        showsUpdateSessionKey: Bool,
        retry: @escaping () -> Void
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundColor(.orange)
                Text(message)
                    .font(.callout)
                    .foregroundColor(.primary)

                Spacer()
            }

            HStack(spacing: 8) {
                Button("Retry", action: retry)
                    .buttonStyle(.bordered)

                if showsUpdateSessionKey {
                    Button("Update Session Key") {
                        openSettingsFront()
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
        }
        .padding()
        .background(Color.orange.opacity(0.1))
    }

    private func loadingState(text: String) -> some View {
        VStack(spacing: 16) {
            ProgressView()
            Text(text)
                .font(.callout)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding()
    }

    private func openSettingsFront() {
        onRequestClose?()
        if let keyWindow = NSApp.keyWindow, keyWindow.level != .normal {
            keyWindow.orderOut(nil)
        }
        NSApp.activate(ignoringOtherApps: true)
        openSettings()
    }
}
