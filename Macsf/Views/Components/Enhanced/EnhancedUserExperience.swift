//
//  EnhancedUserExperience.swift
//  Macsf
//
//  Enhanced user experience patterns and utilities
//  Created by UI Enhancement on 1/28/26.
//

import SwiftUI

// MARK: - User Experience Manager
class UXManager: ObservableObject {
    static let shared = UXManager()
    
    @Published var currentUserJourney: UserJourney = .idle
    @Published var onboardingStep: Int = 0
    @Published var hasCompletedOnboarding: Bool = false
    @Published var userPreferences: UXPreferences = UXPreferences()
    
    private init() {
        loadUserPreferences()
    }
    
    // MARK: - User Journey Management
    func startJourney(_ journey: UserJourney) {
        currentUserJourney = journey
        trackUserAction("journey_started", properties: ["journey": journey.rawValue])
    }
    
    func completeJourney() {
        trackUserAction("journey_completed", properties: ["journey": currentUserJourney.rawValue])
        currentUserJourney = .idle
    }
    
    // MARK: - Onboarding Management
    func startOnboarding() {
        onboardingStep = 0
        trackUserAction("onboarding_started")
    }
    
    func nextOnboardingStep() {
        onboardingStep += 1
        trackUserAction("onboarding_step_completed", properties: ["step": onboardingStep])
        
        if onboardingStep >= OnboardingStep.allCases.count {
            completeOnboarding()
        }
    }
    
    func completeOnboarding() {
        hasCompletedOnboarding = true
        UserDefaults.standard.set(true, forKey: "ux.onboarding_completed")
        trackUserAction("onboarding_completed")
    }
    
    // MARK: - Preference Management
    private func loadUserPreferences() {
        hasCompletedOnboarding = UserDefaults.standard.bool(forKey: "ux.onboarding_completed")
        
        if let data = UserDefaults.standard.data(forKey: "ux.preferences"),
           let preferences = try? JSONDecoder().decode(UXPreferences.self, from: data) {
            userPreferences = preferences
        }
    }
    
    func savePreferences() {
        if let data = try? JSONEncoder().encode(userPreferences) {
            UserDefaults.standard.set(data, forKey: "ux.preferences")
        }
    }
    
    // MARK: - Analytics
    private func trackUserAction(_ action: String, properties: [String: Any] = [:]) {
        LogInfo("UX Action: \(action)", file: #file, function: #function, line: #line)
        // Here you could integrate with analytics service
    }
}

// MARK: - User Journey Types
enum UserJourney: String, CaseIterable {
    case idle = "idle"
    case appDiscovery = "app_discovery"
    case appAnalysis = "app_analysis"
    case appDeletion = "app_deletion"
    case fileCleanup = "file_cleanup"
    case systemMaintenance = "system_maintenance"
    case settingsConfiguration = "settings_configuration"
    
    var displayName: String {
        switch self {
        case .idle: return "Idle"
        case .appDiscovery: return "App Discovery"
        case .appAnalysis: return "App Analysis"
        case .appDeletion: return "App Deletion"
        case .fileCleanup: return "File Cleanup"
        case .systemMaintenance: return "System Maintenance"
        case .settingsConfiguration: return "Settings Configuration"
        }
    }
    
    var description: String {
        switch self {
        case .idle: return "No active journey"
        case .appDiscovery: return "Exploring and discovering applications"
        case .appAnalysis: return "Analyzing application details and dependencies"
        case .appDeletion: return "Removing applications and associated files"
        case .fileCleanup: return "Cleaning up orphaned files and temporary data"
        case .systemMaintenance: return "Performing system maintenance tasks"
        case .settingsConfiguration: return "Configuring application settings"
        }
    }
}

// MARK: - Onboarding Steps
enum OnboardingStep: Int, CaseIterable {
    case welcome = 0
    case permissions = 1
    case interfaceTour = 2
    case basicUsage = 3
    case advancedFeatures = 4
    case completion = 5
    
    var title: String {
        switch self {
        case .welcome: return "Welcome to MacSF"
        case .permissions: return "Permissions Setup"
        case .interfaceTour: return "Interface Tour"
        case .basicUsage: return "Basic Usage"
        case .advancedFeatures: return "Advanced Features"
        case .completion: return "Setup Complete"
        }
    }
    
    var description: String {
        switch self {
        case .welcome: return "Learn about MacSF's powerful app cleaning capabilities"
        case .permissions: return "Grant necessary permissions for full functionality"
        case .interfaceTour: return "Explore the main interface and navigation"
        case .basicUsage: return "Learn how to find and remove applications"
        case .advancedFeatures: return "Discover advanced tools and utilities"
        case .completion: return "You're ready to start using MacSF"
        }
    }
}

// MARK: - UX Preferences
struct UXPreferences: Codable {
    var showTooltips: Bool = true
    var showKeyboardShortcuts: Bool = true
    var enableHapticFeedback: Bool = true
    var autoSaveWorkflows: Bool = true
    var preferredViewMode: ViewMode = .list
    var showWelcomeScreen: Bool = true
    var enableAnimations: Bool = true
    var reduceMotion: Bool = false
    var highContrast: Bool = false
    
    enum ViewMode: String, CaseIterable, Codable {
        case list = "list"
        case grid = "grid"
        case hybrid = "hybrid"
        
        var displayName: String {
            switch self {
            case .list: return "List"
            case .grid: return "Grid"
            case .hybrid: return "Hybrid"
            }
        }
    }
}

// MARK: - Tooltip System
struct TooltipView: View {
    let text: String
    let position: TooltipPosition
    let isVisible: Bool
    let onDismiss: (() -> Void)?
    
    @Environment(\.colorScheme) var colorScheme
    
    enum TooltipPosition {
        case top
        case bottom
        case leading
        case trailing
    }
    
    var body: some View {
        if isVisible {
            HStack {
                Text(text)
                    .font(.caption)
                    .foregroundColor(ThemeColors.shared(for: colorScheme).primaryText)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                
                Button(action: { onDismiss?() }) {
                    Image(systemName: "xmark")
                        .font(.caption2)
                        .foregroundColor(ThemeColors.shared(for: colorScheme).secondaryText)
                }
                .buttonStyle(.plain)
            }
            .background(
                RoundedRectangle(cornerRadius: 6)
                    .fill(ThemeColors.shared(for: colorScheme).tooltipBackground)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 6)
                    .stroke(ThemeColors.shared(for: colorScheme).border, lineWidth: 1)
            )
            .shadow(color: ThemeColors.shared(for: colorScheme).shadow.opacity(0.2), radius: 4, x: 0, y: 2)
            .transition(.opacity.combined(with: .scale))
            .zIndex(1000)
        }
    }
}

// MARK: - Keyboard Shortcuts Helper
struct KeyboardShortcutsHelper: View {
    let shortcuts: [KeyboardShortcut]
    let isVisible: Bool
    
    struct KeyboardShortcut {
        let key: String
        let modifiers: EventModifiers
        let description: String
        
        init(_ key: String, modifiers: EventModifiers = [], description: String) {
            self.key = key
            self.modifiers = modifiers
            self.description = description
        }
        
        var displayString: String {
            var parts: [String] = []
            
            if modifiers.contains(.command) { parts.append("⌘") }
            if modifiers.contains(.option) { parts.append("⌥") }
            if modifiers.contains(.shift) { parts.append("⇧") }
            if modifiers.contains(.control) { parts.append("⌃") }
            
            parts.append(key.uppercased())
            return parts.joined()
        }
    }
    
    @Environment(\.colorScheme) var colorScheme
    
    var body: some View {
        if isVisible {
            VStack(alignment: .leading, spacing: 8) {
                Text("Keyboard Shortcuts")
                    .font(.headline)
                    .foregroundColor(ThemeColors.shared(for: colorScheme).primaryText)
                
                ForEach(shortcuts, id: \.description) { shortcut in
                    HStack {
                        Text(shortcut.description)
                            .font(.subheadline)
                            .foregroundColor(ThemeColors.shared(for: colorScheme).secondaryText)
                        
                        Spacer()
                        
                        Text(shortcut.displayString)
                            .font(.caption)
                            .fontWeight(.medium)
                            .foregroundColor(ThemeColors.shared(for: colorScheme).primaryText)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(
                                RoundedRectangle(cornerRadius: 4)
                                    .fill(ThemeColors.shared(for: colorScheme).secondaryBG)
                            )
                    }
                }
            }
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(ThemeColors.shared(for: colorScheme).primaryBG)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(ThemeColors.shared(for: colorScheme).border, lineWidth: 1)
            )
            .shadow(color: ThemeColors.shared(for: colorScheme).shadow.opacity(0.2), radius: 8, x: 0, y: 4)
        }
    }
}

// MARK: - Gesture Feedback System
class HapticFeedbackManager {
    static let shared = HapticFeedbackManager()
    
    private init() {}
    
    func provideFeedback(_ type: HapticType) {
        #if !targetEnvironment(simulator)
        switch type {
        case .light:
            let feedback = NSHapticFeedbackManager.PerformanceFeedback.light
            NSHapticFeedbackManager.defaultPerformer.perform(feedback, performanceTime: .default)
        case .medium:
            let feedback = NSHapticFeedbackManager.PerformanceFeedback.medium
            NSHapticFeedbackManager.defaultPerformer.perform(feedback, performanceTime: .default)
        case .heavy:
            let feedback = NSHapticFeedbackManager.PerformanceFeedback.heavy
            NSHapticFeedbackManager.defaultPerformer.perform(feedback, performanceTime: .default)
        case .success:
            let feedback = NSHapticFeedbackManager.PerformanceFeedback.generic
            NSHapticFeedbackManager.defaultPerformer.perform(feedback, performanceTime: .default)
        case .warning:
            let feedback = NSHapticFeedbackManager.PerformanceFeedback.warning
            NSHapticFeedbackManager.defaultPerformer.perform(feedback, performanceTime: .default)
        case .error:
            let feedback = NSHapticFeedbackManager.PerformanceFeedback.error
            NSHapticFeedbackManager.defaultPerformer.perform(feedback, performanceTime: .default)
        }
        #endif
    }
    
    enum HapticType {
        case light
        case medium
        case heavy
        case success
        case warning
        case error
    }
}

// MARK: - Context Menu Enhancement
struct EnhancedContextMenu<Content: View>: View {
    let content: () -> Content
    let menuItems: [ContextMenuItem]
    
    @Environment(\.colorScheme) var colorScheme
    
    struct ContextMenuItem: Identifiable {
        let id = UUID()
        let title: String
        let systemImage: String?
        let action: () -> Void
        let isEnabled: Bool
        let isDestructive: Bool
        
        init(
            title: String,
            systemImage: String? = nil,
            isEnabled: Bool = true,
            isDestructive: Bool = false,
            action: @escaping () -> Void
        ) {
            self.title = title
            self.systemImage = systemImage
            self.isEnabled = isEnabled
            self.isDestructive = isDestructive
            self.action = action
        }
    }
    
    var body: some View {
        content()
            .contextMenu {
                ForEach(menuItems) { item in
                    Button(action: item.action) {
                        HStack {
                            if let systemImage = item.systemImage {
                                Image(systemName: systemImage)
                            }
                            Text(item.title)
                        }
                    }
                    .disabled(!item.isEnabled)
                    .foregroundColor(item.isDestructive ? .red : nil)
                }
            }
    }
}

// MARK: - Welcome Screen
struct WelcomeScreen: View {
    let onDismiss: () -> Void
    let onStartOnboarding: () -> Void
    
    @Environment(\.colorScheme) var colorScheme
    @AppStorage("settings.interface.animationEnabled") private var animationEnabled: Bool = true
    @State private var isVisible = false
    
    var body: some View {
        ZStack {
            // Background
            ThemeColors.shared(for: colorScheme).primaryBG
                .ignoresSafeArea()
            
            VStack(spacing: 32) {
                // Logo and Title
                VStack(spacing: 16) {
                    Image(systemName: "sparkles")
                        .font(.system(size: 80))
                        .foregroundColor(ThemeColors.shared(for: colorScheme).accent)
                    
                    Text("Welcome to MacSF")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                        .foregroundColor(ThemeColors.shared(for: colorScheme).primaryText)
                    
                    Text("Your comprehensive macOS app cleaner")
                        .font(.title3)
                        .foregroundColor(ThemeColors.shared(for: colorScheme).secondaryText)
                }
                
                // Features
                VStack(alignment: .leading, spacing: 16) {
                    FeatureRow(
                        icon: "magnifyingglass",
                        title: "Smart App Detection",
                        description: "Automatically finds all installed applications and their associated files"
                    )
                    
                    FeatureRow(
                        icon: "shield.checkered",
                        title: "Safe Removal",
                        description: "Securely removes apps without affecting system stability"
                    )
                    
                    FeatureRow(
                        icon: "gearshape.2",
                        title: "Advanced Tools",
                        description: "Includes Homebrew management, file search, and system utilities"
                    )
                }
                
                // Actions
                VStack(spacing: 12) {
                    Button(action: onStartOnboarding) {
                        HStack {
                            Text("Start Tour")
                            Image(systemName: "arrow.right")
                        }
                        .font(.headline)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(
                            RoundedRectangle(cornerRadius: 12)
                                .fill(ThemeColors.shared(for: colorScheme).accent)
                        )
                    }
                    .buttonStyle(.plain)
                    
                    Button("Skip Tour", action: onDismiss)
                        .font(.subheadline)
                        .foregroundColor(ThemeColors.shared(for: colorScheme).secondaryText)
                }
            }
            .padding(32)
            .scaleEffect(isVisible ? 1.0 : 0.9)
            .opacity(isVisible ? 1.0 : 0.0)
            .animation(.easeInOut(duration: animationEnabled ? 0.5 : 0), value: isVisible)
        }
        .onAppear {
            isVisible = true
        }
    }
}

// MARK: - Feature Row Component
struct FeatureRow: View {
    let icon: String
    let title: String
    let description: String
    
    @Environment(\.colorScheme) var colorScheme
    
    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(ThemeColors.shared(for: colorScheme).accent)
                .frame(width: 32, height: 32)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.headline)
                    .foregroundColor(ThemeColors.shared(for: colorScheme).primaryText)
                
                Text(description)
                    .font(.subheadline)
                    .foregroundColor(ThemeColors.shared(for: colorScheme).secondaryText)
                    .multilineTextAlignment(.leading)
            }
        }
    }
}

// MARK: - Preview
#Preview {
    WelcomeScreen(
        onDismiss: {},
        onStartOnboarding: {}
    )
}
