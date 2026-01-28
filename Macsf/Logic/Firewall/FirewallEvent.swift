//
//  FirewallEvent.swift
//  Macsf
//
//  Firewall event data model inspired by LuLu
//  Created by Security Enhancement on 1/28/26.
//

import Foundation

// MARK: - Firewall Event Model
struct FirewallEvent: Identifiable, Codable {
    let id: UUID
    let processName: String
    let processPath: String
    let processId: Int32
    let endpointAddr: String
    let endpointHost: String?
    let endpointPort: String
    let `protocol`: FirewallProtocol
    let timestamp: Date
    let action: FirewallAction?
    let userDecision: FirewallAction?
    let ruleId: UUID?
    let csInfo: CodeSigningInfo?
    let processAncestry: [String]
    let networkInterface: String?
    
    // MARK: - Initialization
    init(
        id: UUID = UUID(),
        processName: String,
        processPath: String,
        processId: Int32,
        endpointAddr: String,
        endpointHost: String? = nil,
        endpointPort: String,
        protocol: FirewallProtocol,
        timestamp: Date = Date(),
        action: FirewallAction? = nil,
        userDecision: FirewallAction? = nil,
        ruleId: UUID? = nil,
        csInfo: CodeSigningInfo? = nil,
        processAncestry: [String] = [],
        networkInterface: String? = nil
    ) {
        self.id = id
        self.processName = processName
        self.processPath = processPath
        self.processId = processId
        self.endpointAddr = endpointAddr
        self.endpointHost = endpointHost
        self.endpointPort = endpointPort
        self.protocol = protocol
        self.timestamp = timestamp
        self.action = action
        self.userDecision = userDecision
        self.ruleId = ruleId
        self.csInfo = csInfo
        self.processAncestry = processAncestry
        self.networkInterface = networkInterface
    }
    
    // MARK: - Computed Properties
    var isBlocked: Bool {
        return action == .block || userDecision == .block
    }
    
    var isAllowed: Bool {
        return action == .allow || userDecision == .allow
    }
    
    var isPending: Bool {
        return action == nil && userDecision == nil
    }
    
    var effectiveAction: FirewallAction? {
        return userDecision ?? action
    }
    
    var endpointDescription: String {
        if let host = endpointHost {
            return "\(host):\(endpointPort)"
        } else {
            return "\(endpointAddr):\(endpointPort)"
        }
    }
    
    var processDescription: String {
        return (processPath as NSString).lastPathComponent
    }
    
    var isRecent: Bool {
        let fiveMinutesAgo = Date().addingTimeInterval(-300)
        return timestamp >= fiveMinutesAgo
    }
    
    // MARK: - Event Categories
    var category: EventCategory {
        if isBlocked {
            return .blocked
        } else if isAllowed {
            return .allowed
        } else {
            return .pending
        }
    }
    
    var severity: EventSeverity {
        switch category {
        case .blocked:
            return csInfo?.signer == .none ? .high : .medium
        case .allowed:
            return .low
        case .pending:
            return .medium
        }
    }
    
    // MARK: - Filtering and Search
    func matches(searchText: String) -> Bool {
        let lowercasedSearch = searchText.lowercased()
        
        return processName.lowercased().contains(lowercasedSearch) ||
               processPath.lowercased().contains(lowercasedSearch) ||
               endpointAddr.lowercased().contains(lowercasedSearch) ||
               (endpointHost?.lowercased().contains(lowercasedSearch) ?? false) ||
               endpointPort.lowercased().contains(lowercasedSearch) ||
               protocol.displayName.lowercased().contains(lowercasedSearch)
    }
    
    func matches(filter: EventFilter) -> Bool {
        // Category filter
        if let categories = filter.categories, !categories.contains(category) {
            return false
        }
        
        // Protocol filter
        if let protocols = filter.protocols, !protocols.contains(protocol) {
            return false
        }
        
        // Signer filter
        if let signers = filter.signers, 
           let csInfo = csInfo,
           !signers.contains(csInfo.signer) {
            return false
        }
        
        // Time range filter
        if let timeRange = filter.timeRange {
            let now = Date()
            let startTime: Date
            
            switch timeRange {
            case .lastHour:
                startTime = now.addingTimeInterval(-3600)
            case .last24Hours:
                startTime = now.addingTimeInterval(-86400)
            case .lastWeek:
                startTime = now.addingTimeInterval(-7 * 86400)
            case .lastMonth:
                startTime = now.addingTimeInterval(-30 * 86400)
            }
            
            if timestamp < startTime {
                return false
            }
        }
        
        return true
    }
}

// MARK: - Supporting Enums

enum EventCategory: String, CaseIterable, Codable {
    case allowed = "allowed"
    case blocked = "blocked"
    case pending = "pending"
    
    var displayName: String {
        switch self {
        case .allowed: return "Allowed"
        case .blocked: return "Blocked"
        case .pending: return "Pending"
        }
    }
    
    var icon: String {
        switch self {
        case .allowed: return "checkmark.circle.fill"
        case .blocked: return "xmark.circle.fill"
        case .pending: return "questionmark.circle.fill"
        }
    }
    
    var color: Color {
        switch self {
        case .allowed: return .green
        case .blocked: return .red
        case .pending: return .orange
        }
    }
}

enum EventSeverity: String, CaseIterable, Codable {
    case low = "low"
    case medium = "medium"
    case high = "high"
    
    var displayName: String {
        switch self {
        case .low: return "Low"
        case .medium: return "Medium"
        case .high: return "High"
        }
    }
    
    var icon: String {
        switch self {
        case .low: return "info.circle"
        case .medium: return "exclamationmark.triangle"
        case .high: return "exclamationmark.octagon.fill"
        }
    }
    
    var color: Color {
        switch self {
        case .low: return .blue
        case .medium: return .orange
        case .high: return .red
        }
    }
}

enum EventTimeRange: String, CaseIterable, Codable {
    case lastHour = "lastHour"
    case last24Hours = "last24Hours"
    case lastWeek = "lastWeek"
    case lastMonth = "lastMonth"
    
    var displayName: String {
        switch self {
        case .lastHour: return "Last Hour"
        case .last24Hours: return "Last 24 Hours"
        case .lastWeek: return "Last Week"
        case .lastMonth: return "Last Month"
        }
    }
}

// MARK: - Event Filter
struct EventFilter: Codable {
    var categories: [EventCategory]?
    var protocols: [FirewallProtocol]?
    var signers: [CodeSigningInfo.Signer]?
    var timeRange: EventTimeRange?
    var searchText: String?
    
    init(
        categories: [EventCategory]? = nil,
        protocols: [FirewallProtocol]? = nil,
        signers: [CodeSigningInfo.Signer]? = nil,
        timeRange: EventTimeRange? = nil,
        searchText: String? = nil
    ) {
        self.categories = categories
        self.protocols = protocols
        self.signers = signers
        self.timeRange = timeRange
        self.searchText = searchText
    }
    
    static let `default` = EventFilter()
    
    static let blockedOnly = EventFilter(categories: [.blocked])
    static let allowedOnly = EventFilter(categories: [.allowed])
    static let pendingOnly = EventFilter(categories: [.pending])
    static let unsignedOnly = EventFilter(signers: [.none])
    static let recentOnly = EventFilter(timeRange: .last24Hours)
}

// MARK: - Event Statistics
struct EventStatistics: Codable {
    let totalEvents: Int
    let allowedEvents: Int
    let blockedEvents: Int
    let pendingEvents: Int
    let uniqueProcesses: Int
    let uniqueEndpoints: Int
    let timeRange: EventTimeRange
    let generatedAt: Date
    
    var blockRate: Double {
        guard totalEvents > 0 else { return 0 }
        return Double(blockedEvents) / Double(totalEvents) * 100
    }
    
    var allowRate: Double {
        guard totalEvents > 0 else { return 0 }
        return Double(allowedEvents) / Double(totalEvents) * 100
    }
    
    init(
        events: [FirewallEvent],
        timeRange: EventTimeRange = .last24Hours
    ) {
        self.timeRange = timeRange
        self.generatedAt = Date()
        
        // Filter events by time range
        let filteredEvents = events.filter { event in
            guard let filter = EventFilter(timeRange: timeRange) else { return true }
            return event.matches(filter: filter)
        }
        
        self.totalEvents = filteredEvents.count
        self.allowedEvents = filteredEvents.filter { $0.isAllowed }.count
        self.blockedEvents = filteredEvents.filter { $0.isBlocked }.count
        self.pendingEvents = filteredEvents.filter { $0.isPending }.count
        
        let uniqueProcessNames = Set(filteredEvents.map { $0.processName })
        self.uniqueProcesses = uniqueProcessNames.count
        
        let uniqueEndpointAddrs = Set(filteredEvents.map { $0.endpointAddr })
        self.uniqueEndpoints = uniqueEndpointAddrs.count
    }
}

// MARK: - Event Aggregation
struct EventAggregation {
    let timeInterval: TimeInterval
    let events: [FirewallEvent]
    
    var totalEvents: Int { events.count }
    var blockedEvents: Int { events.filter { $0.isBlocked }.count }
    var allowedEvents: Int { events.filter { $0.isAllowed }.count }
    
    var timestamp: Date {
        return events.first?.timestamp ?? Date()
    }
    
    var blockRate: Double {
        guard totalEvents > 0 else { return 0 }
        return Double(blockedEvents) / Double(totalEvents) * 100
    }
}

// MARK: - Event Analytics
extension Array where Element == FirewallEvent {
    func aggregated(by interval: TimeInterval) -> [EventAggregation] {
        guard !isEmpty else { return [] }
        
        let sortedEvents = sorted { $0.timestamp < $1.timestamp }
        var aggregations: [EventAggregation] = []
        
        var currentEvents: [FirewallEvent] = []
        var currentIntervalStart = sortedEvents.first!.timestamp
        
        for event in sortedEvents {
            if event.timestamp.timeIntervalSince(currentIntervalStart) >= interval {
                if !currentEvents.isEmpty {
                    aggregations.append(EventAggregation(timeInterval: interval, events: currentEvents))
                }
                currentEvents = [event]
                currentIntervalStart = event.timestamp
            } else {
                currentEvents.append(event)
            }
        }
        
        if !currentEvents.isEmpty {
            aggregations.append(EventAggregation(timeInterval: interval, events: currentEvents))
        }
        
        return aggregations
    }
    
    func statistics(for timeRange: EventTimeRange = .last24Hours) -> EventStatistics {
        return EventStatistics(events: self, timeRange: timeRange)
    }
    
    func filtered(by filter: EventFilter) -> [FirewallEvent] {
        return filter { event in
            event.matches(filter: filter)
        }
    }
}

// MARK: - Color Import
import SwiftUI

extension Color {
    static let eventGreen = Color.green
    static let eventRed = Color.red
    static let eventOrange = Color.orange
    static let eventBlue = Color.blue
    static let eventYellow = Color.yellow
}
