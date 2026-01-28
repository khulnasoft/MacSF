//
//  PersistenceAlertView.swift
//  Macsf
//
//  Enhanced persistence alert system inspired by BlockBlock
//  Created by Security Enhancement on 1/28/26.
//

import SwiftUI

struct PersistenceAlertView: View {
    let event: PersistenceEvent
    let onAllow: (PersistenceRule?) -> Void
    let onBlock: (PersistenceRule?) -> Void
    let onShowDetails: () -> Void
    
    @Environment(\.colorScheme) var colorScheme
    @AppStorage("settings.interface.animationEnabled") private var animationEnabled: Bool = true
    
    @State private var selectedAction: PersistenceAction? = nil
    @State private var createRule = false
    @State private var ruleScope: RuleScope = .path
    @State private var rulePattern = ""
    @State private var showingDetails = false
    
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
        .frame(width: 500)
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
            // Event Icon
            eventIcon
            
            VStack(alignment: .leading, spacing: 4) {
                Text("Persistence Alert")
                    .font(.headline)
                    .fontWeight(.semibold)
                    .foregroundColor(ThemeColors.shared(for: colorScheme).primaryText)
                
                Text(event.type.displayName)
                    .font(.subheadline)
                    .foregroundColor(ThemeColors.shared(for: colorScheme).secondaryText)
            }
            
            Spacer()
            
            // Security Badge
            HStack(spacing: 4) {
                Image(systemName: "shield.fill")
                    .font(.caption2)
                    .foregroundColor(.white)
                
                Text("Persistence")
                    .font(.caption2)
                    .fontWeight(.medium)
                    .foregroundColor(.white)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(
                RoundedRectangle(cornerRadius: 6)
                    .fill(event.type.color)
            )
        }
        .padding(16)
    }
    
    private var eventIcon: some View {
        Group {
            if let icon = getEventIcon(for: event) {
                Image(nsImage: icon)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
            } else {
                RoundedRectangle(cornerRadius: 8)
                    .fill(ThemeColors.shared(for: colorScheme).tertiaryBG)
                    .overlay(
                        Image(systemName: event.type.icon)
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
            // Event Details
            eventDetailsSection
            
            // Rule Options
            if createRule {
                ruleOptionsSection
            }
            
            // Additional Information
            additionalInfoSection
        }
        .padding(16)
    }
    
    private var eventDetailsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Event Details")
                .font(.subheadline)
                .fontWeight(.medium)
                .foregroundColor(ThemeColors.shared(for: colorScheme).primaryText)
            
            LazyVStack(spacing: 8) {
                detailRow(
                    title: "Process",
                    value: event.processName,
                    icon: "app"
                )
                
                detailRow(
                    title: "Process Path",
                    value: event.processPath,
                    icon: "folder"
                )
                
                if let filePath = event.filePath {
                    detailRow(
                        title: "File Path",
                        value: filePath,
                        icon: "doc"
                    )
                }
                
                if let command = event.command {
                    detailRow(
                        title: "Command",
                        value: command,
                        icon: "terminal"
                    )
                }
                
                detailRow(
                    title: "User",
                    value: event.userName,
                    icon: "person.fill"
                )
                
                detailRow(
                    title: "Process ID",
                    value: "\(event.processId)",
                    icon: "number"
                )
                
                if let parentProcess = event.parentProcess {
                    detailRow(
                        title: "Parent Process",
                        value: parentProcess,
                        icon: "arrow.branch"
                    )
                }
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
            
            // Scope Picker
            Picker("Scope", selection: $ruleScope) {
                ForEach(RuleScope.allCases, id: \.self) { scope in
                    Text(scope.displayName).tag(scope)
                }
            }
            .pickerStyle(.segmented)
            
            // Pattern Field
            if ruleScope != .all {
                TextField("Pattern", text: $rulePattern)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .placeholder(when: rulePattern.isEmpty) {
                        Text(getPatternPlaceholder())
                            .foregroundColor(.secondary)
                    }
            }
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
                Text("A persistence rule will be created based on your decision")
                    .font(.caption)
                    .foregroundColor(ThemeColors.shared(for: colorScheme).secondaryText)
            }
            
            // Risk Level Indicator
            HStack {
                Text("Risk Level:")
                    .font(.caption)
                    .foregroundColor(ThemeColors.shared(for: colorScheme).secondaryText)
                
                Badge(text: event.severity.displayName, style: event.severity == .high || event.severity == .critical ? .error : .warning)
                
                Spacer()
                
                if !event.isCodeSigned {
                    Badge(text: "Unsigned", style: .error)
                }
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
        let rule = createRule ? createPersistenceRule(action: .allow) : nil
        onAllow(rule)
    }
    
    private func handleBlock() {
        let rule = createRule ? createPersistenceRule(action: .block) : nil
        onBlock(rule)
    }
    
    private func createPersistenceRule(action: PersistenceAction) -> PersistenceRule {
        var rule = PersistenceRule(
            name: "Auto-generated: \(event.type.displayName) - \(event.processName)",
            action: action,
            type: event.type,
            scope: ruleScope,
            pattern: ruleScope == .all ? "*" : (rulePattern.isEmpty ? event.processPath : rulePattern)
        )
        
        return rule
    }
    
    private func getEventIcon(for event: PersistenceEvent) -> NSImage? {
        // Try to get app icon from the process path
        let url = URL(fileURLWithPath: event.processPath)
        
        // Check if it's an app bundle
        if event.processPath.hasSuffix(".app") {
            return NSWorkspace.shared.icon(forFile: event.processPath)
        }
        
        // Try to get the parent app
        let parentPath = event.processPath.deletingLastPathComponent
        if parentPath.hasSuffix(".app") {
            return NSWorkspace.shared.icon(forFile: parentPath)
        }
        
        return nil
    }
    
    private func getPatternPlaceholder() -> String {
        switch ruleScope {
        case .path:
            return "Enter file path pattern (e.g., /Library/LaunchDaemons/*)"
        case .process:
            return "Enter process name pattern (e.g., suspicious*)"
        case .codeSigning:
            return "Enter signing state (signed, unsigned, apple, developer)"
        case .user:
            return "Enter username (e.g., root, admin)"
        case .all:
            return ""
        }
    }
}

// MARK: - Persistence Alert Window
struct PersistenceAlertWindow: NSViewControllerRepresentable {
    let event: PersistenceEvent
    let onAllow: (PersistenceRule?) -> Void
    let onBlock: (PersistenceRule?) -> Void
    let onShowDetails: () -> Void
    
    func makeNSViewController(context: Context) -> NSViewController {
        let hostingController = NSHostingController(
            rootView: PersistenceAlertView(
                event: event,
                onAllow: onAllow,
                onBlock: onBlock,
                onShowDetails: onShowDetails
            )
        )
        
        // Configure the window
        if let window = hostingController.view.window {
            window.styleMask = [.titled, .closable]
            window.title = "Persistence Alert"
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

// MARK: - Persistence Alert Manager
class PersistenceAlertManager: ObservableObject {
    static let shared = PersistenceAlertManager()
    
    @Published var pendingAlerts: [PersistenceEvent] = []
    @Published var currentAlert: PersistenceEvent?
    
    private init() {}
    
    func showAlert(for event: PersistenceEvent) {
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
        LogInfo("Showing persistence alert for \(currentAlert?.processName ?? "unknown")", 
                file: #file, function: #function, line: #line)
    }
    
    func handleAllow(rule: PersistenceRule?) {
        if let rule = rule {
            PersistenceManager.shared.addRule(rule)
        }
        
        currentAlert = nil
        showNextAlert()
    }
    
    func handleBlock(rule: PersistenceRule?) {
        if let rule = rule {
            PersistenceManager.shared.addRule(rule)
        }
        
        currentAlert = nil
        showNextAlert()
    }
    
    func showDetails(for event: PersistenceEvent) {
        // Show detailed information about the event
        LogInfo("Showing details for persistence event: \(event.processName)", 
                file: #file, function: #function, line: #line)
    }
}

// MARK: - String Extension
private extension String {
    var deletingLastPathComponent: String {
        return (self as NSString).deletingLastPathComponent
    }
}

// MARK: - TextField Extension
extension View {
    func placeholder<Content: View>(
        when shouldShow: Bool,
        alignment: Alignment = .leading,
        @ViewBuilder placeholder: () -> Content) -> some View {
            self.overlay(alignment: alignment) {
                if shouldShow {
                    placeholder()
                }
            }
        }
}

#Preview {
    PersistenceAlertView(
        event: PersistenceEvent(
            type: .launchd,
            processName: "SuspiciousProcess",
            processPath: "/Applications/SuspiciousApp.app/Contents/MacOS/SuspiciousProcess",
            processId: 1234,
            filePath: "/Library/LaunchDaemons/com.suspicious.plist",
            userName: NSUserName()
        ),
        onAllow: { _ in },
        onBlock: { _ in },
        onShowDetails: { }
    )
}
