//
//  PersistenceRule.swift
//  Macsf
//
//  Persistence rule data model inspired by BlockBlock
//  Created by Security Enhancement on 1/28/26.
//

import Foundation

// MARK: - Persistence Rule Model
struct PersistenceRule: Identifiable, Codable, Hashable {
    let id: UUID
    var name: String
    var action: PersistenceAction
    var type: PersistenceType
    var scope: RuleScope
    var pattern: String
    var isEnabled: Bool = true
    var creationDate: Date = Date()
    var description: String?
    var severity: RuleSeverity = .medium
    
    // MARK: - Initialization
    init(
        id: UUID = UUID(),
        name: String,
        action: PersistenceAction,
        type: PersistenceType,
        scope: RuleScope,
        pattern: String,
        isEnabled: Bool = true,
        description: String? = nil,
        severity: RuleSeverity = .medium
    ) {
        self.id = id
        self.name = name
        self.action = action
        self.type = type
        self.scope = scope
        self.pattern = pattern
        self.isEnabled = isEnabled
        self.description = description
        self.severity = severity
    }
    
    // MARK: - Rule Matching
    func matches(event: PersistenceEvent) -> Bool {
        // Check type match
        guard event.type == type else { return false }
        
        switch scope {
        case .all:
            return true
            
        case .path:
            return matchesPath(event: event)
            
        case .process:
            return matchesProcess(event: event)
            
        case .codeSigning:
            return matchesCodeSigning(event: event)
            
        case .user:
            return matchesUser(event: event)
        }
    }
    
    private func matchesPath(event: PersistenceEvent) -> Bool {
        guard let filePath = event.filePath else { return false }
        
        // Simple pattern matching (can be enhanced with regex)
        if pattern.contains("*") {
            let regexPattern = pattern
                .replacingOccurrences(of: "*", with: ".*")
                .replacingOccurrences(of: ".", with: "\\.")
            
            return filePath.range(of: regexPattern, options: .regularExpression) != nil
        } else {
            return filePath == pattern
        }
    }
    
    private func matchesProcess(event: PersistenceEvent) -> Bool {
        if pattern.contains("*") {
            let regexPattern = pattern
                .replacingOccurrences(of: "*", with: ".*")
                .replacingOccurrences(of: ".", with: "\\.")
            
            return event.processName.range(of: regexPattern, options: .regularExpression) != nil
        } else {
            return event.processName == pattern
        }
    }
    
    private func matchesCodeSigning(event: PersistenceEvent) -> Bool {
        switch pattern.lowercased() {
        case "unsigned":
            return !event.isCodeSigned
        case "signed":
            return event.isCodeSigned
        case "apple":
            return event.signerInfo?.signer == .apple
        case "developer":
            return event.signerInfo?.signer == .developer
        case "adhoc":
            return event.signerInfo?.signer == .adhoc
        default:
            return false
        }
    }
    
    private func matchesUser(event: PersistenceEvent) -> Bool {
        return event.userName == pattern
    }
    
    // MARK: - Validation
    var isValid: Bool {
        return !name.isEmpty && !pattern.isEmpty
    }
    
    // MARK: - Description
    var ruleDescription: String {
        var components: [String] = []
        
        components.append(action.displayName.uppercased())
        components.append(type.displayName)
        
        if scope != .all {
            components.append(scope.displayName)
            components.append(pattern)
        }
        
        if !isEnabled {
            components.append("(Disabled)")
        }
        
        return components.joined(separator: " ")
    }
    
    // MARK: - Hashable
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
    
    static func == (lhs: PersistenceRule, rhs: PersistenceRule) -> Bool {
        return lhs.id == rhs.id
    }
}

// MARK: - Supporting Enums

enum PersistenceAction: String, CaseIterable, Codable {
    case allow = "allow"
    case block = "block"
    case alert = "alert"
    
    var displayName: String {
        switch self {
        case .allow: return "Allow"
        case .block: return "Block"
        case .alert: return "Alert"
        }
    }
    
    var icon: String {
        switch self {
        case .allow: return "checkmark.shield.fill"
        case .block: return "xmark.shield.fill"
        case .alert: return "exclamationmark.triangle.fill"
        }
    }
    
    var color: Color {
        switch self {
        case .allow: return .green
        case .block: return .red
        case .alert: return .orange
        }
    }
}

enum PersistenceType: String, CaseIterable, Codable {
    case launchd = "launchd"
    case loginItem = "loginItem"
    case cronJob = "cronJob"
    case kext = "kext"
    case btm = "btm"
    case process = "process"
    
    var displayName: String {
        switch self {
        case .launchd: return "Launchd"
        case .loginItem: return "Login Item"
        case .cronJob: return "Cron Job"
        case .kext: return "Kernel Extension"
        case .btm: return "Background Task"
        case .process: return "Process"
        }
    }
    
    var icon: String {
        switch self {
        case .launchd: return "gear.badge.checkmark"
        case .loginItem: return "person.crop.square"
        case .cronJob: return "clock.badge"
        case .kext: return "cpu"
        case .btm: return "terminal"
        case .process: return "app.fill"
        }
    }
    
    var color: Color {
        switch self {
        case .launchd: return .blue
        case .loginItem: return .green
        case .cronJob: return .orange
        case .kext: return .red
        case .btm: return .purple
        case .process: return .cyan
        }
    }
    
    var isHighRisk: Bool {
        switch self {
        case .kext, .launchd:
            return true
        case .cronJob, .btm:
            return false
        case .loginItem, .process:
            return false
        }
    }
}

enum RuleScope: String, CaseIterable, Codable {
    case all = "all"
    case path = "path"
    case process = "process"
    case codeSigning = "codeSigning"
    case user = "user"
    
    var displayName: String {
        switch self {
        case .all: return "All"
        case .path: return "Path"
        case .process: return "Process"
        case .codeSigning: return "Code Signing"
        case .user: return "User"
        }
    }
    
    var icon: String {
        switch self {
        case .all: return "globe"
        case .path: return "folder"
        case .process: return "app"
        case .codeSigning: return "checkmark.seal.fill"
        case .user: return "person.fill"
        }
    }
}

enum RuleSeverity: String, CaseIterable, Codable {
    case low = "low"
    case medium = "medium"
    case high = "high"
    case critical = "critical"
    
    var displayName: String {
        switch self {
        case .low: return "Low"
        case .medium: return "Medium"
        case .high: return "High"
        case .critical: return "Critical"
        }
    }
    
    var icon: String {
        switch self {
        case .low: return "info.circle"
        case .medium: return "exclamationmark.triangle"
        case .high: return "exclamationmark.octagon.fill"
        case .critical: return "xmark.octagon.fill"
        }
    }
    
    var color: Color {
        switch self {
        case .low: return .blue
        case .medium: return .orange
        case .high: return .red
        case .critical: return .purple
        }
    }
}

// MARK: - Extensions
extension PersistenceRule {
    var creationDateFormatted: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: creationDate)
    }
}

// MARK: - Color Import
import SwiftUI

extension Color {
    static let persistenceGreen = Color.green
    static let persistenceRed = Color.red
    static let persistenceOrange = Color.orange
    static let persistenceBlue = Color.blue
    static let persistencePurple = Color.purple
    static let persistenceCyan = Color.cyan
}
