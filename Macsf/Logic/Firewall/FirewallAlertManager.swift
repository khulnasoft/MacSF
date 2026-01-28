//
//  FirewallAlertManager.swift
//  Macsf
//
//  Firewall alert system inspired by LuLu
//  Created by Security Enhancement on 1/28/26.
//

import Foundation
import SwiftUI
import Combine

// MARK: - Firewall Alert Manager
@MainActor
class FirewallAlertManager: ObservableObject {
    static let shared = FirewallAlertManager()
    
    // MARK: - Published Properties
    @Published var pendingAlerts: [FirewallEvent] = []
    @Published var currentAlert: FirewallEvent?
    @Published var alertHistory: [FirewallEvent] = []
    @Published var showAlerts: Bool = true
    @Published var autoAllowApple: Bool = true
    @Published var autoAllowAppStore: Bool = true
    @Published var defaultTimeout: TimeInterval = 60.0
    @Published var maxPendingAlerts: Int = 10
    
    // MARK: - Private Properties
    private var alertTimers: [UUID: Timer] = [:]
    private var cancellables = Set<AnyCancellable>()
    private let firewallManager = FirewallManager.shared
    
    // MARK: - Initialization
    private init() {
        setupBindings()
        loadSettings()
    }
    
    // MARK: - Alert Management
    func showAlert(for event: FirewallEvent) {
        // Check if alerts are enabled
        guard showAlerts else {
            // Auto-deny if alerts are disabled
            handleAutoDecision(for: event, decision: .block)
            return
        }
        
        // Check for auto-allow conditions
        if shouldAutoAllow(event: event) {
            handleAutoDecision(for: event, decision: .allow)
            return
        }
        
        // Add to pending alerts
        pendingAlerts.append(event)
        
        // Limit pending alerts
        if pendingAlerts.count > maxPendingAlerts {
            let oldestAlert = pendingAlerts.removeFirst()
            handleAutoDecision(for: oldestAlert, decision: .block)
        }
        
        // Show next alert if none is currently shown
        if currentAlert == nil {
            showNextAlert()
        }
    }
    
    private func showNextAlert() {
        guard !pendingAlerts.isEmpty else { return }
        
        currentAlert = pendingAlerts.removeFirst()
        
        // Set up timeout timer
        let timer = Timer.scheduledTimer(withTimeInterval: defaultTimeout, repeats: false) { [weak self] _ in
            if let alert = self?.currentAlert {
                self?.handleTimeout(for: alert)
            }
        }
        
        alertTimers[currentAlert!.id] = timer
        
        // Show the alert window
        presentAlertWindow(for: currentAlert!)
    }
    
    private func presentAlertWindow(for event: FirewallEvent) {
        // Create and show the alert window
        let alertWindow = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 480, height: 400),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        
        alertWindow.title = "Firewall Alert"
        alertWindow.level = .floating
        alertWindow.center()
        alertWindow.makeKeyAndOrderFront(nil)
        
        let alertView = FirewallAlertView(
            event: event,
            onAllow: { [weak self] rule in
                self?.handleAllow(for: event, rule: rule)
                alertWindow.close()
            },
            onBlock: { [weak self] rule in
                self?.handleBlock(for: event, rule: rule)
                alertWindow.close()
            },
            onShowDetails: { [weak self] in
                self?.showDetails(for: event)
            }
        )
        
        alertWindow.contentView = NSHostingView(rootView: alertView)
    }
    
    // MARK: - Alert Actions
    private func handleAllow(for event: FirewallEvent, rule: FirewallRule?) {
        // Cancel timeout timer
        alertTimers[event.id]?.invalidate()
        alertTimers.removeValue(forKey: event.id)
        
        // Add rule if provided
        if let rule = rule {
            firewallManager.addRule(rule)
        }
        
        // Update event with user decision
        var updatedEvent = event
        updatedEvent.userDecision = .allow
        alertHistory.append(updatedEvent)
        
        // Log the decision
        LogInfo("User allowed connection: \(event.processName) -> \(event.endpointAddr)", 
                file: #file, function: #function, line: #line)
        
        // Clear current alert and show next
        currentAlert = nil
        showNextAlert()
    }
    
    private func handleBlock(for event: FirewallEvent, rule: FirewallRule?) {
        // Cancel timeout timer
        alertTimers[event.id]?.invalidate()
        alertTimers.removeValue(forKey: event.id)
        
        // Add rule if provided
        if let rule = rule {
            firewallManager.addRule(rule)
        }
        
        // Update event with user decision
        var updatedEvent = event
        updatedEvent.userDecision = .block
        alertHistory.append(updatedEvent)
        
        // Log the decision
        LogInfo("User blocked connection: \(event.processName) -> \(event.endpointAddr)", 
                file: #file, function: #function, line: #line)
        
        // Clear current alert and show next
        currentAlert = nil
        showNextAlert()
    }
    
    private func handleTimeout(for event: FirewallEvent) {
        // Auto-deny on timeout
        handleAutoDecision(for: event, decision: .block)
        
        // Clear current alert and show next
        currentAlert = nil
        showNextAlert()
    }
    
    private func handleAutoDecision(for event: FirewallEvent, decision: FirewallAction) {
        var updatedEvent = event
        updatedEvent.userDecision = decision
        alertHistory.append(updatedEvent)
        
        // Log the auto decision
        LogInfo("Auto-\(decision.displayName) connection: \(event.processName) -> \(event.endpointAddr)", 
                file: #file, function: #function, line: #line)
    }
    
    private func showDetails(for event: FirewallEvent) {
        // Show detailed information about the event
        // This could open a separate detail window or sheet
        LogInfo("Showing details for firewall event: \(event.processName)", 
                file: #file, function: #function, line: #line)
    }
    
    // MARK: - Auto-Allow Logic
    private func shouldAutoAllow(event: FirewallEvent) -> Bool {
        // Auto-allow Apple signed apps
        if autoAllowApple, let csInfo = event.csInfo, csInfo.signer == .apple {
            return true
        }
        
        // Auto-allow App Store apps
        if autoAllowAppStore, let csInfo = event.csInfo, csInfo.signer == .appstore {
            return true
        }
        
        // Check for existing matching rules
        if let action = firewallManager.shouldAllowConnection(
            processName: event.processName,
            processPath: event.processPath,
            processId: event.processId,
            endpointAddr: event.endpointAddr,
            endpointHost: event.endpointHost,
            endpointPort: event.endpointPort,
            protocol: event.protocol
        ) {
            return action == .allow
        }
        
        return false
    }
    
    // MARK: - Settings Management
    private func loadSettings() {
        showAlerts = UserDefaults.standard.bool(forKey: "firewall.alerts.showAlerts")
        autoAllowApple = UserDefaults.standard.bool(forKey: "firewall.alerts.autoAllowApple")
        autoAllowAppStore = UserDefaults.standard.bool(forKey: "firewall.alerts.autoAllowAppStore")
        defaultTimeout = UserDefaults.standard.double(forKey: "firewall.alerts.defaultTimeout")
        maxPendingAlerts = UserDefaults.standard.integer(forKey: "firewall.alerts.maxPendingAlerts")
        
        // Set defaults if not set
        if defaultTimeout == 0 {
            defaultTimeout = 60.0
        }
        if maxPendingAlerts == 0 {
            maxPendingAlerts = 10
        }
    }
    
    func saveSettings() {
        UserDefaults.standard.set(showAlerts, forKey: "firewall.alerts.showAlerts")
        UserDefaults.standard.set(autoAllowApple, forKey: "firewall.alerts.autoAllowApple")
        UserDefaults.standard.set(autoAllowAppStore, forKey: "firewall.alerts.autoAllowAppStore")
        UserDefaults.standard.set(defaultTimeout, forKey: "firewall.alerts.defaultTimeout")
        UserDefaults.standard.set(maxPendingAlerts, forKey: "firewall.alerts.maxPendingAlerts")
    }
    
    // MARK: - Alert History Management
    func clearAlertHistory() {
        alertHistory.removeAll()
        LogInfo("Cleared firewall alert history", file: #file, function: #function, line: #line)
    }
    
    func getAlertHistory(filter: EventFilter? = nil) -> [FirewallEvent] {
        guard let filter = filter else {
            return alertHistory
        }
        
        return alertHistory.filter { $0.matches(filter: filter) }
    }
    
    func getAlertStatistics() -> AlertStatistics {
        return AlertStatistics(
            totalAlerts: alertHistory.count,
            allowedAlerts: alertHistory.filter { $0.userDecision == .allow }.count,
            blockedAlerts: alertHistory.filter { $0.userDecision == .block }.count,
            timeoutAlerts: alertHistory.filter { $0.userDecision == nil }.count,
            autoAllowedAlerts: alertHistory.filter { 
                $0.userDecision == .allow && shouldAutoAllow(event: $0) 
            }.count,
            generatedAt: Date()
        )
    }
    
    // MARK: - Bulk Operations
    func dismissAllPendingAlerts() {
        // Auto-deny all pending alerts
        for alert in pendingAlerts {
            handleAutoDecision(for: alert, decision: .block)
        }
        
        pendingAlerts.removeAll()
        
        // Cancel current alert timer
        if let currentAlert = currentAlert {
            alertTimers[currentAlert.id]?.invalidate()
            alertTimers.removeValue(forKey: currentAlert.id)
            handleAutoDecision(for: currentAlert, decision: .block)
        }
        
        self.currentAlert = nil
        
        LogInfo("Dismissed all pending firewall alerts", file: #file, function: #function, line: #line)
    }
    
    // MARK: - Setup
    private func setupBindings() {
        // Watch for changes in firewall settings
        NotificationCenter.default.publisher(for: UserDefaults.didChangeNotification)
            .sink { [weak self] _ in
                self?.loadSettings()
            }
            .store(in: &cancellables)
    }
    
    deinit {
        // Clean up timers
        for timer in alertTimers.values {
            timer.invalidate()
        }
    }
}

// MARK: - Alert Statistics
struct AlertStatistics: Codable {
    let totalAlerts: Int
    let allowedAlerts: Int
    let blockedAlerts: Int
    let timeoutAlerts: Int
    let autoAllowedAlerts: Int
    let generatedAt: Date
    
    var allowRate: Double {
        guard totalAlerts > 0 else { return 0 }
        return Double(allowedAlerts) / Double(totalAlerts) * 100
    }
    
    var blockRate: Double {
        guard totalAlerts > 0 else { return 0 }
        return Double(blockedAlerts) / Double(totalAlerts) * 100
    }
    
    var autoAllowRate: Double {
        guard totalAlerts > 0 else { return 0 }
        return Double(autoAllowedAlerts) / Double(totalAlerts) * 100
    }
}

// MARK: - Alert Preferences
struct AlertPreferences: Codable {
    var showAlerts: Bool = true
    var autoAllowApple: Bool = true
    var autoAllowAppStore: Bool = true
    var defaultTimeout: TimeInterval = 60.0
    var maxPendingAlerts: Int = 10
    var showProcessDetails: Bool = true
    var showEndpointDetails: Bool = true
    var showCodeSigningInfo: Bool = true
    var enableSounds: Bool = true
    var enableNotifications: Bool = true
    
    static let `default` = AlertPreferences()
}

// MARK: - Alert Templates
struct AlertTemplate {
    let name: String
    let description: String
    let action: FirewallAction
    let scope: FirewallScope
    let duration: RuleDuration
    let conditions: [AlertCondition]
    
    enum RuleDuration {
        case untilRestart
        case for5Minutes
        case for1Hour
        case for1Day
        case forever
        
        var timeInterval: TimeInterval? {
            switch self {
            case .untilRestart: return nil
            case .for5Minutes: return 300
            case .for1Hour: return 3600
            case .for1Day: return 86400
            case .forever: return nil
            }
        }
    }
    
    enum AlertCondition {
        case processName(String)
        case processPath(String)
        case endpointAddr(String)
        case endpointHost(String)
        case signer(CodeSigningInfo.Signer)
        case protocol(FirewallProtocol)
    }
}

// MARK: - Predefined Alert Templates
extension AlertTemplate {
    static let allowSafari = AlertTemplate(
        name: "Allow Safari",
        description: "Allow Safari to access any website",
        action: .allow,
        scope: .process,
        duration: .forever,
        conditions: [.processName("Safari")]
    )
    
    static let blockUnknown = AlertTemplate(
        name: "Block Unknown",
        description: "Block connections from unsigned applications",
        action: .block,
        scope: .process,
        duration: .untilRestart,
        conditions: [.signer(.none)]
    )
    
    static let allowDNS = AlertTemplate(
        name: "Allow DNS",
        description: "Allow DNS queries on port 53",
        action: .allow,
        scope: .endpoint,
        duration: .forever,
        conditions: [.endpointPort("53"), .protocol(.udp)]
    )
}
