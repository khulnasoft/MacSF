//
//  FirewallAlertView.swift
//  Macsf
//
//  Enhanced firewall alert system with modern UI/UX
//  Created by Security Enhancement on 1/28/26.
//

import SwiftUI

struct FirewallAlertView: View {
    let event: FirewallEvent
    let onAllow: (FirewallRule?) -> Void
    let onBlock: (FirewallRule?) -> Void
    let onShowDetails: () -> Void
    
    @Environment(\.colorScheme) var colorScheme
    @AppStorage("settings.interface.animationEnabled") private var animationEnabled: Bool = true
    
    @State private var selectedAction: FirewallAction? = nil
    @State private var createRule = false
    @State private var ruleDuration: RuleDuration = .untilRestart
    @State private var showingDetails = false
    
    enum RuleDuration: String, CaseIterable {
        case untilRestart = "Until Restart"
        case for5Minutes = "5 Minutes"
        case for1Hour = "1 Hour"
        case for1Day = "1 Day"
        case forever = "Forever"
        
        var timeInterval: TimeInterval? {
            switch self {
            case .untilRestart: return nil
            case .for5Minutes: return 300
            case .for1Hour: return 3600
            case .for1Day: return 86400
            case .forever: return nil
            }
        }
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            alertHeader
            
            Divider()
            
            // Content
            alertContent
            
            Divider()
            
            // Actions
            alertActions
        }
        .frame(width: 480)
        .background(ThemeColors.shared(for: colorScheme).primaryBG)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(ThemeColors.shared(for: colorScheme).border, lineWidth: 1)
        )
        .shadow(color: ThemeColors.shared(for: colorScheme).shadow.opacity(0.3), radius: 20, x: 0, y: 10)
        .scaleEffect(1.0)
        .animation(.easeInOut(duration: animationEnabled ? 0.3 : 0), value: selectedAction)
    }
    
    // MARK: - Alert Header
    private var alertHeader: some View {
        HStack(spacing: 16) {
            // App Icon
            appIcon
            
            VStack(alignment: .leading, spacing: 4) {
                Text("Connection Request")
                    .font(.headline)
                    .fontWeight(.semibold)
                    .foregroundColor(ThemeColors.shared(for: colorScheme).primaryText)
                
                Text(event.processName)
                    .font(.subheadline)
                    .foregroundColor(ThemeColors.shared(for: colorScheme).secondaryText)
            }
            
            Spacer()
            
            // Security Badge
            HStack(spacing: 4) {
                Image(systemName: "shield.fill")
                    .font(.caption2)
                    .foregroundColor(.white)
                
                Text("Firewall")
                    .font(.caption2)
                    .fontWeight(.medium)
                    .foregroundColor(.white)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(
                RoundedRectangle(cornerRadius: 6)
                    .fill(ThemeColors.shared(for: colorScheme).accent)
            )
        }
        .padding(16)
    }
    
    private var appIcon: some View {
        Group {
            if let icon = getAppIcon(for: event.processPath) {
                Image(nsImage: icon)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
            } else {
                RoundedRectangle(cornerRadius: 8)
                    .fill(ThemeColors.shared(for: colorScheme).tertiaryBG)
                    .overlay(
                        Image(systemName: "app.fill")
                            .foregroundColor(ThemeColors.shared(for: colorScheme).secondaryText)
                    )
            }
        }
        .frame(width: 48, height: 48)
        .cornerRadius(8)
    }
    
    // MARK: - Alert Content
    private var alertContent: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Connection Details
            connectionDetailsSection
            
            // Rule Options
            if createRule {
                ruleOptionsSection
            }
            
            // Additional Information
            additionalInfoSection
        }
        .padding(16)
    }
    
    private var connectionDetailsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Connection Details")
                .font(.subheadline)
                .fontWeight(.medium)
                .foregroundColor(ThemeColors.shared(for: colorScheme).primaryText)
            
            LazyVStack(spacing: 8) {
                detailRow(
                    title: "Process",
                    value: event.processPath,
                    icon: "app"
                )
                
                detailRow(
                    title: "Endpoint",
                    value: "\(event.endpointHost ?? event.endpointAddr):\(event.endpointPort)",
                    icon: "network"
                )
                
                detailRow(
                    title: "Protocol",
                    value: event.protocol.displayName.uppercased(),
                    icon: "arrow.up.arrow.down"
                )
                
                detailRow(
                    title: "Process ID",
                    value: "\(event.processId)",
                    icon: "number"
                )
            }
        }
    }
    
    private func detailRow(title: String, value: String, icon: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(ThemeColors.shared(for: colorScheme).accent)
                .frame(width: 20)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.caption2)
                    .foregroundColor(ThemeColors.shared(for: colorScheme).secondaryText)
                
                Text(value)
                    .font(.subheadline)
                    .foregroundColor(ThemeColors.shared(for: colorScheme).primaryText)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }
            
            Spacer()
        }
    }
    
    private var ruleOptionsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Rule Options")
                .font(.subheadline)
                .fontWeight(.medium)
                .foregroundColor(ThemeColors.shared(for: colorScheme).primaryText)
            
            // Duration Picker
            Picker("Duration", selection: $ruleDuration) {
                ForEach(RuleDuration.allCases, id: \.self) { duration in
                    Text(duration.rawValue).tag(duration)
                }
            }
            .pickerStyle(.segmented)
        }
    }
    
    private var additionalInfoSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Button("Show Details") {
                    showingDetails = true
                }
                .font(.caption)
                .foregroundColor(ThemeColors.shared(for: colorScheme).accent)
                
                Spacer()
                
                Toggle("Create Rule", isOn: $createRule)
                    .toggleStyle(SwitchToggleStyle())
            }
            
            if createRule {
                Text("A firewall rule will be created based on your decision")
                    .font(.caption)
                    .foregroundColor(ThemeColors.shared(for: colorScheme).secondaryText)
            }
        }
    }
    
    // MARK: - Alert Actions
    private var alertActions: some View {
        HStack(spacing: 12) {
            // Block Button
            Button(action: {
                selectedAction = .block
                handleBlock()
            }) {
                HStack(spacing: 8) {
                    Image(systemName: "xmark.shield.fill")
                        .font(.system(size: 16, weight: .medium))
                    
                    Text("Block")
                        .fontWeight(.medium)
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(
                    RoundedRectangle(cornerRadius: 8)
                        .fill(selectedAction == .block ? Color.red.opacity(0.8) : Color.red)
                )
            }
            .buttonStyle(.plain)
            .keyboardShortcut("B", modifiers: [])
            
            // Allow Button
            Button(action: {
                selectedAction = .allow
                handleAllow()
            }) {
                HStack(spacing: 8) {
                    Image(systemName: "checkmark.shield.fill")
                        .font(.system(size: 16, weight: .medium))
                    
                    Text("Allow")
                        .fontWeight(.medium)
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(
                    RoundedRectangle(cornerRadius: 8)
                        .fill(selectedAction == .allow ? Color.green.opacity(0.8) : Color.green)
                )
            }
            .buttonStyle(.plain)
            .keyboardShortcut("A", modifiers: [])
        }
        .padding(16)
    }
    
    // MARK: - Helper Methods
    private func handleAllow() {
        let rule = createRule ? createFirewallRule(action: .allow) : nil
        onAllow(rule)
    }
    
    private func handleBlock() {
        let rule = createRule ? createFirewallRule(action: .block) : nil
        onBlock(rule)
    }
    
    private func createFirewallRule(action: FirewallAction) -> FirewallRule {
        var rule = FirewallRule(
            name: "Auto-generated: \(event.processName)",
            action: action,
            scope: .process,
            protocol: event.protocol,
            type: ruleDuration == .forever ? .user : .temporary,
            path: event.processPath,
            endpointAddr: event.endpointAddr,
            endpointHost: event.endpointHost,
            endpointPort: event.endpointPort
        )
        
        if let timeInterval = ruleDuration.timeInterval {
            rule.expirationDate = Date().addingTimeInterval(timeInterval)
        }
        
        return rule
    }
    
    private func getAppIcon(for path: String) -> NSImage? {
        // Try to get app icon from the path
        let url = URL(fileURLWithPath: path)
        
        // Check if it's an app bundle
        if path.hasSuffix(".app") {
            return NSWorkspace.shared.icon(forFile: path)
        }
        
        // Try to get the parent app
        let parentPath = path.deletingLastPathComponent
        if parentPath.hasSuffix(".app") {
            return NSWorkspace.shared.icon(forFile: parentPath)
        }
        
        return nil
    }
}

// MARK: - Firewall Alert Window
struct FirewallAlertWindow: NSViewControllerRepresentable {
    let event: FirewallEvent
    let onAllow: (FirewallRule?) -> Void
    let onBlock: (FirewallRule?) -> Void
    let onShowDetails: () -> Void
    
    func makeNSViewController(context: Context) -> NSViewController {
        let hostingController = NSHostingController(
            rootView: FirewallAlertView(
                event: event,
                onAllow: onAllow,
                onBlock: onBlock,
                onShowDetails: onShowDetails
            )
        )
        
        // Configure the window
        if let window = hostingController.view.window {
            window.styleMask = [.titled, .closable]
            window.title = "Firewall Alert"
            window.level = .floating
            window.center()
            window.makeKeyAndOrderFront(nil)
        }
        
        return hostingController
    }
    
    func updateNSViewController(_ nsViewController: NSViewController, context: Context) {
        // Update the view if needed
    }
}

// MARK: - Firewall Alert Manager
class FirewallAlertManager: ObservableObject {
    static let shared = FirewallAlertManager()
    
    @Published var pendingAlerts: [FirewallEvent] = []
    @Published var currentAlert: FirewallEvent?
    
    private init() {}
    
    func showAlert(for event: FirewallEvent) {
        pendingAlerts.append(event)
        
        if currentAlert == nil {
            showNextAlert()
        }
    }
    
    private func showNextAlert() {
        guard !pendingAlerts.isEmpty else { return }
        
        currentAlert = pendingAlerts.removeFirst()
        
        // Show the alert window
        // In a real implementation, this would display the actual alert
        LogInfo("Showing firewall alert for \(currentAlert?.processName ?? "unknown")", 
                file: #file, function: #function, line: #line)
    }
    
    func handleAllow(rule: FirewallRule?) {
        if let rule = rule {
            FirewallManager.shared.addRule(rule)
        }
        
        currentAlert = nil
        showNextAlert()
    }
    
    func handleBlock(rule: FirewallRule?) {
        if let rule = rule {
            FirewallManager.shared.addRule(rule)
        }
        
        currentAlert = nil
        showNextAlert()
    }
    
    func showDetails(for event: FirewallEvent) {
        // Show detailed information about the event
        LogInfo("Showing details for firewall event: \(event.processName)", 
                file: #file, function: #function, line: #line)
    }
}

// MARK: - String Extension
private extension String {
    var deletingLastPathComponent: String {
        return (self as NSString).deletingLastPathComponent
    }
}

#Preview {
    FirewallAlertView(
        event: FirewallEvent(
            processName: "Safari",
            processPath: "/Applications/Safari.app/Contents/MacOS/Safari",
            processId: 1234,
            endpointAddr: "93.184.216.34",
            endpointHost: "example.com",
            endpointPort: "443",
            protocol: .tcp
        ),
        onAllow: { _ in },
        onBlock: { _ in },
        onShowDetails: { }
    )
}
