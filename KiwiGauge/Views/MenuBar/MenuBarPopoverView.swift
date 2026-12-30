//
//  MenuBarPopoverView.swift
//  KiwiGauge
//
//  Created by Edd on 2026-01-14.
//

import SwiftUI

/// Root view for the menu bar popover, switching between setup and usage.
struct MenuBarPopoverView: View {
    @Bindable var appModel: AppModel
    let onRequestClose: () -> Void

    var body: some View {
        switch appModel.popoverFocus {
        case .grok:
            UsagePopoverView(appModel: appModel, focus: .grok, onRequestClose: onRequestClose)
        case .claude:
            if appModel.isSetupComplete {
                UsagePopoverView(appModel: appModel, focus: .claude, onRequestClose: onRequestClose)
            } else {
                SetupWizardView(appModel: appModel, onRequestClose: onRequestClose)
            }
        }
    }
}
