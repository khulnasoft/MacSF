//
//  PersistenceSettingsView.swift
//  Macsf
//
//  Enhanced persistence monitoring settings inspired by BlockBlock
//  Created by Security Enhancement on 1/28/26.
//

import SwiftUI

struct PersistenceSettingsView: View {
    @StateObject private var persistenceManager = PersistenceManager.shared
    @StateObject private var alertManager = PersistenceAlertManager.shared
    @Environment(\.colorScheme) var colorScheme
    @AppStorage("settings.interface.animationEnabled") private var animationEnabled: Bool = true
    
    @State private var showingAdvancedSettings = false
    @State private var showingResetAlert = false
    @State private var showingImportExport = false
    
    var body: some View {
        ScrollView {
            LazyVStack(spacing: 24) {
                // Main Persistence Control
                mainControlSection
                
                // Alert Settings
                alertSettingsSection
                
                // Monitoring Settings
                monitoringSettingsSection
                
                // Advanced Settings
                advancedSettingsSection
                
                // Danger Zone
                dangerZoneSection
            }
            .padding()
        }
        .navigationTitle("Persistence Settings")
        .navigationBarTitleDisplayMode(.large)
        .sheet(isPresented: $showingAdvancedSettings) {
            PersistenceAdvancedSettingsView()
        }
        .sheet(isPresented: $showingImportExport) {
            PersistenceImportExportView()
        }
        .alert("Reset Persistence Monitor", isPresented: $showingResetAlert) {
            Button("Cancel", role: .cancel) { }
            Button("Reset", role: .destructive) {
                resetPersistenceMonitor()
            }
        } message: {
            Text("This will reset all persistence monitoring settings to their default values. This action cannot be undone.")
        }
    }
    
    // MARK: - Main Control Section
    private var mainControlSection: some View {
        EnhancedCardView(style: .elevated) {
            VStack(spacing: 20) {
                HStack {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Persistence Monitor")
                            .font(.title2)
                            .fontWeight(.bold)
                            .foregroundColor(ThemeColors.shared(for: colorScheme).primaryText)
                        
                        Text(persistenceManager.isEnabled ? 
                             "Monitor is active and watching persistence locations" : 
                             "Monitor is disabled - no persistence monitoring")
                            .font(.subheadline)
                            .foregroundColor(ThemeColors.shared(for: colorScheme).secondaryText)
                            .multilineTextAlignment(.leading)
                    }
                    
                    Spacer()
                    
                    // Status Toggle
                    VStack(spacing: 8) {
                        Toggle("", isOn: Binding(
                            get: { persistenceManager.isEnabled },
                            set: { _ in persistenceManager.togglePersistenceMonitoring() }
                        ))
                        .toggleStyle(SwitchToggleStyle())
                        
                        Text(persistenceManager.isEnabled ? "Enabled" : "Disabled")
                            .font(.caption2)
                            .fontWeight(.medium)
                            .foregroundColor(persistenceManager.isEnabled ? .green : .red)
                    }
                }
                
                // Status Indicator
                HStack(spacing: 16) {
                    statusIndicator(
                        title: "Active Rules",
                        value: "\(persistenceManager.activeRules)",
                        color: .blue
                    )
                    
                    statusIndicator(
                        title: "Blocked Today",
                        value: "\(persistenceManager.blockedEvents.filter { 
                            Calendar.current.isDateInToday($0.timestamp) 
                        }.count)",
                        color: .red
                    )
                    
                    statusIndicator(
                        title: "High Risk",
                        value: "\(persistenceManager.highRiskEvents.filter { 
                            Calendar.current.isDateInToday($0.timestamp) 
                        }.count)",
                        color: .orange
                    )
                }
            }
        }
    }
    
    private func statusIndicator(title: String, value: String, color: Color) -> some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.title3)
                .fontWeight(.bold)
                .foregroundColor(color)
            
            Text(title)
                .font(.caption2)
                .foregroundColor(ThemeColors.shared(for: colorScheme).secondaryText)
        }
    }
    
    // MARK: - Alert Settings Section
    private var alertSettingsSection: some View {
        EnhancedCardView(style: .standard) {
            VStack(alignment: .leading, spacing: 16) {
                Text("Alert Settings")
                    .font(.headline)
                    .foregroundColor(ThemeColors.shared(for: colorScheme).primaryText)
                
                LazyVStack(spacing: 12) {
                    settingToggle(
                        title: "Show Alerts",
                        description: "Display alerts for persistence events and rule changes.",
                        isOn: Binding(
                            get: { alertManager.showAlerts },
                            set: { alertManager.showAlerts = $0 }
                        )
                    )
                    
                    settingToggle(
                        title: "Auto-Block Unsigned",
                        description: "Automatically block persistence items from unsigned code.",
                        isOn: Binding(
                            get: { alertManager.autoBlockUnsigned },
                            set: { alertManager.autoBlockUnsigned = $0 }
                        )
                    )
                    
                    settingToggle(
                        title: "Show Notifications",
                        description: "Show system notifications for persistence alerts.",
                        isOn: .constant(true) // Placeholder
                    )
                    
                    settingToggle(
                        title: "Alert on High Risk",
                        description: "Always alert for high-risk persistence mechanisms.",
                        isOn: .constant(true) // Placeholder
                    )
                }
            }
        }
    }
    
    // MARK: - Monitoring Settings Section
    private var monitoringSettingsSection: some View {
        EnhancedCardView(style: .standard) {
            VStack(alignment: .leading, spacing: 16) {
                Text("Monitoring Settings")
                    .font(.headline)
                    .foregroundColor(ThemeColors.shared(for: colorScheme).primaryText)
                
                LazyVStack(spacing: 12) {
                    HStack {
                        Text("Log Level")
                            .foregroundColor(ThemeColors.shared(for: colorScheme).primaryText)
                        
                        Spacer()
                        
                        Picker("Log Level", selection: $persistenceManager.logLevel) {
                            ForEach(LogLevel.allCases, id: \.self) { level in
                                Text(level.displayName).tag(level)
                            }
                        }
                        .pickerStyle(.menu)
                    }
                    
                    settingToggle(
                        title: "Monitor Launchd",
                        description: "Monitor launchd services and agents.",
                        isOn: .constant(true) // Placeholder
                    )
                    
                    settingToggle(
                        title: "Monitor Login Items",
                        description: "Monitor login items and startup applications.",
                        isOn: .constant(true) // Placeholder
                    )
                    
                    settingToggle(
                        title: "Monitor Cron Jobs",
                        description: "Monitor cron job schedules and executions.",
                        isOn: .constant(true) // Placeholder
                    )
                    
                    settingToggle(
                        title: "Monitor Kernel Extensions",
                        description: "Monitor kernel extension loading and unloading.",
                        isOn: .constant(true) // Placeholder
                    )
                }
            }
        }
    }
    
    // MARK: - Advanced Settings Section
    private var advancedSettingsSection: some View {
        EnhancedCardView(style: .standard) {
            VStack(alignment: .leading, spacing: 16) {
                Text("Advanced Settings")
                    .font(.headline)
                    .foregroundColor(ThemeColors.shared(for: colorScheme).primaryText)
                
                LazyVStack(spacing: 12) {
                    settingButton(
                        title: "Advanced Configuration",
                        description: "Configure advanced monitoring options and detection rules.",
                        icon: "gearshape.2",
                        action: {
                            showingAdvancedSettings = true
                        }
                    )
                    
                    settingButton(
                        title: "Import/Export Rules",
                        description: "Import rules from file or export current rules.",
                        icon: "arrow.doc.on.clipboard",
                        action: {
                            showingImportExport = true
                        }
                    )
                    
                    settingButton(
                        title: "Event History",
                        description: "View and manage persistence event history.",
                        icon: "clock.arrow.circlepath",
                        action: {
                            // Navigate to event history
                        }
                    )
                    
                    settingButton(
                        title: "System Integration",
                        description: "Configure system-level integration and permissions.",
                        icon: "gear.badge.checkmark",
                        action: {
                            // Navigate to system integration
                        }
                    )
                }
            }
        }
    }
    
    // MARK: - Danger Zone Section
    private var dangerZoneSection: some View {
        EnhancedCardView(style: .outlined) {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundColor(.orange)
                        .font(.title2)
                    
                    Text("Danger Zone")
                        .font(.headline)
                        .foregroundColor(.orange)
                }
                
                Text("These actions cannot be undone. Please proceed with caution.")
                    .font(.subheadline)
                    .foregroundColor(ThemeColors.shared(for: colorScheme).secondaryText)
                
                LazyVStack(spacing: 12) {
                    dangerButton(
                        title: "Clear All Rules",
                        description: "Remove all persistence rules and start fresh.",
                        icon: "trash",
                        action: {
                            clearAllRules()
                        }
                    )
                    
                    dangerButton(
                        title: "Reset to Defaults",
                        description: "Reset all persistence monitoring settings to their default values.",
                        icon: "arrow.counterclockwise",
                        action: {
                            showingResetAlert = true
                        }
                    )
                }
            }
        }
    }
    
    // MARK: - Helper Views
    private func settingToggle(
        title: String,
        description: String,
        isOn: Binding<Bool>
    ) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(title)
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundColor(ThemeColors.shared(for: colorScheme).primaryText)
                
                Spacer()
                
                Toggle("", isOn: isOn)
                    .toggleStyle(SwitchToggleStyle())
            }
            
            Text(description)
                .font(.caption)
                .foregroundColor(ThemeColors.shared(for: colorScheme).secondaryText)
                .multilineTextAlignment(.leading)
        }
    }
    
    private func settingButton(
        title: String,
        description: String,
        icon: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(ThemeColors.shared(for: colorScheme).accent)
                    .frame(width: 24)
                
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(ThemeColors.shared(for: colorScheme).primaryText)
                    
                    Text(description)
                        .font(.caption)
                        .foregroundColor(ThemeColors.shared(for: colorScheme).secondaryText)
                        .multilineTextAlignment(.leading)
                }
                
                Spacer()
                
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundColor(ThemeColors.shared(for: colorScheme).secondaryText)
            }
            .padding(.vertical, 8)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
    
    private func dangerButton(
        title: String,
        description: String,
        icon: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(.red)
                    .frame(width: 24)
                
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(.red)
                    
                    Text(description)
                        .font(.caption)
                        .foregroundColor(ThemeColors.shared(for: colorScheme).secondaryText)
                        .multilineTextAlignment(.leading)
                }
                
                Spacer()
                
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundColor(.red)
            }
            .padding(.vertical, 8)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
    
    // MARK: - Helper Methods
    private func resetPersistenceMonitor() {
        // Reset persistence monitor to defaults
        LogInfo("Resetting persistence monitor to defaults", file: #file, function: #function, line: #line)
    }
    
    private func clearAllRules() {
        // Clear all rules
        persistenceManager.rules.removeAll()
        LogInfo("Cleared all persistence rules", file: #file, function: #function, line: #line)
    }
}

// MARK: - Advanced Settings View
struct PersistenceAdvancedSettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) var colorScheme
    
    var body: some View {
        NavigationView {
            ScrollView {
                LazyVStack(spacing: 20) {
                    EnhancedCardView(style: .standard) {
                        VStack(alignment: .leading, spacing: 16) {
                            Text("Detection Configuration")
                                .font(.headline)
                                .foregroundColor(ThemeColors.shared(for: colorScheme).primaryText)
                            
                            // Advanced detection settings would go here
                            Text("Advanced detection and monitoring configuration options")
                                .font(.subheadline)
                                .foregroundColor(ThemeColors.shared(for: colorScheme).secondaryText)
                        }
                    }
                    
                    EnhancedCardView(style: .standard) {
                        VStack(alignment: .leading, spacing: 16) {
                            Text("Performance Settings")
                                .font(.headline)
                                .foregroundColor(ThemeColors.shared(for: colorScheme).primaryText)
                            
                            // Performance settings would go here
                            Text("Performance optimization and resource management options")
                                .font(.subheadline)
                                .foregroundColor(ThemeColors.shared(for: colorScheme).secondaryText)
                        }
                    }
                }
                .padding()
            }
            .navigationTitle("Advanced Settings")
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
}

// MARK: - Import/Export View
struct PersistenceImportExportView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) var colorScheme
    
    var body: some View {
        NavigationView {
            ScrollView {
                LazyVStack(spacing: 20) {
                    EnhancedCardView(style: .standard) {
                        VStack(alignment: .leading, spacing: 16) {
                            Text("Import Rules")
                                .font(.headline)
                                .foregroundColor(ThemeColors.shared(for: colorScheme).primaryText)
                            
                            Text("Import persistence rules from a JSON file")
                                .font(.subheadline)
                                .foregroundColor(ThemeColors.shared(for: colorScheme).secondaryText)
                            
                            Button("Choose File") {
                                // Import functionality
                            }
                            .buttonStyle(.borderedProminent)
                        }
                    }
                    
                    EnhancedCardView(style: .standard) {
                        VStack(alignment: .leading, spacing: 16) {
                            Text("Export Rules")
                                .font(.headline)
                                .foregroundColor(ThemeColors.shared(for: colorScheme).primaryText)
                            
                            Text("Export current persistence rules to a JSON file")
                                .font(.subheadline)
                                .foregroundColor(ThemeColors.shared(for: colorScheme).secondaryText)
                            
                            Button("Export") {
                                // Export functionality
                            }
                            .buttonStyle(.borderedProminent)
                        }
                    }
                }
                .padding()
            }
            .navigationTitle("Import/Export")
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
}

#Preview {
    PersistenceSettingsView()
}
