//
//  FirewallManager.swift
//  Macsf
//
//  Core firewall management system inspired by LuLu
//  Created by Security Enhancement on 1/28/26.
//

import Foundation
import SwiftUI
import Combine

@MainActor
class FirewallManager: ObservableObject {
    static let shared = FirewallManager()
    
    // MARK: - Published Properties
    @Published var isEnabled: Bool = false
    @Published var rules: [FirewallRule] = []
    @Published var events: [FirewallEvent] = []
    @Published var isPassiveMode: Bool = false
    @Published var blockAllIncoming: Bool = false
    @Published var allowAppleSigned: Bool = true
    @Published var allowAppStore: Bool = true
    @Published var showNotifications: Bool = true
    @Published var logLevel: LogLevel = .info
    
    // MARK: - Private Properties
    private let rulesURL: URL
    private let eventsURL: URL
    private let maxEvents: Int = 1000
    private var cancellables = Set<AnyCancellable>()
    
    // MARK: - Initialization
    private init() {
        let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        let macsfPath = documentsPath.appendingPathComponent("MacSF")
        let firewallPath = macsfPath.appendingPathComponent("Firewall")
        
        // Create directories if they don't exist
        try? FileManager.default.createDirectory(at: firewallPath, withIntermediateDirectories: true)
        
        rulesURL = firewallPath.appendingPathComponent("rules.json")
        eventsURL = firewallPath.appendingPathComponent("events.json")
        
        loadRules()
        loadEvents()
        
        // Setup automatic cleanup
        setupEventCleanup()
    }
    
    // MARK: - Firewall Control
    func enableFirewall() {
        isEnabled = true
        LogInfo("Firewall enabled", file: #file, function: #function, line: #line)
        saveRules()
    }
    
    func disableFirewall() {
        isEnabled = false
        LogInfo("Firewall disabled", file: #file, function: #function, line: #line)
        saveRules()
    }
    
    func toggleFirewall() {
        if isEnabled {
            disableFirewall()
        } else {
            enableFirewall()
        }
    }
    
    // MARK: - Rule Management
    func addRule(_ rule: FirewallRule) {
        rules.append(rule)
        LogInfo("Added firewall rule: \(rule.name)", file: #file, function: #function, line: #line)
        saveRules()
    }
    
    func removeRule(_ rule: FirewallRule) {
        rules.removeAll { $0.id == rule.id }
        LogInfo("Removed firewall rule: \(rule.name)", file: #file, function: #function, line: #line)
        saveRules()
    }
    
    func updateRule(_ rule: FirewallRule) {
        if let index = rules.firstIndex(where: { $0.id == rule.id }) {
            rules[index] = rule
            LogInfo("Updated firewall rule: \(rule.name)", file: #file, function: #function, line: #line)
            saveRules()
        }
    }
    
    func toggleRule(_ rule: FirewallRule) {
        var updatedRule = rule
        updatedRule.isDisabled.toggle()
        updateRule(updatedRule)
    }
    
    // MARK: - Event Management
    func addEvent(_ event: FirewallEvent) {
        events.append(event)
        
        // Keep only the most recent events
        if events.count > maxEvents {
            events.removeFirst(events.count - maxEvents)
        }
        
        LogInfo("Added firewall event: \(event.processName) -> \(event.endpointAddr)", 
                file: #file, function: #function, line: #line)
        saveEvents()
    }
    
    func clearEvents() {
        events.removeAll()
        LogInfo("Cleared all firewall events", file: #file, function: #function, line: #line)
        saveEvents()
    }
    
    // MARK: - Connection Evaluation
    func shouldAllowConnection(
        processName: String,
        processPath: String,
        processId: Int32,
        endpointAddr: String,
        endpointHost: String?,
        endpointPort: String,
        protocol: FirewallProtocol
    ) -> FirewallAction? {
        
        // Check if firewall is enabled
        guard isEnabled else { return .allow }
        
        // Check passive mode
        if isPassiveMode { return .allow }
        
        // Check for matching rules
        for rule in rules where !rule.isDisabled && !rule.isExpired {
            if rule.matches(
                processName: processName,
                processPath: processPath,
                endpointAddr: endpointAddr,
                endpointHost: endpointHost,
                endpointPort: endpointPort,
                protocol: protocol
            ) {
                return rule.action
            }
        }
        
        // Check default behaviors
        if allowAppleSigned && isAppleSigned(processPath: processPath) {
            return .allow
        }
        
        if allowAppStore && isAppStoreApp(processPath: processPath) {
            return .allow
        }
        
        // Default action - block if not explicitly allowed
        return .block
    }
    
    // MARK: - Statistics
    var totalRules: Int {
        return rules.count
    }
    
    var activeRules: Int {
        return rules.filter { !$0.isDisabled && !$0.isExpired }.count
    }
    
    var blockedRules: Int {
        return rules.filter { $0.action == .block && !$0.isDisabled && !$0.isExpired }.count
    }
    
    var recentEvents: [FirewallEvent] {
        let oneDayAgo = Date().addingTimeInterval(-86400)
        return events.filter { $0.timestamp >= oneDayAgo }
    }
    
    var blockedEvents: [FirewallEvent] {
        return events.filter { $0.action == .block || $0.userDecision == .block }
    }
    
    // MARK: - Persistence
    private func loadRules() {
        guard FileManager.default.fileExists(atPath: rulesURL.path) else {
            // Load default rules
            loadDefaultRules()
            return
        }
        
        do {
            let data = try Data(contentsOf: rulesURL)
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            rules = try decoder.decode([FirewallRule].self, from: data)
        } catch {
            LogError("Failed to load firewall rules: \(error)", file: #file, function: #function, line: #line)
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
            LogError("Failed to save firewall rules: \(error)", file: #file, function: #function, line: #line)
        }
    }
    
    private func loadEvents() {
        guard FileManager.default.fileExists(atPath: eventsURL.path) else { return }
        
        do {
            let data = try Data(contentsOf: eventsURL)
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            events = try decoder.decode([FirewallEvent].self, from: data)
        } catch {
            LogError("Failed to load firewall events: \(error)", file: #file, function: #function, line: #line)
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
            LogError("Failed to save firewall events: \(error)", file: #file, function: #function, line: #line)
        }
    }
    
    // MARK: - Default Rules
    private func loadDefaultRules() {
        rules = [
            // Allow essential system services
            FirewallRule(
                name: "Allow System Services",
                action: .allow,
                scope: .process,
                protocol: .any,
                type: .system,
                path: "/usr/sbin/",
                isDirectory: true
            ),
            
            // Allow DNS
            FirewallRule(
                name: "Allow DNS",
                action: .allow,
                scope: .endpoint,
                protocol: .udp,
                type: .system,
                endpointPort: "53"
            ),
            
            // Allow DHCP
            FirewallRule(
                name: "Allow DHCP",
                action: .allow,
                scope: .endpoint,
                protocol: .udp,
                type: .system,
                endpointPort: "67"
            )
        ]
        
        saveRules()
    }
    
    // MARK: - Helper Methods
    private func isAppleSigned(processPath: String) -> Bool {
        // In a real implementation, this would check the code signature
        // For now, return true for paths that look like Apple system paths
        return processPath.hasPrefix("/System/") || 
               processPath.hasPrefix("/usr/") ||
               processPath.hasPrefix("/Library/")
    }
    
    private func isAppStoreApp(processPath: String) -> Bool {
        // In a real implementation, this would check for App Store receipt
        // For now, return true for apps in /Applications that look like App Store apps
        return processPath.contains("/Applications/") && 
               !processPath.contains("/Applications/Utilities/")
    }
    
    private func setupEventCleanup() {
        // Clean up old events periodically
        Timer.publish(every: 3600, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in
                self?.cleanupOldEvents()
            }
            .store(in: &cancellables)
    }
    
    private func cleanupOldEvents() {
        let thirtyDaysAgo = Date().addingTimeInterval(-30 * 86400)
        let originalCount = events.count
        events.removeAll { $0.timestamp < thirtyDaysAgo }
        
        if events.count != originalCount {
            LogInfo("Cleaned up \(originalCount - events.count) old firewall events", 
                    file: #file, function: #function, line: #line)
            saveEvents()
        }
    }
}

// MARK: - Extensions
extension FirewallManager {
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
        let importedRules = try decoder.decode([FirewallRule].self, from: data)
        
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
        LogInfo("Reset firewall rules to defaults", file: #file, function: #function, line: #line)
    }
}
