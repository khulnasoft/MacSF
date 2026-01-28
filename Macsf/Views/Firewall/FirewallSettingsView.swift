//
//  FirewallSettingsView.swift
//  Macsf
//
//  Enhanced firewall settings with modern UI/UX
//  Created by Security Enhancement on 1/28/26.
//

import SwiftUI

struct FirewallSettingsView: View {
    @StateObject private var firewallManager = FirewallManager.shared
    @Environment(\.colorScheme) var colorScheme
    @AppStorage("settings.interface.animationEnabled") private var animationEnabled: Bool = true
    
    @State private var showingAdvancedSettings = false
    @State private var showingResetAlert = false
    @State private var showingImportExport = false
    
    var body: some View {
        ScrollView {
            LazyVStack(spacing: 24) {
                // Main Firewall Control
                mainControlSection
                
                // Behavior Settings
                behaviorSettingsSection
                
                // Notification Settings
                notificationSettingsSection
                
                // Logging Settings
                loggingSettingsSection
                
                // Advanced Settings
                advancedSettingsSection
                
                // Danger Zone
                dangerZoneSection
            }
            .padding()
        }
        .navigationTitle("Firewall Settings")
        .navigationBarTitleDisplayMode(.large)
        .sheet(isPresented: $showingAdvancedSettings) {
            FirewallAdvancedSettingsView()
        }
        .sheet(isPresented: $showingImportExport) {
            FirewallImportExportView()
        }
        .alert("Reset Firewall", isPresented: $showingResetAlert) {
            Button("Cancel", role: .cancel) { }
            Button("Reset", role: .destructive) {
                resetFirewall()
            }
        } message: {
            Text("This will reset all firewall settings to their default values. This action cannot be undone.")
        }
    }
    
    // MARK: - Main Control Section
    private var mainControlSection: some View {
        EnhancedCardView(style: .elevated) {
            VStack(spacing: 20) {
                HStack {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Firewall Status")
                            .font(.title2)
                            .fontWeight(.bold)
                            .foregroundColor(ThemeColors.shared(for: colorScheme).primaryText)
                        
                        Text(firewallManager.isEnabled ? 
                             "Firewall is active and monitoring network connections" : 
                             "Firewall is disabled - no network monitoring")
                            .font(.subheadline)
                            .foregroundColor(ThemeColors.shared(for: colorScheme).secondaryText)
                            .multilineTextAlignment(.leading)
                    }
                    
                    Spacer()
                    
                    // Status Toggle
                    VStack(spacing: 8) {
                        Toggle("", isOn: Binding(
                            get: { firewallManager.isEnabled },
                            set: { _ in firewallManager.toggleFirewall() }
                        ))
                        .toggleStyle(SwitchToggleStyle())
                        
                        Text(firewallManager.isEnabled ? "Enabled" : "Disabled")
                            .font(.caption2)
                            .fontWeight(.medium)
                            .foregroundColor(firewallManager.isEnabled ? .green : .red)
                    }
                }
                
                // Status Indicator
                HStack(spacing: 16) {
                    statusIndicator(
                        title: "Active Rules",
                        value: "\(firewallManager.activeRules)",
                        color: .blue
                    )
                    
                    statusIndicator(
                        title: "Blocked Today",
                        value: "\(firewallManager.blockedEvents.filter { 
                            Calendar.current.isDateInToday($0.timestamp) 
                        }.count)",
                        color: .red
                    )
                    
                    statusIndicator(
                        title: "Uptime",
                        value: uptimeString,
                        color: .green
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
    
    // MARK: - Behavior Settings Section
    private var behaviorSettingsSection: some View {
        EnhancedCardView(style: .standard) {
            VStack(alignment: .leading, spacing: 16) {
                Text("Behavior Settings")
                    .font(.headline)
                    .foregroundColor(ThemeColors.shared(for: colorScheme).primaryText)
                
                LazyVStack(spacing: 12) {
                    settingToggle(
                        title: "Passive Mode",
                        description: "Monitor connections without blocking. Rules are logged but not enforced.",
                        isOn: Binding(
                            get: { firewallManager.isPassiveMode },
                            set: { firewallManager.isPassiveMode = $0 }
                        )
                    )
                    
                    settingToggle(
                        title: "Block All Incoming",
                        description: "Block all incoming network connections by default.",
                        isOn: Binding(
                            get: { firewallManager.blockAllIncoming },
                            set: { firewallManager.blockAllIncoming = $0 }
                        )
                    )
                    
                    settingToggle(
                        title: "Allow Apple Signed",
                        description: "Automatically allow connections from Apple-signed applications.",
                        isOn: Binding(
                            get: { firewallManager.allowAppleSigned },
                            set: { firewallManager.allowAppleSigned = $0 }
                        )
                    )
                    
                    settingToggle(
                        title: "Allow App Store",
                        description: "Automatically allow connections from Mac App Store applications.",
                        isOn: Binding(
                            get: { firewallManager.allowAppStore },
                            set: { firewallManager.allowAppStore = $0 }
                        )
                    )
                }
            }
        }
    }
    
    // MARK: - Notification Settings Section
    private var notificationSettingsSection: some View {
        EnhancedCardView(style: .standard) {
            VStack(alignment: .leading, spacing: 16) {
                Text("Notification Settings")
                    .font(.headline)
                    .foregroundColor(ThemeColors.shared(for: colorScheme).primaryText)
                
                LazyVStack(spacing: 12) {
                    settingToggle(
                        title: "Show Notifications",
                        description: "Display notifications for firewall events and rule changes.",
                        isOn: Binding(
                            get: { firewallManager.showNotifications },
                            set: { firewallManager.showNotifications = $0 }
                        )
                    )
                    
                    settingToggle(
                        title: "Alert on Blocked Connections",
                        description: "Show immediate alerts when connections are blocked.",
                        isOn: .constant(true) // Placeholder
                    )
                    
                    settingToggle(
                        title: "Daily Summary",
                        description: "Show daily summary of firewall activity.",
                        isOn: .constant(false) // Placeholder
                    )
                }
            }
        }
    }
    
    // MARK: - Logging Settings Section
    private var loggingSettingsSection: some View {
        EnhancedCardView(style: .standard) {
            VStack(alignment: .leading, spacing: 16) {
                Text("Logging Settings")
                    .font(.headline)
                    .foregroundColor(ThemeColors.shared(for: colorScheme).primaryText)
                
                LazyVStack(spacing: 12) {
                    HStack {
                        Text("Log Level")
                            .foregroundColor(ThemeColors.shared(for: colorScheme).primaryText)
                        
                        Spacer()
                        
                        Picker("Log Level", selection: $firewallManager.logLevel) {
                            ForEach(LogLevel.allCases, id: \.self) { level in
                                Text(level.displayName).tag(level)
                            }
                        }
                        .pickerStyle(.menu)
                    }
                    
                    settingToggle(
                        title: "Log Allowed Connections",
                        description: "Include allowed connections in firewall logs.",
                        isOn: .constant(false) // Placeholder
                    )
                    
                    settingToggle(
                        title: "Log System Processes",
                        description: "Include system processes in firewall logs.",
                        isOn: .constant(false) // Placeholder
                    )
                    
                    settingToggle(
                        title: "Auto-cleanup Logs",
                        description: "Automatically remove old log entries after 30 days.",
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
                        description: "Configure advanced firewall options and network settings.",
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
                        title: "Network Interfaces",
                        description: "Configure firewall settings for specific network interfaces.",
                        icon: "network",
                        action: {
                            // Navigate to network interfaces
                        }
                    )
                    
                    settingButton(
                        title: "Certificate Management",
                        description: "Manage trusted certificates and signing authorities.",
                        icon: "certificate",
                        action: {
                            // Navigate to certificate management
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
                        description: "Remove all firewall rules and start fresh.",
                        icon: "trash",
                        action: {
                            clearAllRules()
                        }
                    )
                    
                    dangerButton(
                        title: "Reset to Defaults",
                        description: "Reset all firewall settings to their default values.",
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
    
    // MARK: - Helper Properties
    private var uptimeString: String {
        // Calculate firewall uptime
        // This is a placeholder - in a real implementation, you'd track actual uptime
        let uptimeComponents = ["1d", "14h", "23m"]
        return uptimeComponents.joined(separator: " ")
    }
    
    // MARK: - Helper Methods
    private func resetFirewall() {
        // Reset firewall to defaults
        LogInfo("Resetting firewall to defaults", file: #file, function: #function, line: #line)
    }
    
    private func clearAllRules() {
        // Clear all rules
        firewallManager.rules.removeAll()
        LogInfo("Cleared all firewall rules", file: #file, function: #function, line: #line)
    }
}

// MARK: - Advanced Settings View
struct FirewallAdvancedSettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) var colorScheme
    
    var body: some View {
        NavigationView {
            ScrollView {
                LazyVStack(spacing: 20) {
                    EnhancedCardView(style: .standard) {
                        VStack(alignment: .leading, spacing: 16) {
                            Text("Network Configuration")
                                .font(.headline)
                                .foregroundColor(ThemeColors.shared(for: colorScheme).primaryText)
                            
                            // Advanced network settings would go here
                            Text("Advanced network configuration options")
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
                            Text("Performance optimization options")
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
struct FirewallImportExportView: View {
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
                            
                            Text("Import firewall rules from a JSON file")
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
                            
                            Text("Export current firewall rules to a JSON file")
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
    FirewallSettingsView()
}
