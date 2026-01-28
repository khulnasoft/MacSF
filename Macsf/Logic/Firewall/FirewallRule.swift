//
//  FirewallRule.swift
//  Macsf
//
//  Firewall rule data model inspired by LuLu
//  Created by Security Enhancement on 1/28/26.
//

import Foundation

// MARK: - Firewall Rule Model
struct FirewallRule: Identifiable, Codable, Hashable {
    let id: UUID
    var name: String
    var action: FirewallAction
    var scope: FirewallScope
    var `protocol`: FirewallProtocol
    var type: RuleType
    
    // Process-based properties
    var path: String?
    var isDirectory: Bool = false
    
    // Endpoint-based properties
    var endpointAddr: String?
    var endpointHost: String?
    var endpointPort: String?
    var isEndpointAddrRegex: Bool = false
    
    // Rule state
    var isDisabled: Bool = false
    var creation: Date = Date()
    var expiration: Date?
    
    // Computed properties
    var isExpired: Bool {
        guard let expiration = expiration else { return false }
        return expiration < Date()
    }
    
    var isTemporary: Bool {
        return type == .temporary || expiration != nil
    }
    
    var isGlobal: Bool = false
    
    // Code signing information
    var csInfo: CodeSigningInfo?
    
    // MARK: - Initialization
    init(
        id: UUID = UUID(),
        name: String,
        action: FirewallAction,
        scope: FirewallScope,
        protocol: FirewallProtocol,
        type: RuleType,
        path: String? = nil,
        isDirectory: Bool = false,
        endpointAddr: String? = nil,
        endpointHost: String? = nil,
        endpointPort: String? = nil,
        isEndpointAddrRegex: Bool = false,
        isGlobal: Bool = false,
        csInfo: CodeSigningInfo? = nil,
        expiration: Date? = nil
    ) {
        self.id = id
        self.name = name
        self.action = action
        self.scope = scope
        self.protocol = protocol
        self.type = type
        self.path = path
        self.isDirectory = isDirectory
        self.endpointAddr = endpointAddr
        self.endpointHost = endpointHost
        self.endpointPort = endpointPort
        self.isEndpointAddrRegex = isEndpointAddrRegex
        self.isGlobal = isGlobal
        self.csInfo = csInfo
        self.expiration = expiration
    }
    
    // MARK: - Rule Matching
    func matches(
        processName: String,
        processPath: String,
        endpointAddr: String,
        endpointHost: String?,
        endpointPort: String,
        protocol: FirewallProtocol
    ) -> Bool {
        
        // Check protocol match
        if self.protocol != .any && self.protocol != protocol {
            return false
        }
        
        switch scope {
        case .process:
            return matchesProcess(processName: processName, processPath: processPath)
            
        case .endpoint:
            return matchesEndpoint(
                endpointAddr: endpointAddr,
                endpointHost: endpointHost,
                endpointPort: endpointPort
            )
            
        case .global:
            return true // Global rules match everything
        }
    }
    
    private func matchesProcess(processName: String, processPath: String) -> Bool {
        guard let rulePath = path else { return false }
        
        if isDirectory {
            // Directory rule - check if process path starts with rule path
            return processPath.hasPrefix(rulePath)
        } else {
            // Exact path match
            return processPath == rulePath
        }
    }
    
    private func matchesEndpoint(
        endpointAddr: String,
        endpointHost: String?,
        endpointPort: String
    ) -> Bool {
        var matches = true
        
        // Check address/host
        if let ruleAddr = self.endpointAddr {
            if isEndpointAddrRegex {
                // Regex matching (simplified)
                matches = matches && endpointAddr.range(of: ruleAddr, options: .regularExpression) != nil
            } else {
                // Exact match or host match
                matches = matches && (endpointAddr == ruleAddr || endpointHost == ruleAddr)
            }
        }
        
        // Check port
        if let rulePort = self.endpointPort {
            matches = matches && endpointPort == rulePort
        }
        
        return matches
    }
    
    // MARK: - Validation
    var isValid: Bool {
        switch scope {
        case .process:
            return path != nil && !path!.isEmpty
        case .endpoint:
            return endpointAddr != nil && !endpointAddr!.isEmpty
        case .global:
            return true
        }
    }
    
    // MARK: - Description
    var description: String {
        var components: [String] = []
        
        components.append(action.displayName.uppercased())
        components.append(scope.displayName)
        
        if scope == .process, let path = path {
            components.append(isDirectory ? path : (path as NSString).lastPathComponent)
        }
        
        if scope == .endpoint {
            if let host = endpointHost {
                components.append(host)
            } else if let addr = endpointAddr {
                components.append(addr)
            }
            
            if let port = endpointPort {
                components.append(":\(port)")
            }
        }
        
        if isDisabled {
            components.append("(Disabled)")
        }
        
        if isExpired {
            components.append("(Expired)")
        }
        
        return components.joined(separator: " ")
    }
    
    // MARK: - Hashable
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
    
    static func == (lhs: FirewallRule, rhs: FirewallRule) -> Bool {
        return lhs.id == rhs.id
    }
}

// MARK: - Supporting Enums

enum FirewallAction: String, CaseIterable, Codable {
    case allow = "allow"
    case block = "block"
    
    var displayName: String {
        switch self {
        case .allow: return "Allow"
        case .block: return "Block"
        }
    }
    
    var icon: String {
        switch self {
        case .allow: return "checkmark.shield.fill"
        case .block: return "xmark.shield.fill"
        }
    }
    
    var color: Color {
        switch self {
        case .allow: return .green
        case .block: return .red
        }
    }
}

enum FirewallScope: String, CaseIterable, Codable {
    case process = "process"
    case endpoint = "endpoint"
    case global = "global"
    
    var displayName: String {
        switch self {
        case .process: return "Process"
        case .endpoint: return "Endpoint"
        case .global: return "Global"
        }
    }
    
    var icon: String {
        switch self {
        case .process: return "app.fill"
        case .endpoint: return "network"
        case .global: return "globe"
        }
    }
}

enum FirewallProtocol: String, CaseIterable, Codable {
    case any = "any"
    case tcp = "tcp"
    case udp = "udp"
    
    var displayName: String {
        switch self {
        case .any: return "Any"
        case .tcp: return "TCP"
        case .udp: return "UDP"
        }
    }
    
    var icon: String {
        switch self {
        case .any: return "arrow.up.arrow.down"
        case .tcp: return "t.square"
        case .udp: return "u.square"
        }
    }
}

enum RuleType: String, CaseIterable, Codable {
    case user = "user"
    case system = "system"
    case temporary = "temporary"
    
    var displayName: String {
        switch self {
        case .user: return "User"
        case .system: return "System"
        case .temporary: return "Temporary"
        }
    }
    
    var icon: String {
        switch self {
        case .user: return "person.fill"
        case .system: return "gear.fill"
        case .temporary: return "clock.fill"
        }
    }
}

// MARK: - Code Signing Information
struct CodeSigningInfo: Codable, Hashable {
    let signer: Signer
    let teamId: String?
    let certificateId: String?
    let isValid: Bool
    
    enum Signer: String, CaseIterable, Codable {
        case none = "none"
        case apple = "apple"
        case appstore = "appstore"
        case developer = "developer"
        case adhoc = "adhoc"
        
        var displayName: String {
            switch self {
            case .none: return "None"
            case .apple: return "Apple"
            case .appstore: return "App Store"
            case .developer: return "Developer ID"
            case .adhoc: return "Ad Hoc"
            }
        }
        
        var icon: String {
            switch self {
            case .none: return "xmark.circle"
            case .apple: return "applelogo"
            case .appstore: return "app.badge"
            case .developer: return "person.crop.circle.badge.checkmark"
            case .adhoc: return "person.crop.circle"
            }
        }
        
        var color: Color {
            switch self {
            case .none: return .red
            case .apple: return .blue
            case .appstore: return .green
            case .developer: return .orange
            case .adhoc: return .yellow
            }
        }
    }
}

// MARK: - Extensions
extension FirewallRule {
    var creationDate: Date {
        return creation
    }
    
    var expirationDate: Date? {
        return expiration
    }
}

// MARK: - Color Import
import SwiftUI

extension Color {
    static let firewallGreen = Color.green
    static let firewallRed = Color.red
    static let firewallBlue = Color.blue
    static let firewallOrange = Color.orange
    static let firewallYellow = Color.yellow
}
