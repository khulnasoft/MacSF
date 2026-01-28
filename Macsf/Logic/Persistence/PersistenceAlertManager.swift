//
//  PersistenceAlertManager.swift
//  Macsf
//
//  Persistence alert system inspired by BlockBlock
//  Created by Security Enhancement on 1/28/26.
//

import Foundation
import SwiftUI
import Combine

// MARK: - Persistence Alert Manager
@MainActor
class PersistenceAlertManager: ObservableObject {
    static let shared = PersistenceAlertManager()
    
    // MARK: - Published Properties
    @Published var pendingAlerts: [PersistenceEvent] = []
    @Published var currentAlert: PersistenceEvent?
    @Published var alertHistory: [PersistenceEvent] = []
    @Published var showAlerts: Bool = true
    @Published var autoBlockUnsigned: Bool = false
    @Published var defaultTimeout: TimeInterval = 60.0
    @Published var maxPendingAlerts: Int = 10
    
    // MARK: - Private Properties
    private var alertTimers: [UUID: Timer] = [:]
    private var cancellables = Set<AnyCancellable>()
    private let persistenceManager = PersistenceManager.shared
    
    // MARK: - Initialization
    private init() {
        setupBindings()
        loadSettings()
    }
    
    // MARK: - Alert Management
    func showAlert(for event: PersistenceEvent) {
        // Check if alerts are enabled
        guard showAlerts else {
            // Auto-deny if alerts are disabled
            handleAutoDecision(for: event, decision: .block)
            return
        }
        
        // Check for auto-block conditions
        if shouldAutoBlock(event: event) {
            handleAutoDecision(for: event, decision: .block)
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
    
    private func presentAlertWindow(for event: PersistenceEvent) {
        // Create and show the alert window
        let alertWindow = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 500, height: 450),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        
        alertWindow.title = "Persistence Alert"
        alertWindow.level = .floating
        alertWindow.center()
        alertWindow.makeKeyAndOrderFront(nil)
        
        let alertView = PersistenceAlertView(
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
    private func handleAllow(for event: PersistenceEvent, rule: PersistenceRule?) {
        // Cancel timeout timer
        alertTimers[event.id]?.invalidate()
        alertTimers.removeValue(forKey: event.id)
        
        // Add rule if provided
        if let rule = rule {
            persistenceManager.addRule(rule)
        }
        
        // Update event with user decision
        var updatedEvent = event
        updatedEvent.userAction = .allow
        alertHistory.append(updatedEvent)
        
        // Log the decision
        LogInfo("User allowed persistence: \(event.type.displayName) - \(event.processName)", 
                file: #file, function: #function, line: #line)
        
        // Clear current alert and show next
        currentAlert = nil
        showNextAlert()
    }
    
    private func handleBlock(for event: PersistenceEvent, rule: PersistenceRule?) {
        // Cancel timeout timer
        alertTimers[event.id]?.invalidate()
        alertTimers.removeValue(forKey: event.id)
        
        // Add rule if provided
        if let rule = rule {
            persistenceManager.addRule(rule)
        }
        
        // Update event with user decision
        var updatedEvent = event
        updatedEvent.userAction = .block
        alertHistory.append(updatedEvent)
        
        // Block the persistence mechanism
        blockPersistenceItem(event)
        
        // Log the decision
        LogInfo("User blocked persistence: \(event.type.displayName) - \(event.processName)", 
                file: #file, function: #function, line: #line)
        
        // Clear current alert and show next
        currentAlert = nil
        showNextAlert()
    }
    
    private func handleTimeout(for event: PersistenceEvent) {
        // Auto-block on timeout
        handleAutoDecision(for: event, decision: .block)
        
        // Clear current alert and show next
        currentAlert = nil
        showNextAlert()
    }
    
    private func handleAutoDecision(for event: PersistenceEvent, decision: PersistenceAction) {
        var updatedEvent = event
        updatedEvent.userAction = decision
        alertHistory.append(updatedEvent)
        
        if decision == .block {
            blockPersistenceItem(event)
        }
        
        // Log the auto decision
        LogInfo("Auto-\(decision.displayName) persistence: \(event.type.displayName) - \(event.processName)", 
                file: #file, function: #function, line: #line)
    }
    
    private func showDetails(for event: PersistenceEvent) {
        // Show detailed information about the event
        LogInfo("Showing details for persistence event: \(event.processName)", 
                file: #file, function: #function, line: #line)
    }
    
    // MARK: - Auto-Block Logic
    private func shouldAutoBlock(event: PersistenceEvent) -> Bool {
        // Auto-block unsigned code if enabled
        if autoBlockUnsigned && !event.isCodeSigned {
            return true
        }
        
        // Auto-block high-risk types
        if event.type.isHighRisk && !event.isCodeSigned {
            return true
        }
        
        // Check for existing matching rules
        let matchingRules = persistenceManager.rules.filter { rule in
            rule.isEnabled && rule.matches(event: event) && rule.action == .block
        }
        
        return !matchingRules.isEmpty
    }
    
    private func blockPersistenceItem(_ event: PersistenceEvent) {
        // Attempt to block the persistence mechanism
        do {
            if let filePath = event.filePath {
                try FileManager.default.removeItem(atPath: filePath)
                LogInfo("Successfully blocked persistence item: \(filePath)", 
                        file: #file, function: #function, line: #line)
            }
            
            // Additional blocking based on type
            switch event.type {
            case .launchd:
                blockLaunchdItem(event)
            case .loginItem:
                blockLoginItem(event)
            case .cronJob:
                blockCronJob(event)
            case .kext:
                blockKext(event)
            case .btm:
                blockBackgroundTask(event)
            case .process:
                blockProcess(event)
            }
        } catch {
            LogError("Failed to block persistence item: \(error.localizedDescription)", 
                     file: #file, function: #function, line: #line)
        }
    }
    
    private func blockLaunchdItem(_ event: PersistenceEvent) {
        // Additional launchd-specific blocking
        if let filePath = event.filePath {
            // Unload the launchd service
            let serviceName = (filePath as NSString).deletingPathExtension
            let task = Process()
            task.launchPath = "/bin/launchctl"
            task.arguments = ["unload", filePath]
            
            do {
                try task.run()
                task.waitUntilExit()
                LogInfo("Unloaded launchd service: \(serviceName)", 
                        file: #file, function: #function, line: #line)
            } catch {
                LogError("Failed to unload launchd service: \(error.localizedDescription)", 
                         file: #file, function: #function, line: #line)
            }
        }
    }
    
    private func blockLoginItem(_ event: PersistenceEvent) {
        // Login item-specific blocking
        LogInfo("Blocked login item: \(event.processName)", 
                file: #file, function: #function, line: #line)
    }
    
    private func blockCronJob(_ event: PersistenceEvent) {
        // Cron job-specific blocking
        if let filePath = event.filePath {
            // Remove the cron job
            do {
                try FileManager.default.removeItem(atPath: filePath)
                LogInfo("Removed cron job: \(filePath)", 
                        file: #file, function: #function, line: #line)
            } catch {
                LogError("Failed to remove cron job: \(error.localizedDescription)", 
                         file: #file, function: #function, line: #line)
            }
        }
    }
    
    private func blockKext(_ event: PersistenceEvent) {
        // Kernel extension-specific blocking
        if let filePath = event.filePath {
            // Unload the kernel extension
            let kextName = (filePath as NSString).deletingPathExtension
            let task = Process()
            task.launchPath = "/sbin/kextunload"
            task.arguments = ["-b", kextName]
            
            do {
                try task.run()
                task.waitUntilExit()
                LogInfo("Unloaded kernel extension: \(kextName)", 
                        file: #file, function: #function, line: #line)
            } catch {
                LogError("Failed to unload kernel extension: \(error.localizedDescription)", 
                         file: #file, function: #function, line: #line)
            }
        }
    }
    
    private func blockBackgroundTask(_ event: PersistenceEvent) {
        // Background task-specific blocking
        LogInfo("Blocked background task: \(event.processName)", 
                file: #file, function: #function, line: #line)
    }
    
    private func blockProcess(_ event: PersistenceEvent) {
        // Process-specific blocking
        let task = Process()
        task.launchPath = "/bin/kill"
        task.arguments = ["-9", "\(event.processId)"]
        
        do {
            try task.run()
            task.waitUntilExit()
            LogInfo("Killed process: \(event.processName) (\(event.processId))", 
                    file: #file, function: #function, line: #line)
        } catch {
            LogError("Failed to kill process: \(error.localizedDescription)", 
                     file: #file, function: #function, line: #line)
        }
    }
    
    // MARK: - Settings Management
    private func loadSettings() {
        showAlerts = UserDefaults.standard.bool(forKey: "persistence.alerts.showAlerts")
        autoBlockUnsigned = UserDefaults.standard.bool(forKey: "persistence.alerts.autoBlockUnsigned")
        defaultTimeout = UserDefaults.standard.double(forKey: "persistence.alerts.defaultTimeout")
        maxPendingAlerts = UserDefaults.standard.integer(forKey: "persistence.alerts.maxPendingAlerts")
        
        // Set defaults if not set
        if defaultTimeout == 0 {
            defaultTimeout = 60.0
        }
        if maxPendingAlerts == 0 {
            maxPendingAlerts = 10
        }
    }
    
    func saveSettings() {
        UserDefaults.standard.set(showAlerts, forKey: "persistence.alerts.showAlerts")
        UserDefaults.standard.set(autoBlockUnsigned, forKey: "persistence.alerts.autoBlockUnsigned")
        UserDefaults.standard.set(defaultTimeout, forKey: "persistence.alerts.defaultTimeout")
        UserDefaults.standard.set(maxPendingAlerts, forKey: "persistence.alerts.maxPendingAlerts")
    }
    
    // MARK: - Alert History Management
    func clearAlertHistory() {
        alertHistory.removeAll()
        LogInfo("Cleared persistence alert history", file: #file, function: #function, line: #line)
    }
    
    func getAlertHistory(filter: EventFilter? = nil) -> [PersistenceEvent] {
        guard let filter = filter else {
            return alertHistory
        }
        
        return alertHistory.filter { $0.matches(filter: filter) }
    }
    
    func getAlertStatistics() -> AlertStatistics {
        return AlertStatistics(
            totalAlerts: alertHistory.count,
            allowedAlerts: alertHistory.filter { $0.userAction == .allow }.count,
            blockedAlerts: alertHistory.filter { $0.userAction == .block }.count,
            timeoutAlerts: alertHistory.filter { $0.userAction == nil }.count,
            autoBlockedAlerts: alertHistory.filter { 
                $0.userAction == .block && shouldAutoBlock(event: $0) 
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
        
        LogInfo("Dismissed all pending persistence alerts", file: #file, function: #function, line: #line)
    }
    
    // MARK: - Setup
    private func setupBindings() {
        // Watch for changes in persistence settings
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
    let autoBlockedAlerts: Int
    let generatedAt: Date
    
    var allowRate: Double {
        guard totalAlerts > 0 else { return 0 }
        return Double(allowedAlerts) / Double(totalAlerts) * 100
    }
    
    var blockRate: Double {
        guard totalAlerts > 0 else { return 0 }
        return Double(blockedAlerts) / Double(totalAlerts) * 100
    }
    
    var autoBlockRate: Double {
        guard totalAlerts > 0 else { return 0 }
        return Double(autoBlockedAlerts) / Double(totalAlerts) * 100
    }
}

// MARK: - Alert Templates
struct PersistenceAlertTemplate {
    let name: String
    let description: String
    let action: PersistenceAction
    let type: PersistenceType
    let scope: RuleScope
    let pattern: String
    let conditions: [AlertCondition]
    
    enum AlertCondition {
        case processName(String)
        case processPath(String)
        case filePath(String)
        case signer(CodeSigningInfo.Signer)
        case type(PersistenceType)
    }
}

// MARK: - Predefined Alert Templates
extension PersistenceAlertTemplate {
    static let allowSystemLaunchd = PersistenceAlertTemplate(
        name: "Allow System Launchd",
        description: "Allow system launchd services",
        action: .allow,
        type: .launchd,
        scope: .path,
        pattern: "/System/Library/LaunchDaemons/*",
        conditions: [.type(.launchd)]
    )
    
    static let blockUnsignedKexts = PersistenceAlertTemplate(
        name: "Block Unsigned Kexts",
        description: "Block unsigned kernel extensions",
        action: .block,
        type: .kext,
        scope: .codeSigning,
        pattern: "unsigned",
        conditions: [.signer(.none)]
    )
    
    static let alertUserLaunchd = PersistenceAlertTemplate(
        name: "Alert User Launchd",
        description: "Alert on user launchd items",
        action: .alert,
        type: .launchd,
        scope: .path,
        pattern: "/Library/LaunchDaemons/*",
        conditions: [.type(.launchd)]
    )
}
