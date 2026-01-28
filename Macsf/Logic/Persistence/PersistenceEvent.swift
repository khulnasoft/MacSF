//
//  PersistenceEvent.swift
//  Macsf
//
//  Persistence event data model inspired by BlockBlock
//  Created by Security Enhancement on 1/28/26.
//

import Foundation

// MARK: - Persistence Event Model
struct PersistenceEvent: Identifiable, Codable {
    let id: UUID
    let type: PersistenceType
    let processName: String
    let processPath: String
    let processId: Int32
    let filePath: String?
    let userName: String
    let timestamp: Date
    let userAction: PersistenceAction?
    let signerInfo: CodeSigningInfo?
    let command: String?
    let arguments: [String]?
    let parentProcess: String?
    let affectedPaths: [String]
    let eventDetails: [String: String]
    
    // MARK: - Computed Properties
    var isCodeSigned: Bool {
        return signerInfo != nil && signerInfo!.isValid
    }
    
    var isBlocked: Bool {
        return userAction == .block
    }
    
    var isAllowed: Bool {
        return userAction == .allow
    }
    
    var isPending: Bool {
        return userAction == nil || userAction == .alert
    }
    
    var isHighRisk: Bool {
        return type.isHighRisk || !isCodeSigned
    }
    
    var severity: EventSeverity {
        if isBlocked {
            return .low
        } else if isHighRisk {
            return .high
        } else {
            return .medium
        }
    }
    
    var eventDescription: String {
        var components: [String] = []
        
        components.append(type.displayName)
        components.append("by")
        components.append(processName)
        
        if let filePath = filePath {
            components.append("at")
            components.append((filePath as NSString).lastPathComponent)
        }
        
        return components.joined(separator: " ")
    }
    
    var isRecent: Bool {
        let fiveMinutesAgo = Date().addingTimeInterval(-300)
        return timestamp >= fiveMinutesAgo
    }
    
    // MARK: - Initialization
    init(
        id: UUID = UUID(),
        type: PersistenceType,
        processName: String,
        processPath: String,
        processId: Int32,
        filePath: String? = nil,
        userName: String,
        timestamp: Date = Date(),
        userAction: PersistenceAction? = nil,
        signerInfo: CodeSigningInfo? = nil,
        command: String? = nil,
        arguments: [String]? = nil,
        parentProcess: String? = nil,
        affectedPaths: [String] = [],
        eventDetails: [String: String] = [:]
    ) {
        self.id = id
        self.type = type
        self.processName = processName
        self.processPath = processPath
        self.processId = processId
        self.filePath = filePath
        self.userName = userName
        self.timestamp = timestamp
        self.userAction = userAction
        self.signerInfo = signerInfo
        self.command = command
        self.arguments = arguments
        self.parentProcess = parentProcess
        self.affectedPaths = affectedPaths
        self.eventDetails = eventDetails
    }
    
    // MARK: - Filtering and Search
    func matches(searchText: String) -> Bool {
        let lowercasedSearch = searchText.lowercased()
        
        return processName.lowercased().contains(lowercasedSearch) ||
               processPath.lowercased().contains(lowercasedSearch) ||
               (filePath?.lowercased().contains(lowercasedSearch) ?? false) ||
               (command?.lowercased().contains(lowercasedSearch) ?? false) ||
               type.displayName.lowercased().contains(lowercasedSearch)
    }
    
    func matches(filter: EventFilter) -> Bool {
        // Type filter
        if let types = filter.types, !types.contains(type) {
            return false
        }
        
        // Action filter
        if let actions = filter.actions, let userAction = userAction, !actions.contains(userAction) {
            return false
        }
        
        // Severity filter
        if let severities = filter.severities, !severities.contains(severity) {
            return false
        }
        
        // Code signing filter
        if let signingStates = filter.signingStates {
            let isSigned = isCodeSigned
            if isSigned && !signingStates.contains(.signed) {
                return false
            } else if !isSigned && !signingStates.contains(.unsigned) {
                return false
            }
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

enum EventSeverity: String, CaseIterable, Codable {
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

enum SigningState: String, CaseIterable, Codable {
    case signed = "signed"
    case unsigned = "unsigned"
    
    var displayName: String {
        switch self {
        case .signed: return "Signed"
        case .unsigned: return "Unsigned"
        }
    }
    
    var icon: String {
        switch self {
        case .signed: return "checkmark.seal.fill"
        case .unsigned: return "xmark.seal.fill"
        }
    }
    
    var color: Color {
        switch self {
        case .signed: return .green
        case .unsigned: return .red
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
    var types: [PersistenceType]?
    var actions: [PersistenceAction]?
    var severities: [EventSeverity]?
    var signingStates: [SigningState]?
    var timeRange: EventTimeRange?
    var searchText: String?
    
    init(
        types: [PersistenceType]? = nil,
        actions: [PersistenceAction]? = nil,
        severities: [EventSeverity]? = nil,
        signingStates: [SigningState]? = nil,
        timeRange: EventTimeRange? = nil,
        searchText: String? = nil
    ) {
        self.types = types
        self.actions = actions
        self.severities = severities
        self.signingStates = signingStates
        self.timeRange = timeRange
        self.searchText = searchText
    }
    
    static let `default` = EventFilter()
    static let highRiskOnly = EventFilter(severities: [.high, .critical])
    static let unsignedOnly = EventFilter(signingStates: [.unsigned])
    static let recentOnly = EventFilter(timeRange: .last24Hours)
}

// MARK: - Event Statistics
struct EventStatistics: Codable {
    let totalEvents: Int
    let allowedEvents: Int
    let blockedEvents: Int
    let alertEvents: Int
    let highRiskEvents: Int
    let unsignedEvents: Int
    let typeDistribution: [PersistenceType: Int]
    let timeRange: EventTimeRange
    let generatedAt: Date
    
    var blockRate: Double {
        guard totalEvents > 0 else { return 0 }
        return Double(blockedEvents) / Double(totalEvents) * 100
    }
    
    var alertRate: Double {
        guard totalEvents > 0 else { return 0 }
        return Double(alertEvents) / Double(totalEvents) * 100
    }
    
    var highRiskRate: Double {
        guard totalEvents > 0 else { return 0 }
        return Double(highRiskEvents) / Double(totalEvents) * 100
    }
    
    init(
        events: [PersistenceEvent],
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
        self.alertEvents = filteredEvents.filter { $0.isPending }.count
        self.highRiskEvents = filteredEvents.filter { $0.isHighRisk }.count
        self.unsignedEvents = filteredEvents.filter { !$0.isCodeSigned }.count
        
        // Type distribution
        var typeDict: [PersistenceType: Int] = [:]
        for event in filteredEvents {
            typeDict[event.type, default: 0] += 1
        }
        self.typeDistribution = typeDict
    }
}

// MARK: - Event Aggregation
struct EventAggregation {
    let timeInterval: TimeInterval
    let events: [PersistenceEvent]
    
    var totalEvents: Int { events.count }
    var blockedEvents: Int { events.filter { $0.isBlocked }.count }
    var allowedEvents: Int { events.filter { $0.isAllowed }.count }
    var highRiskEvents: Int { events.filter { $0.isHighRisk }.count }
    
    var timestamp: Date {
        return events.first?.timestamp ?? Date()
    }
    
    var blockRate: Double {
        guard totalEvents > 0 else { return 0 }
        return Double(blockedEvents) / Double(totalEvents) * 100
    }
}

// MARK: - Event Analytics
extension Array where Element == PersistenceEvent {
    func aggregated(by interval: TimeInterval) -> [EventAggregation] {
        guard !isEmpty else { return [] }
        
        let sortedEvents = sorted { $0.timestamp < $1.timestamp }
        var aggregations: [EventAggregation] = []
        
        var currentEvents: [PersistenceEvent] = []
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
    
    func filtered(by filter: EventFilter) -> [PersistenceEvent] {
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
    static let eventPurple = Color.purple
}
