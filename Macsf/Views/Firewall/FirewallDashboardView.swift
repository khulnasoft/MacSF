//
//  FirewallDashboardView.swift
//  Macsf
//
//  Enhanced firewall dashboard with modern UI/UX
//  Created by Security Enhancement on 1/28/26.
//

import SwiftUI

struct FirewallDashboardView: View {
    @StateObject private var firewallManager = FirewallManager.shared
    @Environment(\.colorScheme) var colorScheme
    @AppStorage("settings.interface.animationEnabled") private var animationEnabled: Bool = true
    
    @State private var selectedTimeRange: TimeRange = .day
    @State private var showingRuleDetails = false
    @State private var selectedRule: FirewallRule?
    
    enum TimeRange: String, CaseIterable {
        case hour = "1 Hour"
        case day = "24 Hours"
        case week = "7 Days"
        case month = "30 Days"
        
        var timeInterval: TimeInterval {
            switch self {
            case .hour: return 3600
            case .day: return 86400
            case .week: return 604800
            case .month: return 2592000
            }
        }
    }
    
    var body: some View {
        ScrollView {
            LazyVStack(spacing: 24) {
                // Header Section
                headerSection
                
                // Status Cards
                statusCardsSection
                
                // Activity Chart
                activityChartSection
                
                // Recent Events
                recentEventsSection
                
                // Quick Actions
                quickActionsSection
            }
            .padding()
        }
        .navigationTitle("Firewall Dashboard")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Menu {
                    Button("Export Rules") {
                        exportRules()
                    }
                    
                    Button("Import Rules") {
                        importRules()
                    }
                    
                    Divider()
                    
                    Button("Reset to Defaults") {
                        resetToDefaults()
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
            }
        }
        .sheet(isPresented: $showingRuleDetails) {
            if let rule = selectedRule {
                FirewallRuleDetailView(rule: rule)
            }
        }
    }
    
    // MARK: - Header Section
    private var headerSection: some View {
        EnhancedCardView(style: .elevated) {
            HStack {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Firewall Status")
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(ThemeColors.shared(for: colorScheme).primaryText)
                    
                    Text(firewallManager.isEnabled ? "Active and Monitoring" : "Disabled")
                        .font(.subheadline)
                        .foregroundColor(firewallManager.isEnabled ? .green : .orange)
                }
                
                Spacer()
                
                // Status Indicator
                VStack(spacing: 8) {
                    Circle()
                        .fill(firewallManager.isEnabled ? .green : .red)
                        .frame(width: 20, height: 20)
                        .overlay(
                            Circle()
                                .stroke(ThemeColors.shared(for: colorScheme).border, lineWidth: 2)
                        )
                        .scaleEffect(firewallManager.isEnabled ? 1.0 : 0.8)
                        .animation(.easeInOut(duration: 1.0).repeatForever(autoreverses: true), 
                                  value: firewallManager.isEnabled)
                    
                    Text(firewallManager.isEnabled ? "ON" : "OFF")
                        .font(.caption2)
                        .fontWeight(.medium)
                        .foregroundColor(ThemeColors.shared(for: colorScheme).secondaryText)
                }
            }
        }
        .onTapGesture {
            firewallManager.toggleFirewall()
        }
        .accessibilityLabel("Firewall Status")
        .accessibilityHint("Tap to toggle firewall")
    }
    
    // MARK: - Status Cards Section
    private var statusCardsSection: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 2), spacing: 16) {
            statusCard(
                title: "Total Rules",
                value: "\(firewallManager.totalRules)",
                icon: "list.bullet.clipboard",
                color: .blue
            )
            
            statusCard(
                title: "Active Rules",
                value: "\(firewallManager.activeRules)",
                icon: "checkmark.shield",
                color: .green
            )
            
            statusCard(
                title: "Blocked Rules",
                value: "\(firewallManager.blockedRules)",
                icon: "xmark.shield",
                color: .red
            )
            
            statusCard(
                title: "Recent Events",
                value: "\(firewallManager.recentEvents.count)",
                icon: "clock.arrow.circlepath",
                color: .orange
            )
        }
    }
    
    private func statusCard(title: String, value: String, icon: String, color: Color) -> some View {
        EnhancedCardView(style: .standard) {
            VStack(spacing: 12) {
                HStack {
                    Image(systemName: icon)
                        .font(.title2)
                        .foregroundColor(color)
                    
                    Spacer()
                }
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(value)
                        .font(.title)
                        .fontWeight(.bold)
                        .foregroundColor(ThemeColors.shared(for: colorScheme).primaryText)
                    
                    Text(title)
                        .font(.caption)
                        .foregroundColor(ThemeColors.shared(for: colorScheme).secondaryText)
                }
            }
        }
        .accessibilityLabel("\(title): \(value)")
    }
    
    // MARK: - Activity Chart Section
    private var activityChartSection: some View {
        EnhancedCardView(style: .elevated) {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Text("Network Activity")
                        .font(.headline)
                        .foregroundColor(ThemeColors.shared(for: colorScheme).primaryText)
                    
                    Spacer()
                    
                    Picker("Time Range", selection: $selectedTimeRange) {
                        ForEach(TimeRange.allCases, id: \.self) { range in
                            Text(range.rawValue).tag(range)
                        }
                    }
                    .pickerStyle(.segmented)
                    .frame(width: 200)
                }
                
                // Chart
                activityChart
            }
        }
    }
    
    private var activityChart: some View {
        LineChart(
            data: chartData.map { ChartDataPoint(label: $0.hour, value: Double($0.events)) },
            title: "Network Activity",
            color: ThemeColors.shared(for: colorScheme).accent
        )
    }
    
    // MARK: - Recent Events Section
    private var recentEventsSection: some View {
        EnhancedCardView(style: .elevated) {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Text("Recent Events")
                        .font(.headline)
                        .foregroundColor(ThemeColors.shared(for: colorScheme).primaryText)
                    
                    Spacer()
                    
                    Button("Clear All") {
                        firewallManager.clearEvents()
                    }
                    .font(.caption)
                    .foregroundColor(ThemeColors.shared(for: colorScheme).accent)
                }
                
                if firewallManager.recentEvents.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "shield.slash")
                            .font(.system(size: 40))
                            .foregroundColor(ThemeColors.shared(for: colorScheme).secondaryText)
                        
                        Text("No recent events")
                            .font(.subheadline)
                            .foregroundColor(ThemeColors.shared(for: colorScheme).secondaryText)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 20)
                } else {
                    LazyVStack(spacing: 8) {
                        ForEach(firewallManager.recentEvents.prefix(10)) { event in
                            eventRow(event)
                        }
                    }
                }
            }
        }
    }
    
    private func eventRow(_ event: FirewallEvent) -> some View {
        HStack(spacing: 12) {
            // Event Icon
            Image(systemName: event.action?.icon ?? "questionmark.circle")
                .font(.system(size: 16, weight: .medium))
                .foregroundColor(event.action?.color ?? .gray)
                .frame(width: 24, height: 24)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(event.processName)
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundColor(ThemeColors.shared(for: colorScheme).primaryText)
                
                HStack {
                    Text("→ \(event.endpointAddr)")
                        .font(.caption)
                        .foregroundColor(ThemeColors.shared(for: colorScheme).secondaryText)
                    
                    Spacer()
                    
                    Text(event.timestamp, style: .time)
                        .font(.caption2)
                        .foregroundColor(ThemeColors.shared(for: colorScheme).secondaryText)
                }
            }
            
            Spacer()
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 12)
        .background(
            RoundedRectangle(cornerRadius: 6)
                .fill(ThemeColors.shared(for: colorScheme).tertiaryBG)
        )
        .accessibilityLabel("Event: \(event.processName) to \(event.endpointAddr)")
    }
    
    // MARK: - Quick Actions Section
    private var quickActionsSection: some View {
        EnhancedCardView(style: .elevated) {
            VStack(alignment: .leading, spacing: 16) {
                Text("Quick Actions")
                    .font(.headline)
                    .foregroundColor(ThemeColors.shared(for: colorScheme).primaryText)
                
                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 2), spacing: 12) {
                    quickActionButton(
                        title: "Add Rule",
                        icon: "plus.circle.fill",
                        color: .blue
                    ) {
                        // Show add rule sheet
                    }
                    
                    quickActionButton(
                        title: "View Rules",
                        icon: "list.bullet",
                        color: .green
                    ) {
                        // Navigate to rules view
                    }
                    
                    quickActionButton(
                        title: "Settings",
                        icon: "gear",
                        color: .orange
                    ) {
                        // Navigate to settings
                    }
                    
                    quickActionButton(
                        title: "Logs",
                        icon: "doc.text",
                        color: .purple
                    ) {
                        // Navigate to logs
                    }
                }
            }
        }
    }
    
    private func quickActionButton(title: String, icon: String, color: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.title2)
                    .foregroundColor(color)
                
                Text(title)
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundColor(ThemeColors.shared(for: colorScheme).primaryText)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(ThemeColors.shared(for: colorScheme).secondaryBG)
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
    }
    
    // MARK: - Chart Data
    private var chartData: [ChartDataPoint] {
        let now = Date()
        let timeInterval = selectedTimeRange.timeInterval
        let dataPoints = max(24, Int(timeInterval / 3600)) // At least 24 points
        
        return (0..<dataPoints).map { index in
            let hour = Calendar.current.component(.hour, from: now.addingTimeInterval(-Double(index * 3600)))
            let events = Int.random(in: 0...20) // Simulated data
            
            return ChartDataPoint(hour: "\(hour):00", events: events)
        }.reversed()
    }
    
    // MARK: - Helper Methods
    private func exportRules() {
        // Export rules to file
        LogInfo("Exporting firewall rules", file: #file, function: #function, line: #line)
    }
    
    private func importRules() {
        // Import rules from file
        LogInfo("Importing firewall rules", file: #file, function: #function, line: #line)
    }
    
    private func resetToDefaults() {
        // Reset to default rules
        LogInfo("Resetting firewall to defaults", file: #file, function: #function, line: #line)
    }
}

// MARK: - Chart Data Point
private struct ChartDataPoint {
    let hour: String
    let events: Int
}

// MARK: - Firewall Rule Detail View
struct FirewallRuleDetailView: View {
    let rule: FirewallRule
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) var colorScheme
    
    var body: some View {
        NavigationView {
            ScrollView {
                LazyVStack(spacing: 20) {
                    // Rule Header
                    ruleHeaderSection
                    
                    // Rule Details
                    ruleDetailsSection
                    
                    // Rule Actions
                    ruleActionsSection
                }
                .padding()
            }
            .navigationTitle("Rule Details")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }
    
    private var ruleHeaderSection: some View {
        EnhancedCardView(style: .elevated) {
            HStack(spacing: 16) {
                Image(systemName: rule.action.icon)
                    .font(.system(size: 40))
                    .foregroundColor(rule.action.color)
                
                VStack(alignment: .leading, spacing: 8) {
                    Text(rule.name)
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(ThemeColors.shared(for: colorScheme).primaryText)
                    
                    Text(rule.action.displayName.uppercased())
                        .font(.caption)
                        .fontWeight(.medium)
                        .foregroundColor(rule.action.color)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .background(
                            RoundedRectangle(cornerRadius: 4)
                                .fill(rule.action.color.opacity(0.2))
                        )
                }
                
                Spacer()
            }
        }
    }
    
    private var ruleDetailsSection: some View {
        EnhancedCardView(style: .standard) {
            VStack(alignment: .leading, spacing: 16) {
                Text("Rule Information")
                    .font(.headline)
                    .foregroundColor(ThemeColors.shared(for: colorScheme).primaryText)
                
                LazyVStack(spacing: 12) {
                    detailRow("Type", rule.type.displayName)
                    detailRow("Scope", rule.scope.displayName)
                    detailRow("Protocol", rule.protocol.displayName)
                    detailRow("Created", rule.creationDate.formatted(date: .abbreviated, time: .shortened))
                    
                    if let expiration = rule.expirationDate {
                        detailRow("Expires", expiration.formatted(date: .abbreviated, time: .shortened))
                    }
                    
                    if let path = rule.path {
                        detailRow("Path", path)
                    }
                    
                    if let endpoint = rule.endpointAddr {
                        detailRow("Endpoint", endpoint)
                    }
                    
                    if let port = rule.endpointPort {
                        detailRow("Port", port)
                    }
                }
            }
        }
    }
    
    private var ruleActionsSection: some View {
        EnhancedCardView(style: .standard) {
            VStack(spacing: 12) {
                Button("Edit Rule") {
                    // Edit rule
                }
                .buttonStyle(.borderedProminent)
                
                Button("Delete Rule") {
                    // Delete rule
                }
                .buttonStyle(.bordered)
                .foregroundColor(.red)
                
                Button("Duplicate Rule") {
                    // Duplicate rule
                }
                .buttonStyle(.bordered)
            }
        }
    }
    
    private func detailRow(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label)
                .font(.subheadline)
                .foregroundColor(ThemeColors.shared(for: colorScheme).secondaryText)
            
            Spacer()
            
            Text(value)
                .font(.subheadline)
                .foregroundColor(ThemeColors.shared(for: colorScheme).primaryText)
                .multilineTextAlignment(.trailing)
        }
    }
}

#Preview {
    FirewallDashboardView()
}
