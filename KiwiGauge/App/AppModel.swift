import AppKit
import Foundation
import Observation

/// Main application model for SwiftUI-first architecture.
@MainActor
@Observable
final class AppModel {
    // MARK: - Published State

    var settings: AppSettings = .default {
        didSet {
            guard hasLoadedSettings else { return }
            scheduleSettingsSave(previous: oldValue)
        }
    }

    var usageData: UsageData?
    var grokUsageData: GrokUsageData?
    var grokBotUsage: UsageLimit?
    /// Settings selection, set by the popover so Settings opens on its provider.
    var settingsProvider: UsagePopoverFocus = .claude
    var settingsTabIndex = 0
    var isLoading: Bool = false
    var isRefreshing: Bool = false
    var isRefreshingGrok: Bool = false
    var errorMessage: String?
    var grokErrorMessage: String?
    var isSetupComplete: Bool = false
    var isReady: Bool = false
    var isGrokSignedIn: Bool = false
    /// Which provider popover content to show when a menu bar icon is clicked.
    var popoverFocus: UsagePopoverFocus = .claude

    // MARK: - Dependencies

    @ObservationIgnored private let settingsRepository: SettingsRepositoryProtocol
    @ObservationIgnored private let keychainRepository: KeychainRepositoryProtocol
    @ObservationIgnored private let usageService: UsageServiceProtocol
    @ObservationIgnored private let grokUsageService: GrokUsageServiceProtocol
    @ObservationIgnored private let grokAuthRepository: GrokAuthRepositoryProtocol
    @ObservationIgnored private let notificationService: NotificationServiceProtocol
    @ObservationIgnored private let sessionKeyImportService: SessionKeyImportServiceProtocol

    // MARK: - Private

    @ObservationIgnored private var refreshTask: Task<Void, Never>?
    @ObservationIgnored private var settingsSaveTask: Task<Void, Never>?
    @ObservationIgnored private var wakeTask: Task<Void, Never>?
    @ObservationIgnored private var hasLoadedSettings: Bool = false
    @ObservationIgnored private let refreshClock = ContinuousClock()

    // MARK: - Initialization

    init(
        settingsRepository: SettingsRepositoryProtocol = SettingsRepository(),
        keychainRepository: KeychainRepositoryProtocol = KeychainRepository(),
        usageService: UsageServiceProtocol? = nil,
        grokUsageService: GrokUsageServiceProtocol? = nil,
        grokAuthRepository: GrokAuthRepositoryProtocol = GrokAuthRepository(),
        notificationService: NotificationServiceProtocol? = nil,
        sessionKeyImportService: SessionKeyImportServiceProtocol = SessionKeyImportService()
    ) {
        self.settingsRepository = settingsRepository
        self.keychainRepository = keychainRepository
        self.sessionKeyImportService = sessionKeyImportService
        self.grokAuthRepository = grokAuthRepository

        let networkService = NetworkService()
        let cacheRepository = CacheRepository()
        let usageService = usageService ?? UsageService(
            networkService: networkService,
            cacheRepository: cacheRepository,
            keychainRepository: keychainRepository,
            settingsRepository: settingsRepository
        )
        self.usageService = usageService
        self.grokUsageService = grokUsageService ?? GrokUsageService()
        self.notificationService = notificationService ?? NotificationService(
            settingsRepository: settingsRepository
        )

        self.notificationService.setupDelegate()
    }

    // MARK: - Lifecycle

    func bootstrap() async {
        guard !isReady else { return }
        settings = await settingsRepository.load()
        hasLoadedSettings = true

        isSetupComplete = await keychainRepository.exists(account: "default")
        isGrokSignedIn = await grokAuthRepository.isSignedIn()
        isReady = true

        if isSetupComplete {
            await refreshUsage(forceRefresh: true)
            startRefreshLoop()
        } else if settings.isGrokUsageShown {
            await refreshGrokUsage()
            startRefreshLoop()
        }

        startWakeObserver()
    }

    // MARK: - Usage

    func refreshUsage(forceRefresh: Bool = false) async {
        if settings.isGrokUsageShown {
            Task { await refreshGrokUsage() }
        } else {
            grokUsageData = nil
            grokErrorMessage = nil
            isRefreshingGrok = false
        }

        guard isSetupComplete else {
            usageData = nil
            return
        }
        guard !isRefreshing else { return }

        if usageData == nil {
            isLoading = true
        }
        isRefreshing = true
        errorMessage = nil

        defer {
            isLoading = false
            isRefreshing = false
        }

        do {
            let data = try await usageService.fetchUsage(forceRefresh: forceRefresh)
            usageData = data
            await notificationService.evaluateThresholds(
                usageData: data,
                settings: settings
            )
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func refreshGrokUsage() async {
        guard settings.isGrokUsageShown else {
            grokUsageData = nil
            grokErrorMessage = nil
            isRefreshingGrok = false
            return
        }
        guard !isRefreshingGrok else { return }

        isRefreshingGrok = true
        grokErrorMessage = nil
        defer { isRefreshingGrok = false }

        isGrokSignedIn = await grokAuthRepository.isSignedIn()

        do {
            grokUsageData = try await grokUsageService.fetchUsage()
            isGrokSignedIn = true
            if settings.isGrokBotUsageShown || settings.isGrokBotMenuBarShown {
                grokBotUsage = try await grokUsageService.fetchBotUsage()
            }
        } catch let error as GrokUsageError {
            grokErrorMessage = error.localizedDescription
            switch error {
            case .notSignedIn, .authenticationFailed:
                isGrokSignedIn = false
            default:
                break
            }
        } catch {
            grokErrorMessage = error.localizedDescription
        }
    }

    func refreshGrokSignInStatus() async {
        isGrokSignedIn = await grokAuthRepository.isSignedIn()
    }

    // MARK: - Session Key

    func loadSessionKey() async -> String? {
        do {
            return try await keychainRepository.retrieve(account: "default")
        } catch KeychainError.notFound {
            return nil
        } catch {
            return nil
        }
    }

    func validateAndSaveSessionKey(_ rawValue: String) async throws -> Bool {
        let sessionKey = try SessionKey(rawValue)
        let isValid = try await usageService.validateSessionKey(sessionKey)

        guard isValid else {
            return false
        }

        let organizations = try await usageService.fetchOrganizations(sessionKey: sessionKey)
        guard let firstOrg = organizations.first,
              let orgUUID = firstOrg.organizationUUID else {
            throw AppError.organizationNotFound
        }

        try await keychainRepository.save(sessionKey: sessionKey.value, account: "default")

        settings.cachedOrganizationId = orgUUID
        settings.isFirstLaunch = false
        isSetupComplete = true

        await refreshUsage(forceRefresh: true)
        startRefreshLoop()

        return true
    }

    func importAndSaveSessionKey() async throws -> ImportedSessionKey {
        let imported = try await sessionKeyImportService.importSessionKey()
        let isValid = try await validateAndSaveSessionKey(imported.value)

        guard isValid else {
            throw SessionKeyImportError.invalidImportedSessionKey
        }

        return imported
    }

    func clearSessionKey() async throws {
        try await keychainRepository.delete(account: "default")
        settings.cachedOrganizationId = nil
        settings.isFirstLaunch = true
        isSetupComplete = false
        usageData = nil
        errorMessage = nil
        startRefreshLoop()
    }

    /// Sets up the app for someone without a Claude account.
    func useGrokOnly() {
        settings.isGrokUsageShown = true
        settings.isClaudeUsageShown = false
    }

    // MARK: - Notifications

    func requestNotificationPermissionIfNeeded() async {
        let hasPermission = await notificationService.checkNotificationPermissions()
        if !hasPermission {
            _ = try? await notificationService.requestAuthorization()
        }
    }

    func checkNotificationPermissions() async -> Bool {
        await notificationService.checkNotificationPermissions()
    }

    func sendTestNotification() async throws {
        try await notificationService.sendThresholdNotification(
            percentage: 85.0,
            threshold: .warning,
            resetTime: Date().addingTimeInterval(3600),
            limitName: usageData?.primaryLimitName ?? UsageData.sessionLimitName
        )
    }

    // MARK: - Private

    private func scheduleSettingsSave(previous: AppSettings) {
        settingsSaveTask?.cancel()
        settingsSaveTask = Task {
            try? await settingsRepository.save(settings)
        }

        if previous.refreshInterval != settings.refreshInterval
            || previous.isGrokUsageShown != settings.isGrokUsageShown {
            startRefreshLoop()
        }

        if previous.isGrokUsageShown != settings.isGrokUsageShown
            || previous.isGrokBotUsageShown != settings.isGrokBotUsageShown
            || previous.isGrokBotMenuBarShown != settings.isGrokBotMenuBarShown {
            Task { await refreshGrokUsage() }
        }
    }

    private func startRefreshLoop() {
        refreshTask?.cancel()
        guard isSetupComplete || settings.isGrokUsageShown else { return }

        let interval = Duration.seconds(Int(settings.refreshInterval))
        refreshTask = Task { [weak self] in
            guard let self else { return }
            while !Task.isCancelled {
                try? await self.refreshClock.sleep(for: interval)
                await self.refreshUsage()
            }
        }
    }

    private func startWakeObserver() {
        wakeTask?.cancel()
        wakeTask = Task { [weak self] in
            guard let self else { return }
            for await _ in NSWorkspace.shared.notificationCenter.notifications(named: NSWorkspace.didWakeNotification) {
                await self.refreshUsage(forceRefresh: true)
            }
        }
    }

    // MARK: - Demo Mode

    #if DEBUG
    /// Applies demo state for App Store screenshots.
    /// Skips normal bootstrap and sets state directly.
    func applyDemoState(
        usageData: UsageData?,
        isSetupComplete: Bool,
        errorMessage: String?,
        isLoading: Bool
    ) {
        self.usageData = usageData
        self.isSetupComplete = isSetupComplete
        self.errorMessage = errorMessage
        self.isLoading = isLoading
        self.isReady = true
        self.hasLoadedSettings = true
        // Don't start refresh loop or wake observer in demo mode
    }
    #endif

}
