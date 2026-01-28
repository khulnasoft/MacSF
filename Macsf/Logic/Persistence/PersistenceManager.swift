//
//  PersistenceManager.swift
//  Macsf
//
//  Persistence monitoring system inspired by BlockBlock
//  Created by Security Enhancement on 1/28/26.
//

import Foundation
import SwiftUI
import Combine

@MainActor
class PersistenceManager: ObservableObject {
    static let shared = PersistenceManager()
    
    // MARK: - Published Properties
    @Published var isEnabled: Bool = false
    @Published var rules: [PersistenceRule] = []
    @Published var events: [PersistenceEvent] = []
    @Published var monitors: [PersistenceMonitor] = []
    @Published var alertsEnabled: Bool = true
    @Published var autoBlockUnsigned: Bool = false
    @Published var showNotifications: Bool = true
    @Published var logLevel: LogLevel = .info
    
    // MARK: - Private Properties
    private let rulesURL: URL
    private let eventsURL: URL
    private let maxEvents: Int = 1000
    private var cancellables = Set<AnyCancellable>()
    private var fileMonitor: FileMonitor?
    
    // MARK: - Initialization
    private init() {
        let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        let macsfPath = documentsPath.appendingPathComponent("MacSF")
        let persistencePath = macsfPath.appendingPathComponent("Persistence")
        
        // Create directories if they don't exist
        try? FileManager.default.createDirectory(at: persistencePath, withIntermediateDirectories: true)
        
        rulesURL = persistencePath.appendingPathComponent("rules.json")
        eventsURL = persistencePath.appendingPathComponent("events.json")
        
        loadRules()
        loadEvents()
        setupMonitors()
    }
    
    // MARK: - Persistence Control
    func enablePersistenceMonitoring() {
        isEnabled = true
        startMonitoring()
        LogInfo("Persistence monitoring enabled", file: #file, function: #function, line: #line)
        saveRules()
    }
    
    func disablePersistenceMonitoring() {
        isEnabled = false
        stopMonitoring()
        LogInfo("Persistence monitoring disabled", file: #file, function: #function, line: #line)
        saveRules()
    }
    
    func togglePersistenceMonitoring() {
        if isEnabled {
            disablePersistenceMonitoring()
        } else {
            enablePersistenceMonitoring()
        }
    }
    
    // MARK: - Rule Management
    func addRule(_ rule: PersistenceRule) {
        rules.append(rule)
        LogInfo("Added persistence rule: \(rule.name)", file: #file, function: #function, line: #line)
        saveRules()
    }
    
    func removeRule(_ rule: PersistenceRule) {
        rules.removeAll { $0.id == rule.id }
        LogInfo("Removed persistence rule: \(rule.name)", file: #file, function: #function, line: #line)
        saveRules()
    }
    
    func updateRule(_ rule: PersistenceRule) {
        if let index = rules.firstIndex(where: { $0.id == rule.id }) {
            rules[index] = rule
            LogInfo("Updated persistence rule: \(rule.name)", file: #file, function: #function, line: #line)
            saveRules()
        }
    }
    
    func toggleRule(_ rule: PersistenceRule) {
        var updatedRule = rule
        updatedRule.isEnabled.toggle()
        updateRule(updatedRule)
    }
    
    // MARK: - Event Management
    func addEvent(_ event: PersistenceEvent) {
        events.append(event)
        
        // Keep only the most recent events
        if events.count > maxEvents {
            events.removeFirst(events.count - maxEvents)
        }
        
        LogInfo("Added persistence event: \(event.type.displayName) - \(event.processName)", 
                file: #file, function: #function, line: #line)
        saveEvents()
        
        // Check for alerts
        if alertsEnabled && shouldAlert(for: event) {
            showAlert(for: event)
        }
    }
    
    func clearEvents() {
        events.removeAll()
        LogInfo("Cleared all persistence events", file: #file, function: #function, line: #line)
        saveEvents()
    }
    
    // MARK: - Monitoring Setup
    private func setupMonitors() {
        monitors = [
            LaunchdMonitor(),
            LoginItemMonitor(),
            CronJobMonitor(),
            KextMonitor(),
            BtmMonitor(),
            ProcessMonitor()
        ]
    }
    
    private func startMonitoring() {
        guard isEnabled else { return }
        
        fileMonitor = FileMonitor()
        
        for monitor in monitors {
            monitor.start { [weak self] event in
                self?.handlePersistenceEvent(event)
            }
        }
        
        LogInfo("Started persistence monitoring", file: #file, function: #function, line: #line)
    }
    
    private func stopMonitoring() {
        fileMonitor?.stop()
        fileMonitor = nil
        
        for monitor in monitors {
            monitor.stop()
        }
        
        LogInfo("Stopped persistence monitoring", file: #file, function: #function, line: #line)
    }
    
    // MARK: - Event Handling
    private func handlePersistenceEvent(_ event: PersistenceEvent) {
        // Check if event matches any rules
        let matchingRules = rules.filter { rule in
            rule.isEnabled && rule.matches(event: event)
        }
        
        if let rule = matchingRules.first {
            // Apply rule action
            switch rule.action {
            case .allow:
                event.userAction = .allow
                LogInfo("Allowed persistence event by rule: \(rule.name)", 
                        file: #file, function: #function, line: #line)
                
            case .block:
                event.userAction = .block
                blockPersistenceEvent(event)
                LogInfo("Blocked persistence event by rule: \(rule.name)", 
                        file: #file, function: #function, line: #line)
                
            case .alert:
                event.userAction = .alert
                showAlert(for: event)
                LogInfo("Alerted for persistence event by rule: \(rule.name)", 
                        file: #file, function: #function, line: #line)
            }
        } else {
            // Default behavior - check auto-block settings
            if autoBlockUnsigned && !event.isCodeSigned {
                event.userAction = .block
                blockPersistenceEvent(event)
            } else {
                event.userAction = .alert
                showAlert(for: event)
            }
        }
        
        addEvent(event)
    }
    
    private func blockPersistenceEvent(_ event: PersistenceEvent) {
        // Attempt to block the persistence mechanism
        do {
            if let filePath = event.filePath {
                try FileManager.default.removeItem(atPath: filePath)
                LogInfo("Successfully blocked persistence item: \(filePath)", 
                        file: #file, function: #function, line: #line)
            }
        } catch {
            LogError("Failed to block persistence item: \(error.localizedDescription)", 
                     file: #file, function: #function, line: #line)
        }
    }
    
    private func shouldAlert(for event: PersistenceEvent) -> Bool {
        // Don't alert if already handled
        guard event.userAction == nil else { return false }
        
        // Alert for unsigned code or suspicious activity
        return !event.isCodeSigned || event.type.isHighRisk
    }
    
    private func showAlert(for event: PersistenceEvent) {
        // Show persistence alert
        let alert = PersistenceAlertManager.shared
        alert.showAlert(for: event)
    }
    
    // MARK: - Statistics
    var totalRules: Int {
        return rules.count
    }
    
    var activeRules: Int {
        return rules.filter { $0.isEnabled }.count
    }
    
    var recentEvents: [PersistenceEvent] {
        let oneDayAgo = Date().addingTimeInterval(-86400)
        return events.filter { $0.timestamp >= oneDayAgo }
    }
    
    var blockedEvents: [PersistenceEvent] {
        return events.filter { $0.userAction == .block }
    }
    
    var highRiskEvents: [PersistenceEvent] {
        return events.filter { $0.type.isHighRisk }
    }
    
    // MARK: - Persistence
    private func loadRules() {
        guard FileManager.default.fileExists(atPath: rulesURL.path) else {
            loadDefaultRules()
            return
        }
        
        do {
            let data = try Data(contentsOf: rulesURL)
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            rules = try decoder.decode([PersistenceRule].self, from: data)
        } catch {
            LogError("Failed to load persistence rules: \(error)", file: #file, function: #function, line: #line)
            loadDefaultRules()
        }
    }
    
    private func saveRules() {
        do {
            let encoder = JSONEncoder()
            encoder.dateEncodingStrategy = .iso8601
            encoder.outputFormatting = .prettyPrinted
            let data = try encoder.encode(rules)
            try data.write(to: rulesURL)
        } catch {
            LogError("Failed to save persistence rules: \(error)", file: #file, function: #function, line: #line)
        }
    }
    
    private func loadEvents() {
        guard FileManager.default.fileExists(atPath: eventsURL.path) else { return }
        
        do {
            let data = try Data(contentsOf: eventsURL)
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            events = try decoder.decode([PersistenceEvent].self, from: data)
        } catch {
            LogError("Failed to load persistence events: \(error)", file: #file, function: #function, line: #line)
        }
    }
    
    private func saveEvents() {
        do {
            let encoder = JSONEncoder()
            encoder.dateEncodingStrategy = .iso8601
            encoder.outputFormatting = .prettyPrinted
            let data = try encoder.encode(events)
            try data.write(to: eventsURL)
        } catch {
            LogError("Failed to save persistence events: \(error)", file: #file, function: #function, line: #line)
        }
    }
    
    // MARK: - Default Rules
    private func loadDefaultRules() {
        rules = [
            // Allow system launchd items
            PersistenceRule(
                name: "Allow System Launchd Items",
                action: .allow,
                type: .launchd,
                scope: .path,
                pattern: "/System/Library/LaunchDaemons/*",
                isEnabled: true
            ),
            
            // Alert on user launchd items
            PersistenceRule(
                name: "Alert on User Launchd Items",
                action: .alert,
                type: .launchd,
                scope: .path,
                pattern: "/Library/LaunchDaemons/*",
                isEnabled: true
            ),
            
            // Block unsigned kernel extensions
            PersistenceRule(
                name: "Block Unsigned Kexts",
                action: .block,
                type: .kext,
                scope: .codeSigning,
                pattern: "unsigned",
                isEnabled: true
            ),
            
            // Alert on login items
            PersistenceRule(
                name: "Alert on Login Items",
                action: .alert,
                type: .loginItem,
                scope: .all,
                pattern: "*",
                isEnabled: true
            )
        ]
        
        saveRules()
    }
}

// MARK: - Extensions
extension PersistenceManager {
    // Export rules to file
    func exportRules(to url: URL) throws {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = .prettyPrinted
        let data = try encoder.encode(rules)
        try data.write(to: url)
    }
    
    // Import rules from file
    func importRules(from url: URL) throws {
        let data = try Data(contentsOf: url)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let importedRules = try decoder.decode([PersistenceRule].self, from: data)
        
        // Merge with existing rules, avoiding duplicates
        for rule in importedRules {
            if !rules.contains(where: { $0.id == rule.id }) {
                rules.append(rule)
            }
        }
        
        saveRules()
    }
    
    // Reset to defaults
    func resetToDefaults() {
        rules.removeAll()
        loadDefaultRules()
        LogInfo("Reset persistence rules to defaults", file: #file, function: #function, line: #line)
    }
}
